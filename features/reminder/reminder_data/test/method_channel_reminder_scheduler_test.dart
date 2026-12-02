// These tests check the Dart side of the wire format against a fake of the
// iOS side. The fake encodes our reading of CheckInReminderChannel.swift,
// not a recording of it: a real lock-screen answer still needs a check on a
// physical iPhone (#211).
import 'package:failures/failures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reminder_data/reminder_data.dart';
import 'package:reminder_domain/reminder_domain.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel(checkInReminderChannelName);
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  late List<MethodCall> calls;
  late Object? Function(MethodCall call) reply;

  setUp(() {
    calls = [];
    reply = (_) => null;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return reply(call);
    });
  });

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test('schedule sends each day and time, and the copy', () async {
    final scheduler = MethodChannelReminderScheduler();
    final result = await scheduler.schedule(
      [DateTime(2026, 12, 2, 20, 30), DateTime(2027, 1, 3, 7, 5)],
      title: 'T',
      body: 'B',
    );
    expect(result, isOkWith(unit));
    expect(calls.single.method, 'schedule');
    expect(calls.single.arguments, {
      'reminders': [
        {'date': '2026-12-02', 'hour': 20, 'minute': 30},
        {'date': '2027-01-03', 'hour': 7, 'minute': 5},
      ],
      'title': 'T',
      'body': 'B',
    });
  });

  test('permission decodes each answer', () async {
    final scheduler = MethodChannelReminderScheduler();
    for (final (wire, expected) in [
      ('allowed', ReminderPermission.allowed),
      ('denied', ReminderPermission.denied),
      ('notDetermined', ReminderPermission.notDetermined),
    ]) {
      reply = (_) => wire;
      expect(await scheduler.permission(), isOkWith(expected));
      expect(await scheduler.requestPermission(), isOkWith(expected));
    }
  });

  test('an unknown permission is a failure, not a guess', () async {
    reply = (_) => 'provisional';
    expect(
      await MethodChannelReminderScheduler().permission(),
      isA<Err<ReminderPermission>>(),
    );
  });

  test('pendingAnswers decodes answers and skips ones it does not know', () {
    final answers = decodeReminderAnswers([
      {'date': '2026-12-02', 'status': 'partial', 'answeredAt': 1000},
      {'date': '2026-12-03', 'status': 'maybe', 'answeredAt': 2000},
      {'date': '2026-02-30', 'status': 'logged', 'answeredAt': 3000},
      {'date': '2026-12-04', 'status': 'skipped'},
      'junk',
    ]);
    expect(answers, [
      ReminderAnswer(
        date: DateTime(2026, 12, 2),
        choice: ReminderChoice.partial,
        answeredAt: DateTime.fromMillisecondsSinceEpoch(1000),
      ),
    ]);
  });

  test('clearAnswers sends each date with its answeredAt', () async {
    await MethodChannelReminderScheduler().clearAnswers([
      ReminderAnswer(
        date: DateTime(2026, 12, 2),
        choice: ReminderChoice.logged,
        answeredAt: DateTime.fromMillisecondsSinceEpoch(1234),
      ),
    ]);
    expect(calls.single.method, 'clearAnswers');
    expect(calls.single.arguments, {
      'answers': [
        {'date': '2026-12-02', 'answeredAt': 1234},
      ],
    });
  });

  test('a PlatformException is a PlatformChannelFailure', () async {
    reply = (_) => throw PlatformException(code: 'scheduleFailed');
    final result = await MethodChannelReminderScheduler().schedule(
      const [],
      title: 'T',
      body: 'B',
    );
    expect(
      result,
      isA<Err<Unit>>().having(
        (e) => e.failure,
        'failure',
        isA<PlatformChannelFailure>().having(
          (f) => f.code,
          'code',
          'scheduleFailed',
        ),
      ),
    );
  });

  test('answersArrived fires when iOS says an answer landed', () async {
    final scheduler = MethodChannelReminderScheduler();
    final arrived = expectLater(scheduler.answersArrived, emits(null));
    await messenger.handlePlatformMessage(
      checkInReminderChannelName,
      const StandardMethodCodec().encodeMethodCall(
        const MethodCall('answersArrived'),
      ),
      (_) {},
    );
    await arrived;
  });
}

Matcher isOkWith(Object? value) =>
    isA<Ok<Object?>>().having((ok) => ok.value, 'value', value);
