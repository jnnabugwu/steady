/// Speech (iOS only): on-device speech-to-text, for describing a meal
/// (#201).
///
/// Recognition runs on the iPhone and only there: `SFSpeechRecognizer` with
/// `requiresOnDeviceRecognition`, never Apple's servers. The audio is never
/// stored or sent anywhere; the transcript is plain text the screen shows
/// and the person can edit (docs/technical_decisions.md, "Voice food logging
/// writes to Apple Health, and is paid", item 4).
///
/// Headless, like `health_sync`: no screens of its own. A feature's
/// `*_presentation` package depends on this domain and binds its own
/// provider to the app's `speechRecognizerProvider` (`app/lib/providers.dart`).
library;

export 'src/speech_event.dart';
export 'src/speech_failure.dart';
export 'src/speech_permission.dart';
export 'src/speech_recognizer.dart';
