/// Where the microphone and speech-recognition permissions stand, read
/// without asking (`SpeechRecognizer.permission`).
///
/// The screen uses it to decide what the mic tap does: [notDetermined]
/// shows the line saying the audio stays on the iPhone before
/// `SpeechRecognizer.start` asks, [granted] starts listening at once, and
/// the two denied values say where to turn it on.
enum SpeechPermission {
  /// At least one of the two hasn't been asked yet, and neither was
  /// refused. `SpeechRecognizer.start` will ask (microphone first).
  notDetermined,

  /// Both are allowed.
  granted,

  /// The microphone was refused. Checked first, since iOS asks for it
  /// first.
  microphoneDenied,

  /// Speech recognition was refused or is restricted.
  speechRecognitionDenied,
}
