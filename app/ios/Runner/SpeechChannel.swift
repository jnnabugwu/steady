import AVFoundation
import Flutter
import Speech
import UIKit

/// On-device speech-to-text (#201), iOS only: the `steady/speech` method
/// channel and the `steady/speech/events` event channel. The Dart side is
/// `MethodChannelSpeechRecognizer` in `features/speech/speech_data`
/// (contract: `SpeechChannel` in `speech_wire.dart`); change both together.
/// No macOS twin: speech is iPhone only.
///
/// **On device, always.** Every request sets `requiresOnDeviceRecognition`,
/// and nothing starts unless the recognizer `supportsOnDeviceRecognition`,
/// so speech never goes to Apple's servers. The microphone's buffers go
/// straight from the audio engine's tap into the request, in memory: no
/// audio is written to disk or sent anywhere.
///
/// **Thin on purpose.** Asks for the permissions, runs the recognizer, and
/// streams what it hears. The silence and time limits, and what each error
/// means for the person, are Dart's (and tested there).
///
/// Methods:
/// - `isAvailable` with `{locale: String?}`: whether there's a recognizer
///   for that locale (`nil`: the iPhone's own) that supports on-device
///   recognition. Never asks for a permission.
/// - `permission`: `{microphone, speechRecognition}`, each `notDetermined`,
///   `denied` or `granted` (`speechRecognition` can also be `restricted`).
///   Never asks.
/// - `start` with `{session: Int, locale: String?}`: checks on-device
///   support, asks for the microphone and then speech recognition where iOS
///   hasn't asked yet, activates the audio session and starts listening.
///   Answers `nil` once listening, or an error: `notAvailable`,
///   `microphoneDenied`, `speechRecognitionDenied`, `interrupted` (another
///   app holds the audio) or `audioFailed`.
/// - `stop` with `{session}`: turns the microphone off and releases the
///   audio session; the recognizer then sends its final transcript.
/// - `cancel` with `{session}`: stops everything; nothing more is sent.
///
/// Events, each with its `session`: `{type: transcript, text, isFinal}`,
/// `{type: level, level}` (0 to 1, at most 20 a second) and
/// `{type: error, code, message}` (`noSpeech`, `interrupted`,
/// `recognitionFailed`). A final transcript or an error is the session's
/// last event. A call, Siri, another app's recording, a change of audio
/// route that changes the microphone's input, or Steady going to the
/// background ends a session as `interrupted`.
final class SteadySpeechChannel: NSObject, FlutterStreamHandler {
  /// Kept alive for the app's run; the channels hold only their handlers.
  private static var shared: SteadySpeechChannel?

  /// Registers both channels. Called once from `AppDelegate`, next to the
  /// other runner-adjacent channels.
  static func register(with registry: FlutterPluginRegistry) {
    guard let registrar = registry.registrar(forPlugin: "SteadySpeechChannel") else { return }
    let instance = SteadySpeechChannel()
    shared = instance
    let methods = FlutterMethodChannel(
      name: "steady/speech", binaryMessenger: registrar.messenger())
    methods.setMethodCallHandler { call, result in instance.handle(call, result: result) }
    FlutterEventChannel(name: "steady/speech/events", binaryMessenger: registrar.messenger())
      .setStreamHandler(instance)
  }

  private var sink: FlutterEventSink?

  /// The session being started (asking for permissions), if any. A
  /// `cancel` for it clears this, and the start then does nothing.
  private var starting: Int?

  private var current: ListeningSession?

