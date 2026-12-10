// These tests drive a fake of the native side that follows the
// `steady/speech` contract (`SpeechChannel`). They check Steady's own rules
// (limits, stop, error mapping, session ids). They don't show that
// SFSpeechRecognizer behaves the way the fake does: the order of partial
// results, when it sends `noSpeech`, or how the permission prompts answer.
// Only a device run shows that.
import 'dart:async';

import 'package:failures/failures.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:speech_data/speech_data.dart';
import 'package:speech_domain/speech_domain.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel(SpeechChannel.name);
  const eventChannel = EventChannel(SpeechChannel.eventsName);

  late List<MethodCall> calls;
  late Object? Function(MethodCall call) answer;
  late MockStreamHandlerEventSink? sink;
  late int listens;
  late int cancels;
  late MethodChannelSpeechRecognizer recognizer;

  TestDefaultBinaryMessenger messenger() =>
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  List<String> methods() => calls.map((c) => c.method).toList();

  int lastSession() =>
      (calls.lastWhere((c) => c.method == 'start').arguments as Map)['session']
          as int;

  void send(Map<String, Object?> event, {int? session}) =>
      sink!.success({'session': session ?? lastSession(), ...event});

  void transcript(String text, {bool isFinal = false, int? session}) => send({
    'type': 'transcript',
    'text': text,
    'isFinal': isFinal,
  }, session: session);

  void nativeError(String code) =>
      send({'type': 'error', 'code': code, 'message': 'native says $code'});

  T okValue<T>(Result<T> result) => switch (result) {
    Ok(:final value) => value,
    Err(:final failure) => fail('Expected Ok, got $failure'),
  };

  Failure errFailure<T>(Result<T> result) => switch (result) {
    Ok(:final value) => fail('Expected Err, got Ok($value)'),
    Err(:final failure) => failure,
  };

  /// Installs the fake native side. Called again inside [fake], so the
  /// mock handlers' replies run in the fake-async zone.
  void install() {
    messenger()
      ..setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return answer(call);
      })
      ..setMockStreamHandler(
        eventChannel,
        MockStreamHandler.inline(
          onListen: (_, events) {
            listens++;
            sink = events;
          },
          onCancel: (_) {
            cancels++;
            sink = null;
          },
        ),
      );
  }

  /// [fakeAsync], with the fake native side installed inside it.
  void fake(void Function(FakeAsync async) body) => fakeAsync((async) {
    install();
    body(async);
  });

  setUp(() {
    calls = [];
    answer = (_) => null;
    sink = null;
    listens = 0;
    cancels = 0;
    install();
    recognizer = MethodChannelSpeechRecognizer();
  });

  tearDown(() {
    messenger()
      ..setMockMethodCallHandler(channel, null)
      ..setMockStreamHandler(eventChannel, null);
  });

  /// Starts a session inside [async] and collects its events.
  ({SpeechSession session, List<SpeechEvent> events, bool Function() done})
  startIn(FakeAsync async, {String? localeId}) {
    Result<SpeechSession>? result;
    unawaited(recognizer.start(localeId: localeId).then((r) => result = r));
    async.flushMicrotasks();
    final session = okValue(result!);
    final events = <SpeechEvent>[];
    var done = false;
    session.events.listen(events.add, onDone: () => done = true);
    async.flushMicrotasks();
    return (session: session, events: events, done: () => done);
  }

  group('isAvailable', () {
    test('passes the locale and the bool through', () async {
      answer = (_) => true;
      expect(okValue(await recognizer.isAvailable(localeId: 'en-US')), true);
      answer = (_) => false;
      expect(okValue(await recognizer.isAvailable()), false);
      expect(calls.map((c) => c.arguments), [
        {'locale': 'en-US'},
        {'locale': null},
      ]);
    });

    test('a non-bool reply is a SpeechUnknownFailure', () async {
      answer = (_) => 'yes';
      expect(
        errFailure(await recognizer.isAvailable()),
        isA<SpeechUnknownFailure>(),
      );
    });

    test('no native handler (the Mac) is SpeechNotAvailableFailure', () async {
      messenger().setMockMethodCallHandler(channel, null);
      expect(
        errFailure(await recognizer.isAvailable()),
        isA<SpeechNotAvailableFailure>(),
      );
    });
  });

  group('permission', () {
    Future<SpeechPermission> read(String microphone, String speech) async {
      answer = (_) => {'microphone': microphone, 'speechRecognition': speech};
      final result = await recognizer.permission();
      return okValue<SpeechPermission>(result);
    }

    test('both granted is granted', () async {
      expect(await read('granted', 'granted'), SpeechPermission.granted);
    });

    test('the microphone refused wins, as iOS asks for it first', () async {
      expect(
        await read('denied', 'granted'),
        SpeechPermission.microphoneDenied,
      );
      expect(await read('denied', 'denied'), SpeechPermission.microphoneDenied);
      expect(
        await read('denied', 'notDetermined'),
        SpeechPermission.microphoneDenied,
      );
    });

    test('speech refused or restricted is speechRecognitionDenied', () async {
      expect(
        await read('granted', 'denied'),
        SpeechPermission.speechRecognitionDenied,
      );
      expect(
        await read('notDetermined', 'restricted'),
        SpeechPermission.speechRecognitionDenied,
      );
    });

    test('either not asked yet, nothing refused, is notDetermined', () async {
      expect(
        await read('notDetermined', 'granted'),
        SpeechPermission.notDetermined,
      );
      expect(
        await read('granted', 'notDetermined'),
        SpeechPermission.notDetermined,
      );
    });

    test('an unknown value is a SpeechUnknownFailure', () async {
      answer = (_) => {'microphone': 'maybe', 'speechRecognition': 'granted'};
      expect(
        errFailure(await recognizer.permission()),
        isA<SpeechUnknownFailure>(),
      );
      answer = (_) => 'granted';
      expect(
        errFailure(await recognizer.permission()),
        isA<SpeechUnknownFailure>(),
      );
    });
  });

  group('start', () {
    test('sends a session id and the locale, after listening for '
        'events', () async {
      final session = okValue(await recognizer.start(localeId: 'en-GB'));
      expect(methods(), ['start']);
      expect(listens, 1);
      final arguments = calls.single.arguments as Map;
      expect(arguments['locale'], 'en-GB');
      expect(arguments['session'], isA<int>());
      await session.cancel();
    });

    final cases = <String, Matcher>{
      'microphoneDenied': isA<SpeechPermissionDeniedFailure>().having(
        (f) => f.permission,
        'permission',
        SpeechPermissionKind.microphone,
      ),
      'speechRecognitionDenied': isA<SpeechPermissionDeniedFailure>().having(
        (f) => f.permission,
        'permission',
        SpeechPermissionKind.speechRecognition,
      ),
      'notAvailable': isA<SpeechNotAvailableFailure>(),
      'interrupted': isA<SpeechInterruptedFailure>(),
      'audioFailed': isA<SpeechUnknownFailure>(),
    };
    for (final MapEntry(key: code, value: matcher) in cases.entries) {
      test('a $code error is typed, and stops listening for events', () async {
        answer = (_) => throw PlatformException(code: code, message: 'native');
        expect(errFailure(await recognizer.start()), matcher);
        await pumpEventQueue();
        expect(cancels, 1);
      });
    }

    test('no native handler is SpeechNotAvailableFailure', () async {
      messenger().setMockMethodCallHandler(channel, null);
      expect(
        errFailure(await recognizer.start()),
        isA<SpeechNotAvailableFailure>(),
      );
    });

    test('a start replaced while iOS is asking is interrupted, and only '
        'the newer one listens', () {
      fake((async) {
        final gate = Completer<void>();
        answer = (call) =>
            call.method == 'start' && calls.length == 1 ? gate.future : null;
        Result<SpeechSession>? first;
        Result<SpeechSession>? second;
        unawaited(recognizer.start().then((r) => first = r));
        async.flushMicrotasks();
        unawaited(recognizer.start().then((r) => second = r));
        async.flushMicrotasks();
        gate.complete();
        async.flushMicrotasks();
        expect(methods(), ['start', 'cancel', 'start']);
        expect(errFailure(first!), isA<SpeechInterruptedFailure>());
        expect(okValue(second!), isA<SpeechSession>());
      });
    });

    test('two starts at once: only the newer one starts', () {
      fake((async) {
        Result<SpeechSession>? first;
        Result<SpeechSession>? second;
        unawaited(recognizer.start().then((r) => first = r));
        unawaited(recognizer.start().then((r) => second = r));
        async.flushMicrotasks();
        expect(errFailure(first!), isA<SpeechInterruptedFailure>());
        final session = okValue(second!);
        expect(methods(), ['cancel', 'start']);
        expect((calls[0].arguments as Map)['session'], isNot(lastSession()));
        // The newer one is the one a later start replaces.
        startIn(async);
        expect(methods(), ['cancel', 'start', 'cancel', 'start']);
        expect(
          (calls[2].arguments as Map)['session'],
          (calls[1].arguments as Map)['session'],
        );
        unawaited(session.cancel());
        async.flushMicrotasks();
      });
    });

    test('a new start cancels the session still running', () {
      fake((async) {
        final first = startIn(async);
        final firstId = lastSession();
        final second = startIn(async);
        expect(methods(), ['start', 'cancel', 'start']);
        expect((calls[1].arguments as Map)['session'], firstId);
        expect(lastSession(), isNot(firstId));
        expect(first.done(), isTrue);
        expect(first.events, isEmpty);
        expect(second.done(), isFalse);
      });
    });
  });

  group('a session', () {
    test('reports each new transcript in order, skipping repeats', () {
      fake((async) {
        final s = startIn(async);
        transcript('two');
        transcript('two scrambled');
        transcript('two scrambled');
        transcript('two scrambled eggs');
        async.flushMicrotasks();
        expect(s.events, const [
          SpeechEvent.transcript('two'),
          SpeechEvent.transcript('two scrambled'),
          SpeechEvent.transcript('two scrambled eggs'),
        ]);
      });
    });

    test('reports levels, clamped to 0..1', () {
      fake((async) {
        final s = startIn(async);
        send({'type': 'level', 'level': 0.4});
        send({'type': 'level', 'level': 1.7});
        send({'type': 'level', 'level': -1});
        async.flushMicrotasks();
        expect(s.events, const [
          SpeechEvent.level(0.4),
          SpeechEvent.level(1),
          SpeechEvent.level(0),
        ]);
      });
    });

    test('ignores events for another session', () {
      fake((async) {
        final s = startIn(async);
        transcript('stale', session: lastSession() - 1);
        transcript('stale', isFinal: true, session: lastSession() + 1);
        async.flushMicrotasks();
        expect(s.events, isEmpty);
        expect(s.done(), isFalse);
      });
    });

    test('stop asks native to stop, then finishes with the final '
        'transcript', () {
      fake((async) {
        final s = startIn(async);
        transcript('two eggs');
        async.flushMicrotasks();
        unawaited(s.session.stop());
        async.flushMicrotasks();
        expect(methods(), ['start', 'stop']);
        // Levels after stop aren't shown: the mic is off.
        send({'type': 'level', 'level': 0.5});
        transcript('Two eggs.', isFinal: true);
        async.flushMicrotasks();
        expect(s.events, const [
          SpeechEvent.transcript('two eggs'),
          SpeechEvent.finished('Two eggs.', SpeechStopReason.requested),
        ]);
        expect(s.done(), isTrue);
        expect(cancels, 1);
        // Stopping again does nothing.
        unawaited(s.session.stop());
        async.flushMicrotasks();
        expect(methods(), ['start', 'stop']);
      });
    });

    test('a final transcript that comes back empty keeps the last one', () {
      fake((async) {
        final s = startIn(async);
        transcript('a latte');
        unawaited(s.session.stop());
        async.flushMicrotasks();
        transcript('', isFinal: true);
        async.flushMicrotasks();
        expect(
          s.events.last,
          const SpeechEvent.finished('a latte', SpeechStopReason.requested),
        );
      });
    });

    test('a final transcript nobody asked for is recognizerEnded', () {
      fake((async) {
        final s = startIn(async);
        transcript('toast', isFinal: true);
        async.flushMicrotasks();
        expect(s.events, const [
          SpeechEvent.finished('toast', SpeechStopReason.recognizerEnded),
        ]);
        expect(s.done(), isTrue);
      });
    });

    test('without a final transcript, stop finishes after '
        '$speechFinalResultTimeout with the last one, and cancels '
        'native', () {
      fake((async) {
        final s = startIn(async);
        transcript('sourdough');
        unawaited(s.session.stop());
        async
          ..flushMicrotasks()
          ..elapse(speechFinalResultTimeout - const Duration(milliseconds: 1));
        expect(s.done(), isFalse);
        async.elapse(const Duration(milliseconds: 1));
        expect(
          s.events.last,
          const SpeechEvent.finished('sourdough', SpeechStopReason.requested),
        );
        expect(methods(), ['start', 'stop', 'cancel']);
      });
    });

    test('a failed native stop finishes at once with the last transcript', () {
      fake((async) {
        final s = startIn(async);
        transcript('butter');
        async.flushMicrotasks();
        answer = (call) => call.method == 'stop'
            ? throw PlatformException(code: 'stopFailed')
            : null;
        unawaited(s.session.stop());
        async.flushMicrotasks();
        expect(
          s.events.last,
          const SpeechEvent.finished('butter', SpeechStopReason.requested),
        );
        expect(methods(), ['start', 'stop', 'cancel']);
      });
    });
  });

  group('limits', () {
    test('stops after $speechSilenceTimeout with no words at all', () {
      fake((async) {
        final s = startIn(async);
        async.elapse(speechSilenceTimeout - const Duration(milliseconds: 1));
        expect(methods(), ['start']);
        async.elapse(const Duration(milliseconds: 1));
        expect(methods(), ['start', 'stop']);
        nativeError(SpeechChannel.noSpeechCode);
        async.flushMicrotasks();
        expect(s.events, const [
          SpeechEvent.finished('', SpeechStopReason.silence),
        ]);
      });
    });

    test('each new word restarts the silence wait', () {
      fake((async) {
        final s = startIn(async);
        const gap = Duration(milliseconds: 2900);
        for (final text in ['two', 'two eggs', 'two eggs and']) {
          async.elapse(gap);
          transcript(text);
          async.flushMicrotasks();
        }
        expect(methods(), ['start']);
        // A repeat of the same words isn't new: it doesn't restart it.
        async.elapse(const Duration(seconds: 2));
        transcript('two eggs and');
        async
          ..flushMicrotasks()
          ..elapse(const Duration(seconds: 1));
        expect(methods(), ['start', 'stop']);
        transcript('Two eggs and', isFinal: true);
        async.flushMicrotasks();
        expect(
          s.events.last,
          const SpeechEvent.finished('Two eggs and', SpeechStopReason.silence),
        );
      });
    });

    test('stops after $speechMaxDuration even while words keep coming', () {
      fake((async) {
        final s = startIn(async);
        for (var second = 2; second < 60; second += 2) {
          async.elapse(const Duration(seconds: 2));
          transcript('word ' * second);
          async.flushMicrotasks();
        }
        expect(methods(), ['start']);
        async.elapse(const Duration(seconds: 2));
        expect(methods(), ['start', 'stop']);
        transcript('the end', isFinal: true);
        async.flushMicrotasks();
        expect(
          s.events.last,
          const SpeechEvent.finished('the end', SpeechStopReason.timeLimit),
        );
      });
    });

    test('no timers run after the session ends', () {
      fake((async) {
        final s = startIn(async);
        transcript('eggs', isFinal: true);
        async
          ..flushMicrotasks()
          ..elapse(speechMaxDuration * 2);
        expect(methods(), ['start']);
        expect(s.events, hasLength(1));
        expect(async.pendingTimers, isEmpty);
      });
    });
  });

  group('errors while listening', () {
    test('noSpeech finishes with what was heard, as silence', () {
      fake((async) {
        final s = startIn(async);
        transcript('um');
        nativeError(SpeechChannel.noSpeechCode);
        async.flushMicrotasks();
        expect(
          s.events.last,
          const SpeechEvent.finished('um', SpeechStopReason.silence),
        );
      });
    });

    test('interrupted fails, keeping the transcript so far', () {
      fake((async) {
        final s = startIn(async);
        transcript('a bagel');
        nativeError(SpeechChannel.interruptedCode);
        async.flushMicrotasks();
        final last = s.events.last as SpeechFailed;
        expect(last.failure, isA<SpeechInterruptedFailure>());
        expect(last.text, 'a bagel');
        expect(s.done(), isTrue);
        // Native ended it itself; nothing to cancel.
        expect(methods(), ['start']);
      });
    });

    test('any other code is a SpeechUnknownFailure', () {
      fake((async) {
        final s = startIn(async);
        nativeError('recognitionFailed');
        async.flushMicrotasks();
        expect(
          (s.events.single as SpeechFailed).failure,
          isA<SpeechUnknownFailure>(),
        );
      });
    });

    test('an error after stop still finishes with what was heard', () {
      fake((async) {
        final s = startIn(async);
        transcript('rice');
        unawaited(s.session.stop());
        async.flushMicrotasks();
        nativeError('recognitionFailed');
        async.flushMicrotasks();
        expect(
          s.events.last,
          const SpeechEvent.finished('rice', SpeechStopReason.requested),
        );
      });
    });

    test('a malformed event fails and cancels native', () {
      fake((async) {
        final s = startIn(async);
        send({'type': 'transcript', 'text': 42, 'isFinal': false});
        async.flushMicrotasks();
        expect(
          (s.events.single as SpeechFailed).failure,
          isA<SpeechUnknownFailure>(),
        );
        expect(methods(), ['start', 'cancel']);
      });
    });

    test('an error on the event stream fails and cancels native', () {
      fake((async) {
        final s = startIn(async);
        sink!.error(code: 'boom');
        async.flushMicrotasks();
        expect(
          (s.events.single as SpeechFailed).failure,
          isA<SpeechUnknownFailure>(),
        );
        expect(methods(), ['start', 'cancel']);
      });
    });
  });

  group('cancel', () {
    test('cancels native and closes the stream with no last event', () {
      fake((async) {
        final s = startIn(async);
        transcript('pizza');
        async.flushMicrotasks();
        unawaited(s.session.cancel());
        async.flushMicrotasks();
        expect(methods(), ['start', 'cancel']);
        expect(s.events, const [SpeechEvent.transcript('pizza')]);
        expect(s.done(), isTrue);
        expect(cancels, 1);
        expect(async.pendingTimers, isEmpty);
        // A late event for it, sent while the next session has the event
        // stream open again, reaches neither; a second cancel does nothing.
        final cancelledId = lastSession();
        final next = startIn(async);
        transcript('pizza', isFinal: true, session: cancelledId);
        unawaited(s.session.cancel());
        async.flushMicrotasks();
        expect(s.events, const [SpeechEvent.transcript('pizza')]);
        expect(next.events, isEmpty);
        expect(next.done(), isFalse);
        expect(methods(), ['start', 'cancel', 'start']);
      });
    });

    test('cancelling the subscription cancels the session', () {
      fake((async) {
        Result<SpeechSession>? result;
        unawaited(recognizer.start().then((r) => result = r));
        async.flushMicrotasks();
        final subscription = okValue(result!).events.listen((_) {});
        unawaited(subscription.cancel());
        async.flushMicrotasks();
        expect(methods(), ['start', 'cancel']);
      });
    });
  });
}
