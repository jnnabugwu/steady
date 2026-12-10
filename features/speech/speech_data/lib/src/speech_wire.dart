import 'package:speech_domain/speech_domain.dart';

/// The `steady/speech` channel contract. The native side is
/// `app/ios/Runner/SpeechChannel.swift`; change both together.
///
/// Methods (`steady/speech`):
/// - `isAvailable` with `{locale: String?}`: whether `SFSpeechRecognizer`
///   exists for that locale (`null`: the iPhone's own) and
///   `supportsOnDeviceRecognition`. Never asks for a permission.
/// - `permission`: `{microphone, speechRecognition}`, each
///   `notDetermined`, `denied` or `granted` (`speechRecognition` can also
///   be `restricted`). Never asks.
/// - `start` with `{session: int, locale: String?}`: asks for the
///   microphone, then speech recognition, where iOS hasn't asked yet, then
///   starts listening on device. Answers `null` once listening, or an
///   error with one of the [SpeechChannel] codes.
/// - `stop` with `{session}`: stops the microphone; the recognizer then
///   sends its final transcript (or `noSpeech`).
/// - `cancel` with `{session}`: stops everything and sends nothing more.
///
/// Events (`steady/speech/events`), each a map with the `session` it
/// belongs to:
/// - `{type: transcript, text, isFinal}`: the whole transcript so far. A
///   final one is the last event for that session.
/// - `{type: level, level}`: the microphone's level, 0 to 1.
/// - `{type: error, code, message}`: the last event for that session.
abstract final class SpeechChannel {
  /// The method channel's name.
  static const String name = 'steady/speech';

  /// The event channel's name.
  static const String eventsName = 'steady/speech/events';

  /// Method: whether on-device recognition is supported.
  static const String isAvailableMethod = 'isAvailable';

  /// Method: the two permissions, never asking.
  static const String permissionMethod = 'permission';

  /// Method: ask where needed, then start listening.
  static const String startMethod = 'start';

  /// Method: stop listening and finish the transcript.
  static const String stopMethod = 'stop';

  /// Method: stop and throw the transcript away.
  static const String cancelMethod = 'cancel';

  /// Code: on-device recognition isn't possible here.
  static const String notAvailableCode = 'notAvailable';

  /// Code: the microphone is off for Steady.
  static const String microphoneDeniedCode = 'microphoneDenied';

  /// Code: speech recognition is off for Steady, or restricted.
  static const String speechRecognitionDeniedCode = 'speechRecognitionDenied';

  /// Code: a call, Siri, another app or leaving Steady took the audio.
  static const String interruptedCode = 'interrupted';

  /// Event code: the recognizer heard no speech. Not a failure: the
  /// session finishes with what it has.
  static const String noSpeechCode = 'noSpeech';
}

/// The [SpeechFailure] for a channel error [code]. [cause] is kept for
/// diagnostics; the message is Steady's own copy, not the native one.
SpeechFailure speechFailureFromCode(String code, {Object? cause}) =>
    switch (code) {
      SpeechChannel.notAvailableCode => SpeechNotAvailableFailure(cause: cause),
      SpeechChannel.microphoneDeniedCode => SpeechPermissionDeniedFailure(
        SpeechPermissionKind.microphone,
        cause: cause,
      ),
      SpeechChannel.speechRecognitionDeniedCode =>
        SpeechPermissionDeniedFailure(
          SpeechPermissionKind.speechRecognition,
          cause: cause,
        ),
      SpeechChannel.interruptedCode => SpeechInterruptedFailure(cause: cause),
      _ => SpeechUnknownFailure(cause: cause),
    };

/// Reads the `permission` reply. Throws a [FormatException] for any other
/// shape.
SpeechPermission speechPermissionFromWire(Object? raw) {
  if (raw is! Map) throw FormatException('Expected a map', raw);
  final microphone = raw['microphone'];
  final speech = raw['speechRecognition'];
  const microphoneValues = {'notDetermined', 'denied', 'granted'};
  const speechValues = {'notDetermined', 'denied', 'restricted', 'granted'};
  if (!microphoneValues.contains(microphone)) {
    throw FormatException('Unknown microphone permission', microphone);
  }
  if (!speechValues.contains(speech)) {
    throw FormatException('Unknown speech recognition permission', speech);
  }
  if (microphone == 'denied') return SpeechPermission.microphoneDenied;
  if (speech == 'denied' || speech == 'restricted') {
    return SpeechPermission.speechRecognitionDenied;
  }
  if (microphone == 'granted' && speech == 'granted') {
    return SpeechPermission.granted;
  }
  return SpeechPermission.notDetermined;
}
