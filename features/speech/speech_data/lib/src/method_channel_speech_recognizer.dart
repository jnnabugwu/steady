import 'dart:async';

import 'package:failures/failures.dart';
import 'package:flutter/services.dart';
import 'package:speech_data/src/speech_wire.dart';
import 'package:speech_domain/speech_domain.dart';

/// How long a stopped session waits for the recognizer's final transcript
/// before it finishes with the last one it had. The recognizer normally
/// answers well inside this; it's a backstop so the screen never hangs.
const Duration speechFinalResultTimeout = Duration(seconds: 2);

/// [SpeechRecognizer] over the `steady/speech` platform channel
/// ([SpeechChannel]), iOS only.
///
/// The native side is runner-adjacent, not a separate plugin (CLAUDE.md
/// §8): `app/ios/Runner/SpeechChannel.swift`. It's thin: it asks for the
/// permissions, runs `SFSpeechRecognizer` on device, and streams what it
/// hears. The rules live here, where they're tested: the silence and time
/// limits ([speechSilenceTimeout], [speechMaxDuration]), what a stop means,
/// and how each error is reported.
///
/// Every channel error becomes a [SpeechFailure], so no
/// [PlatformException] reaches a caller (CLAUDE.md §9). Where there's no
/// native handler ([MissingPluginException]: the Mac, tests) speech is
/// [SpeechNotAvailableFailure].
class MethodChannelSpeechRecognizer implements SpeechRecognizer {
  /// Creates the recognizer. [channel] and [events] are for tests; the
  /// defaults are the real `steady/speech` channels.
  MethodChannelSpeechRecognizer({MethodChannel? channel, EventChannel? events})
    : _channel = channel ?? const MethodChannel(SpeechChannel.name),
      _eventChannel = events ?? const EventChannel(SpeechChannel.eventsName);

  final MethodChannel _channel;
  final EventChannel _eventChannel;

  /// One broadcast stream for every session: the native side keeps one
  /// sink, and each event says which session it's for.
  late final Stream<Object?> _nativeEvents = _eventChannel
      .receiveBroadcastStream();

  /// Session ids, unique for the app's run, so a late event from an ended
  /// session is never taken for the next one's.
  static int _lastSessionId = 0;

  _ChannelSpeechSession? _active;

  @override
  ResultFuture<bool> isAvailable({String? localeId}) => _call(() async {
    final raw = await _channel.invokeMethod<Object?>(
      SpeechChannel.isAvailableMethod,
      {'locale': localeId},
    );
    if (raw is! bool) throw FormatException('Expected a bool', raw);
    return raw;
  });

  @override
  ResultFuture<SpeechPermission> permission() => _call(
    () async => speechPermissionFromWire(
      await _channel.invokeMethod<Object?>(SpeechChannel.permissionMethod),
    ),
  );

  @override
  ResultFuture<SpeechSession> start({String? localeId}) async {
    // The new session takes over before anything is awaited, so of two
    // starts at once only the later one can start: the earlier is
    // cancelled here, by the later.
    final previous = _active;
    final session = _ChannelSpeechSession(
      id: ++_lastSessionId,
      channel: _channel,
      onEnded: (ended) {
        if (identical(_active, ended)) _active = null;
      },
    )..listenTo(_nativeEvents);
    _active = session;
    await previous?.cancel();
    if (session.hasEnded) {
      // Replaced by a newer start before it reached iOS.
      return const Err(SpeechInterruptedFailure());
    }
    final started = await _call(() async {
      await _channel.invokeMethod<void>(SpeechChannel.startMethod, {
        'session': session.id,
        'locale': localeId,
      });
      return unit;
    });
    switch (started) {
      case Ok() when session.hasEnded:
        // Cancelled while iOS was asking for the permissions, by a newer
        // start: the native side didn't start it.
        return const Err(SpeechInterruptedFailure());
      case Ok():
        session.startTimers();
        return Ok(session);
      case Err(:final failure):
        session.discard();
        return Err(failure);
    }
  }

  /// Runs [body], mapping every exception to a [SpeechFailure].
  Future<Result<T>> _call<T>(Future<T> Function() body) async {
    try {
      return Ok(await body());
    } on PlatformException catch (e) {
      return Err(speechFailureFromCode(e.code, cause: e));
    } on MissingPluginException catch (e) {
      return Err(SpeechNotAvailableFailure(cause: e));
    } on Object catch (e) {
      // A FormatException or TypeError from the reply's shape, or anything
      // else the channel throws: never let it escape the Result.
      return Err(SpeechUnknownFailure(cause: e));
    }
  }
}

enum _State { listening, stopping, ended }

/// One session over the channel. Owns the silence and time limits, and
/// turns the native events for its [id] into [SpeechEvent]s.
class _ChannelSpeechSession implements SpeechSession {
  _ChannelSpeechSession({
    required this.id,
    required this.channel,
    required this.onEnded,
  }) {
    _events.onCancel = cancel;
  }

