import 'package:failures/failures.dart';
import 'package:speech_domain/src/speech_event.dart';
import 'package:speech_domain/src/speech_permission.dart';

/// The longest a session listens before it stops by itself (#201).
const Duration speechMaxDuration = Duration(seconds: 60);

/// How long a session waits for new words before it stops by itself
/// (#201). Counted from the start, then from each change to the
/// transcript, so it's a pause in what's recognized, not in the sound:
/// background noise doesn't keep it listening.
const Duration speechSilenceTimeout = Duration(seconds: 3);

/// On-device speech-to-text (iOS only).
///
/// Recognition runs on the iPhone only (`requiresOnDeviceRecognition`):
/// where that isn't possible, [isAvailable] is `false` and [start] fails
/// with `SpeechNotAvailableFailure`; nothing ever goes to Apple's servers.
/// The audio stays in memory while it's recognized, and is never written
/// to disk or sent anywhere.
///
/// One session at a time: [start] cancels a session still running.
abstract interface class SpeechRecognizer {
  /// Whether on-device recognition is supported here for [localeId] (a
  /// BCP-47 identifier such as `en-US`; `null` is the iPhone's own
  /// language). Never asks for a permission, so the screen can decide
  /// whether to show the mic at all.
  ResultFuture<bool> isAvailable({String? localeId});

  /// Where the microphone and speech-recognition permissions stand. Never
  /// asks.
  ResultFuture<SpeechPermission> permission();

  /// Starts listening in [localeId] (`null`: the iPhone's own language).
  ///
  /// The first call asks for the microphone, then speech recognition, if
  /// iOS hasn't asked yet, so call it only after the screen has said the
  /// audio stays on the iPhone. Fails with `SpeechPermissionDeniedFailure`
  /// if either is off, `SpeechNotAvailableFailure` where on-device
  /// recognition isn't possible, `SpeechInterruptedFailure` if another app
  /// holds the audio or a newer [start] replaced this one while iOS was
  /// asking, and `SpeechUnknownFailure` if the microphone can't start.
  ///
  /// The returned session is already listening. A caller that no longer
  /// wants it by the time this completes (the screen closed during the
  /// permission prompts) must `cancel` it.
  ResultFuture<SpeechSession> start({String? localeId});
}

/// One listening session, from `SpeechRecognizer.start`.
///
/// It stops by itself after [speechSilenceTimeout] without new words, or
/// after [speechMaxDuration].
abstract interface class SpeechSession {
  /// What the session reports, in order (see [SpeechEvent]). A
  /// single-subscription stream that keeps events until it's listened to;
  /// cancelling the subscription cancels the session.
  Stream<SpeechEvent> get events;

  /// Stops listening and keeps what was said: the stream gets the final
  /// transcript as a `SpeechFinished` with `SpeechStopReason.requested`,
  /// then closes. Does nothing once the session has ended.
  Future<void> stop();

  /// Stops listening and throws the transcript away: no further events,
  /// and the stream closes. Does nothing once the session has ended.
  Future<void> cancel();
}
