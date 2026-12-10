import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:speech_domain/src/speech_failure.dart';

part 'speech_event.freezed.dart';

/// Why a session finished normally (`SpeechFinished`).
enum SpeechStopReason {
  /// `SpeechSession.stop` was called: the person tapped to stop.
  requested,

  /// No new words for `speechSilenceTimeout`.
  silence,

  /// It ran for `speechMaxDuration`.
  timeLimit,

  /// The recognizer finished by itself, with nothing asked of it.
  recognizerEnded,
}

/// One thing a listening session reports (`SpeechSession.events`).
///
/// Every session ends with exactly one [SpeechFinished] or [SpeechFailed],
/// then its stream closes; `SpeechSession.cancel` ends it with neither.
/// Before that, any number of [SpeechTranscript] and [SpeechLevel] events,
/// in the order they happened.
///
/// `toString` gives the shape only, never the words: a transcript is what
/// the person said about a meal.
@Freezed(toStringOverride: false)
sealed class SpeechEvent with _$SpeechEvent {
  /// The whole transcript so far, replacing the last one, not added to it:
  /// the recognizer revises earlier words as it hears more.
  const factory SpeechEvent.transcript(String text) = SpeechTranscript;

  /// How loud the microphone is, from 0 (silent) to 1, for the level
  /// meter. Several a second while listening.
  const factory SpeechEvent.level(double level) = SpeechLevel;

  /// Listening ended normally. [text] is the final transcript, possibly
  /// empty when nothing was said.
  const factory SpeechEvent.finished(String text, SpeechStopReason reason) =
      SpeechFinished;

  /// Listening stopped on a [failure]. [text] is what was heard before it,
  /// possibly empty, so the screen can keep it in the box.
  const factory SpeechEvent.failed(SpeechFailure failure, String text) =
      SpeechFailed;

  const SpeechEvent._();

  /// Shape only, never the text.
  @override
  String toString() => switch (this) {
    SpeechTranscript(:final text) =>
      'SpeechEvent.transcript(${text.length} chars)',
    SpeechLevel(:final level) => 'SpeechEvent.level($level)',
    SpeechFinished(:final text, :final reason) =>
      'SpeechEvent.finished(${text.length} chars, ${reason.name})',
    SpeechFailed(:final failure, :final text) =>
      'SpeechEvent.failed(${failure.runtimeType}, ${text.length} chars)',
  };
}
