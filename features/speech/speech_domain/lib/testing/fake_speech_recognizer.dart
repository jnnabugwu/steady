import 'dart:async';

import 'package:failures/failures.dart';
import 'package:speech_domain/speech_domain.dart';

/// A [SpeechRecognizer] whose answers a test sets, with no platform channel.
///
/// [start] hands out a [FakeSpeechSession] the test drives with
/// [FakeSpeechSession.emit]. It doesn't run the silence or time limits:
/// those belong to the channel implementation (`speech_data`) and are
/// tested there.
class FakeSpeechRecognizer implements SpeechRecognizer {
  /// Creates the fake. [available], [permissionStatus] and [startFailure]
  /// can be changed between calls.
  FakeSpeechRecognizer({
    this.available = true,
    this.permissionStatus = SpeechPermission.granted,
    this.startFailure,
  });

  /// What [isAvailable] answers.
  bool available;

  /// What [permission] answers.
  SpeechPermission permissionStatus;

  /// When set, [start] fails with it instead of starting a session (after
  /// cancelling the running one, as the real recognizer does).
  SpeechFailure? startFailure;

  /// The locale passed to each [start] call, in order.
  final List<String?> startedLocales = [];

  /// Every session [start] handed out, oldest first.
  final List<FakeSpeechSession> sessions = [];

  /// The most recent session, or `null` before the first [start].
  FakeSpeechSession? get lastSession => sessions.isEmpty ? null : sessions.last;

  @override
  ResultFuture<bool> isAvailable({String? localeId}) async => Ok(available);

  @override
  ResultFuture<SpeechPermission> permission() async => Ok(permissionStatus);

  @override
  ResultFuture<SpeechSession> start({String? localeId}) async {
    startedLocales.add(localeId);
    // Like the real one: a start cancels the running session first, even
    // one that then fails.
    for (final running in sessions) {
      await running.cancel();
    }
    final failure = startFailure;
    if (failure != null) return Err(failure);
    final session = FakeSpeechSession();
    sessions.add(session);
    return Ok(session);
  }
}

/// A [SpeechSession] a test drives: [emit] adds events, and a terminal one
/// (`SpeechFinished`, `SpeechFailed`) closes the stream, as the real one
/// does.
class FakeSpeechSession implements SpeechSession {
  final StreamController<SpeechEvent> _events = StreamController();

  /// Whether [stop] was called.
  bool stopRequested = false;

  /// Whether [cancel] was called, or the subscription was cancelled.
  bool cancelled = false;

  /// Whether the stream has closed.
  bool get ended => _events.isClosed;

  /// Adds [event]; a `SpeechFinished` or `SpeechFailed` closes the stream.
  void emit(SpeechEvent event) {
    if (_events.isClosed) return;
    _events.add(event);
    if (event is SpeechFinished || event is SpeechFailed) {
      unawaited(_events.close());
    }
  }

  @override
  Stream<SpeechEvent> get events {
    _events.onCancel = cancel;
    return _events.stream;
  }

  /// Records the request. The test answers with
  /// `emit(SpeechEvent.finished(text, SpeechStopReason.requested))`.
  @override
  Future<void> stop() async {
    if (_events.isClosed) return;
    stopRequested = true;
  }

  @override
  Future<void> cancel() async {
    if (_events.isClosed) return;
    cancelled = true;
    // Not awaited: with no listener, close() completes only once listened.
    unawaited(_events.close());
  }
}