  final int id;
  final MethodChannel channel;

  /// Tells the recognizer this session is over.
  final void Function(_ChannelSpeechSession) onEnded;
  final StreamController<SpeechEvent> _events = StreamController();

  StreamSubscription<Object?>? _native;
  _State _state = _State.listening;

  /// Why it's stopping, once something decided; `null` means the
  /// recognizer ended by itself.
  SpeechStopReason? _reason;
  String _text = '';
  Timer? _silence;
  Timer? _limit;
  Timer? _finalWait;

  @override
  Stream<SpeechEvent> get events => _events.stream;

  bool get hasEnded => _state == _State.ended;

  void listenTo(Stream<Object?> native) {
    _native = native.listen(
      _onNative,
      onError: (Object error) =>
          _fail(SpeechUnknownFailure(cause: error), cancelNative: true),
    );
  }

  /// Called once native `start` succeeded.
  void startTimers() {
    if (_state != _State.listening) return;
    _resetSilence();
    _limit = Timer(speechMaxDuration, () => _stop(SpeechStopReason.timeLimit));
  }

  @override
  Future<void> stop() => _stop(SpeechStopReason.requested);

  @override
  Future<void> cancel() async {
    if (_state == _State.ended) return;
    _end();
    await _invoke(SpeechChannel.cancelMethod);
  }

  /// Native `start` failed: nothing is running, so just let go.
  void discard() {
    if (_state == _State.ended) return;
    _end();
  }

  Future<void> _stop(SpeechStopReason reason) async {
    if (_state != _State.listening) return;
    _state = _State.stopping;
    _reason = reason;
    _silence?.cancel();
    _limit?.cancel();
    _finalWait = Timer(
      speechFinalResultTimeout,
      () => _finish(_text, cancelNative: true),
    );
    if (!await _invoke(SpeechChannel.stopMethod)) {
      _finish(_text, cancelNative: true);
    }
  }

  void _onNative(Object? raw) {
    if (_state == _State.ended) return;
    if (raw is! Map || raw['session'] != id) return;
    try {
      switch (raw['type']) {
        case 'transcript':
          final text = raw['text']! as String;
          if (raw['isFinal']! as bool) {
            // A final transcript that comes back empty keeps what was
            // shown, rather than wiping the box.
            _finish(text.isEmpty ? _text : text);
          } else if (text != _text) {
            _text = text;
            _events.add(SpeechEvent.transcript(text));
            if (_state == _State.listening) _resetSilence();
          }
        case 'level':
          if (_state != _State.listening) return;
          final level = (raw['level']! as num).toDouble();
          _events.add(SpeechEvent.level(level.clamp(0, 1).toDouble()));
        case 'error':
          final code = raw['code']! as String;
          if (_state == _State.stopping) {
            // Asked to stop: keep what was heard, whatever went wrong.
            _finish(_text);
          } else if (code == SpeechChannel.noSpeechCode) {
            _reason = SpeechStopReason.silence;
            _finish(_text);
          } else {
            _fail(speechFailureFromCode(code, cause: raw['message']));
          }
        default:
          throw FormatException('Unknown speech event', raw['type']);
      }
    } on Object catch (e) {
      _fail(SpeechUnknownFailure(cause: e), cancelNative: true);
    }
  }

  void _resetSilence() {
    _silence?.cancel();
    _silence = Timer(
      speechSilenceTimeout,
      () => _stop(SpeechStopReason.silence),
    );
  }

  void _finish(String text, {bool cancelNative = false}) {
    if (_state == _State.ended) return;
    _text = text;
    _events.add(
      SpeechEvent.finished(text, _reason ?? SpeechStopReason.recognizerEnded),
    );
    _end();
    if (cancelNative) unawaited(_invoke(SpeechChannel.cancelMethod));
  }

  void _fail(SpeechFailure failure, {bool cancelNative = false}) {
    if (_state == _State.ended) return;
    _events.add(SpeechEvent.failed(failure, _text));
    _end();
    if (cancelNative) unawaited(_invoke(SpeechChannel.cancelMethod));
  }

  void _end() {
    _state = _State.ended;
    _silence?.cancel();
    _limit?.cancel();
    _finalWait?.cancel();
    unawaited(_native?.cancel());
    _native = null;
    // Not awaited: with no listener yet, close() completes only once the
    // stream is listened to.
    unawaited(_events.close());
    onEnded(this);
  }

  /// Calls [method] for this session. Returns whether it worked; a failure
  /// here has nowhere useful to go, since the session is ending anyway.
  Future<bool> _invoke(String method) async {
    try {
      await channel.invokeMethod<void>(method, {'session': id});
      return true;
    } on Object {
      return false;
    }
  }
}
