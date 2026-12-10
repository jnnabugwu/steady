import 'package:failures/failures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:speech_domain/speech_domain.dart';
import 'package:speech_domain/testing.dart';

void main() {
  group('SpeechEvent', () {
    test('toString gives the shape, never the words', () {
      const said = 'two scrambled eggs';
      final events = [
        const SpeechEvent.transcript(said),
        const SpeechEvent.finished(said, SpeechStopReason.silence),
        const SpeechEvent.failed(SpeechInterruptedFailure(), said),
      ];
      for (final event in events) {
        expect(event.toString(), isNot(contains('eggs')));
        expect(event.toString(), contains('18 chars'));
      }
    });
  });

  group('SpeechPermissionDeniedFailure', () {
    test('is equal only for the same permission', () {
      const microphone = SpeechPermissionDeniedFailure(
        SpeechPermissionKind.microphone,
      );
      expect(
        microphone,
        const SpeechPermissionDeniedFailure(SpeechPermissionKind.microphone),
      );
      expect(
        microphone,
        isNot(
          const SpeechPermissionDeniedFailure(
            SpeechPermissionKind.speechRecognition,
            message: 'Steady is not allowed to use the microphone.',
          ),
        ),
      );
    });
  });

  group('FakeSpeechRecognizer', () {
    test('drives a session to its last event, then closes', () async {
      final recognizer = FakeSpeechRecognizer();
      final session = switch (await recognizer.start(localeId: 'en-US')) {
        Ok(:final value) => value,
        Err(:final failure) => fail('$failure'),
      };
      final events = <SpeechEvent>[];
      final done = session.events.listen(events.add).asFuture<void>();
      recognizer.lastSession!
        ..emit(const SpeechEvent.transcript('toast'))
        ..emit(const SpeechEvent.finished('Toast.', SpeechStopReason.silence));
      await done;
      expect(events, hasLength(2));
      expect(recognizer.startedLocales, ['en-US']);
    });

    test('a start failure is returned as set', () async {
      final recognizer = FakeSpeechRecognizer(
        startFailure: const SpeechNotAvailableFailure(),
      );
      final result = await recognizer.start();
      expect(result, isA<Err<SpeechSession>>());
      expect(
        (result as Err<SpeechSession>).failure,
        const SpeechNotAvailableFailure(),
      );
    });

    test('a failed start still cancels the running session', () async {
      final recognizer = FakeSpeechRecognizer();
      await recognizer.start();
      final running = recognizer.lastSession!;
      recognizer.startFailure = const SpeechInterruptedFailure();
      expect(await recognizer.start(), isA<Err<SpeechSession>>());
      expect(running.cancelled, isTrue);
      expect(running.ended, isTrue);
    });
  });
}