  // MARK: FlutterStreamHandler

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink)
    -> FlutterError?
  {
    sink = events
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    // Nobody is listening any more: never leave the microphone on.
    sink = nil
    starting = nil
    if let session = current { end(session, cancelTask: true) }
    return nil
  }

  // MARK: Methods

  private func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let arguments = call.arguments as? [String: Any]
    let locale = arguments?["locale"] as? String
    let id = arguments?["session"] as? Int
    switch call.method {
    case "isAvailable":
      result(Self.recognizer(locale)?.supportsOnDeviceRecognition ?? false)
    case "permission":
      result([
        "microphone": Self.microphonePermission(),
        "speechRecognition": Self.speechPermission(SFSpeechRecognizer.authorizationStatus()),
      ])
    case "start":
      guard let id else {
        result(FlutterError(code: "badArguments", message: "No session", details: nil))
        return
      }
      Task { @MainActor in await self.start(id: id, locale: locale, result: result) }
    case "stop":
      if let session = current, session.id == id { stopListening(session) }
      result(nil)
    case "cancel":
      if starting == id { starting = nil }
      if let session = current, session.id == id { end(session, cancelTask: true) }
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  @MainActor
  private func start(id: Int, locale: String?, result: @escaping FlutterResult) async {
    // A new session replaces any other: one microphone, one session.
    if let session = current { end(session, cancelTask: true) }
    starting = id

    // On-device support first, so nobody is asked for a permission that
    // can't be used.
    guard let recognizer = Self.recognizer(locale), recognizer.supportsOnDeviceRecognition
    else {
      return fail(id, "notAvailable", "On-device recognition isn't supported here", result)
    }
    // After each prompt: if this start was cancelled or replaced while it
    // was up, stop here, without the next prompt or a stale denial.
    let microphoneGranted = await Self.requestMicrophone()
    guard starting == id else { return result(nil) }
    guard microphoneGranted else {
      return fail(id, "microphoneDenied", "Microphone access is off", result)
    }
    let speechStatus = await Self.requestSpeech()
    guard starting == id else { return result(nil) }
    guard speechStatus == .authorized else {
      return fail(id, "speechRecognitionDenied", "Speech recognition is off", result)
    }
    starting = nil
    guard recognizer.isAvailable else {
      return fail(id, "notAvailable", "The recognizer isn't available right now", result)
    }

    let audio = AVAudioSession.sharedInstance()
    do {
      // Apple's own dictation setup: other audio is ducked, not mixed into
      // what's heard, and told when it can resume (`end`).
      try audio.setCategory(.record, mode: .measurement, options: .duckOthers)
      try audio.setActive(true, options: .notifyOthersOnDeactivation)
    } catch {
      try? audio.setActive(false, options: .notifyOthersOnDeactivation)
      let code = (error as NSError).code
      let busy =
        code == AVAudioSession.ErrorCode.cannotInterruptOthers.rawValue
        || code == AVAudioSession.ErrorCode.isBusy.rawValue
        || code == AVAudioSession.ErrorCode.insufficientPriority.rawValue
      return result(
        FlutterError(
          code: busy ? "interrupted" : "audioFailed", message: error.localizedDescription,
          details: nil))
    }

    let request = SFSpeechAudioBufferRecognitionRequest()
    request.requiresOnDeviceRecognition = true
    request.shouldReportPartialResults = true
    request.addsPunctuation = true
    request.taskHint = .dictation

    let session = ListeningSession(id: id, recognizer: recognizer, request: request)
    let input = session.engine.inputNode
    let format = input.outputFormat(forBus: 0)
    guard format.sampleRate > 0, format.channelCount > 0 else {
      try? audio.setActive(false, options: .notifyOthersOnDeactivation)
      return result(FlutterError(code: "audioFailed", message: "No microphone input", details: nil))
    }
    let meter = LevelMeter()
    input.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak self] buffer, _ in
      // In memory only: the buffer goes to the recognizer and nowhere else.
      request.append(buffer)
      guard let level = meter.level(of: buffer) else { return }
      DispatchQueue.main.async {
        guard let self, self.current?.id == id, self.current?.stopping == false else { return }
        self.send(["session": id, "type": "level", "level": level])
      }
    }
    session.engine.prepare()
    do {
      try session.engine.start()
    } catch {
      input.removeTap(onBus: 0)
      try? audio.setActive(false, options: .notifyOthersOnDeactivation)
      return result(
        FlutterError(code: "audioFailed", message: error.localizedDescription, details: nil))
    }

    current = session
    recognizer.queue = .main
    session.task = recognizer.recognitionTask(with: request) { [weak self] recognized, error in
      guard let self, let session = self.current, session.id == id else { return }
      if let recognized {
        self.send([
          "session": id, "type": "transcript",
          "text": recognized.bestTranscription.formattedString,
          "isFinal": recognized.isFinal,
        ])
        if recognized.isFinal { self.end(session, cancelTask: false) }
      } else if let error {
        let nsError = error as NSError
        // "No speech detected": ends the session, but isn't a failure.
        let noSpeech = nsError.domain == "kAFAssistantErrorDomain" && nsError.code == 1110
        self.send([
          "session": id, "type": "error",
          "code": noSpeech ? "noSpeech" : "recognitionFailed",
          "message": nsError.localizedDescription,
        ])
        self.end(session, cancelTask: true)
      }
    }
    observeInterruptions(session)
    result(nil)
  }

  /// Turns the microphone off; the task stays to send the final transcript.
  private func stopListening(_ session: ListeningSession) {
    guard !session.stopping else { return }
    session.stopping = true
    releaseAudio(session)
    session.request.endAudio()
  }

  /// Ends [session] for good. [cancelTask] drops the recognizer's work;
  /// after a final transcript it's already done.
  private func end(_ session: ListeningSession, cancelTask: Bool) {
    guard current === session else { return }
    current = nil
    releaseAudio(session)
    session.request.endAudio()
    if cancelTask { session.task?.cancel() }
    session.task = nil
  }

  /// Stops the engine, removes the tap and the observers, and gives the
  /// audio back to whatever was playing. Safe to call twice.
  private func releaseAudio(_ session: ListeningSession) {
    for observer in session.observers { NotificationCenter.default.removeObserver(observer) }
    session.observers = []
    guard session.audioActive else { return }
    session.audioActive = false
    session.engine.stop()
    session.engine.inputNode.removeTap(onBus: 0)
    try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
  }

  /// A call, Siri, another app's recording, a new audio route that changes
  /// the input (the engine's configuration change) or Steady leaving the
  /// screen ends the session as `interrupted`. What was heard so far stays
  /// on the Dart side. Not `routeChangeNotification`: it also fires for
  /// Steady's own category change at start, and for output-only changes
  /// (headphones on a `.record` session) that don't touch the microphone.
  private func observeInterruptions(_ session: ListeningSession) {
    let center = NotificationCenter.default
    let interrupt: (Notification) -> Void = { [weak self, weak session] _ in
      guard let self, let session, self.current === session, !session.stopping else { return }
      self.send([
        "session": session.id, "type": "error", "code": "interrupted",
        "message": "Listening was interrupted",
      ])
      self.end(session, cancelTask: true)
    }
    session.observers = [
      center.addObserver(
        forName: AVAudioSession.interruptionNotification, object: nil, queue: .main
      ) { note in
        let type = (note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt)
          .flatMap(AVAudioSession.InterruptionType.init(rawValue:))
        if type == .began { interrupt(note) }
      },
      center.addObserver(
        forName: .AVAudioEngineConfigurationChange, object: session.engine, queue: .main,
        using: interrupt),
      center.addObserver(
        forName: AVAudioSession.mediaServicesWereResetNotification, object: nil, queue: .main,
        using: interrupt),
      center.addObserver(
        forName: UIApplication.didEnterBackgroundNotification, object: nil, queue: .main,
        using: interrupt),
    ]
  }

  private func fail(_ id: Int, _ code: String, _ message: String, _ result: FlutterResult) {
    if starting == id { starting = nil }
    result(FlutterError(code: code, message: message, details: nil))
  }

  private func send(_ event: [String: Any]) {
    sink?(event)
  }

  // MARK: Helpers

  private static func recognizer(_ locale: String?) -> SFSpeechRecognizer? {
    guard let locale else { return SFSpeechRecognizer() }
    return SFSpeechRecognizer(locale: Locale(identifier: locale))
  }

  private static func microphonePermission() -> String {
    switch AVAudioApplication.shared.recordPermission {
    case .granted: return "granted"
    case .denied: return "denied"
    default: return "notDetermined"
    }
  }

  private static func speechPermission(_ status: SFSpeechRecognizerAuthorizationStatus)
    -> String
  {
    switch status {
    case .authorized: return "granted"
    case .denied: return "denied"
    case .restricted: return "restricted"
    default: return "notDetermined"
    }
  }

  /// Asks for the microphone only if iOS never has.
  private static func requestMicrophone() async -> Bool {
    switch AVAudioApplication.shared.recordPermission {
    case .granted: return true
    case .denied: return false
    default:
      return await withCheckedContinuation { continuation in
        AVAudioApplication.requestRecordPermission { continuation.resume(returning: $0) }
      }
    }
  }

  /// Asks for speech recognition only if iOS never has.
  private static func requestSpeech() async -> SFSpeechRecognizerAuthorizationStatus {
    let status = SFSpeechRecognizer.authorizationStatus()
    guard status == .notDetermined else { return status }
    return await withCheckedContinuation { continuation in
      SFSpeechRecognizer.requestAuthorization { continuation.resume(returning: $0) }
    }
  }
}

