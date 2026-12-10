import 'package:failures/failures.dart';

/// Why listening couldn't start, or stopped early: every failure a
/// `SpeechRecognizer` or `SpeechSession` reports. One final class per thing
/// a screen has to handle differently, so it can `switch` on it. Mapped from
/// the `steady/speech` channel's codes at the `speech_data` boundary
/// (CLAUDE.md §9); no `PlatformException` reaches a caller.
sealed class SpeechFailure extends Failure {
  /// Creates the failure with a plain-English [message].
  const SpeechFailure(super.message, {super.cause});
}

/// On-device recognition isn't available: not for this language, not on
/// this iPhone, or not right now (Siri and Dictation's on-device model
/// still downloading, say). Steady never falls back to Apple's servers, so
/// the screen hides the mic and typing works the same.
final class SpeechNotAvailableFailure extends SpeechFailure {
  /// Creates the failure; [message] defaults to plain-English copy.
  const SpeechNotAvailableFailure({
    String message = "Speech to text isn't available on this iPhone.",
    super.cause,
  }) : super(message);
}

/// Which permission the person turned off.
enum SpeechPermissionKind {
  /// The microphone (`NSMicrophoneUsageDescription`).
  microphone,

  /// Speech recognition (`NSSpeechRecognitionUsageDescription`). Also used
  /// when it's restricted (Screen Time, a device profile), which the person
  /// may not be able to change.
  speechRecognition,
}

/// The person said no to the microphone or to speech recognition, now or
/// before. iOS won't ask again, so the screen says where to turn it on
/// ("Turn on the microphone in Settings") and offers typing.
final class SpeechPermissionDeniedFailure extends SpeechFailure {
  /// Creates the failure for [permission]; [message] defaults to
  /// plain-English copy.
  const SpeechPermissionDeniedFailure(
    this.permission, {
    String? message,
    super.cause,
  }) : super(
         message ??
             (permission == SpeechPermissionKind.microphone
                 ? 'Steady is not allowed to use the microphone.'
                 : 'Steady is not allowed to use speech recognition.'),
       );

  /// The permission that's off.
  final SpeechPermissionKind permission;

  @override
  List<Object?> get props => [...super.props, permission];
}

/// Something else took the audio while listening: a call, Siri, another
/// app's recording, a headset's microphone unplugged, or Steady leaving the
/// screen.
/// What was heard so far is kept; tapping the mic again starts over.
final class SpeechInterruptedFailure extends SpeechFailure {
  /// Creates the failure; [message] defaults to plain-English copy.
  const SpeechInterruptedFailure({
    String message = 'Listening stopped.',
    super.cause,
  }) : super(message);
}

/// Anything else: the recognizer or the microphone failed, or the channel
/// answered in a shape Steady doesn't expect. Typing still works.
final class SpeechUnknownFailure extends SpeechFailure {
  /// Creates the failure; [message] defaults to plain-English copy.
  const SpeechUnknownFailure({
    String message = 'Speech to text stopped working.',
    super.cause,
  }) : super(message);
}