/// One listening session's objects. Touched on the main thread only,
/// except `request.append` from the audio tap, which is safe there.
private final class ListeningSession {
  init(id: Int, recognizer: SFSpeechRecognizer, request: SFSpeechAudioBufferRecognitionRequest) {
    self.id = id
    self.recognizer = recognizer
    self.request = request
  }

  let id: Int
  let recognizer: SFSpeechRecognizer
  let request: SFSpeechAudioBufferRecognitionRequest
  let engine = AVAudioEngine()
  var task: SFSpeechRecognitionTask?
  var observers: [NSObjectProtocol] = []
  /// Whether the engine and the audio session are still running.
  var audioActive = true
  /// `stop` was called: the microphone is off, the final transcript is on
  /// its way.
  var stopping = false
}

/// The microphone's level for the meter, 0 to 1, at most 20 times a
/// second. Used only on the audio tap's thread.
private final class LevelMeter {
  private var lastSent: CFTimeInterval = 0

  func level(of buffer: AVAudioPCMBuffer) -> Double? {
    let now = CACurrentMediaTime()
    guard now - lastSent >= 0.05, let samples = buffer.floatChannelData?[0] else { return nil }
    let count = Int(buffer.frameLength)
    guard count > 0 else { return nil }
    lastSent = now
    var sum: Float = 0
    for index in 0..<count { sum += samples[index] * samples[index] }
    let rms = (sum / Float(count)).squareRoot()
    // -50 dBFS (a quiet room) to 0 dBFS, as 0 to 1.
    let decibels = 20 * log10(max(rms, 0.000_001))
    return Double(min(max((decibels + 50) / 50, 0), 1))
  }
}
