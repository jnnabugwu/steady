// These tests check the Dart side of the wire format against a fake of the
// iOS side. The fake encodes our reading of WorkoutReminderChannel.swift,
// not a recording of it: a real lock-screen answer still needs a check on a
// physical iPhone (#295).
import 'package:failures/failures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workout_reminder_data/workout_reminder_data.dart';
import 'package:workout_reminder_domain/workout_reminder_domain.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel(workoutReminderChannelName);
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

  test('the channel has its own name', () {
    expect(workoutReminderChannelName, 'steady/workout_reminder');
  });

  test(
    'schedule sends each notice with its day, time, text and items',
    () async {
      final scheduler = MethodChannelWorkoutReminderScheduler();
      final result = await scheduler.schedule([
        WorkoutReminderNotice(
          kind: WorkoutReminderKind.morning,
          at: DateTime(2026, 12, 14, 8),
          title: 'T',
          body: 'B',
          planItemIds: const ['a'],
        ),
        WorkoutReminderNotice(
          kind: WorkoutReminderKind.evening,
          at: DateTime(2027, 1, 3, 19, 5),
          title: 'T2',
          body: 'B2',
          planItemIds: const ['a', 'b'],
        ),
      ]);
      expect(result, isOkWith(unit));
      expect(calls.single.method, 'schedule');
      expect(calls.single.arguments, {
        'notices': [
          {
            'id': '2026-12-14.morning',
            'kind': 'morning',
            'date': '2026-12-14',
            'hour': 8,
            'minute': 0,
            'title': 'T',
            'body': 'B',
            'itemIds': ['a'],
          },
          {
            'id': '2027-01-03.evening',
            'kind': 'evening',
            'date': '2027-01-03',
            'hour': 19,
            'minute': 5,
            'title': 'T2',
            'body': 'B2',
            'itemIds': ['a', 'b'],
          },
        ],
      });
    },
  );

  test('scheduling nothing sends an empty list, which cancels them', () async {
    await MethodChannelWorkoutReminderScheduler().schedule(const []);
    expect(calls.single.arguments, {'notices': <Object?>[]});
  });

  test('permission decodes each answer', () async {
    final scheduler = MethodChannelWorkoutReminderScheduler();
    for (final (wire, expected) in [
      ('allowed', WorkoutReminderPermission.allowed),
      ('denied', WorkoutReminderPermission.denied),
      ('notDetermined', WorkoutReminderPermission.notDetermined),
    ]) {
      reply = (_) => wire;
      expect(await scheduler.permission(), isOkWith(expected));
      expect(await scheduler.requestPermission(), isOkWith(expected));
    }
  });

  test('an unknown permission is a failure, not a guess', () async {
    reply = (_) => 'provisional';
    expect(
      await MethodChannelWorkoutReminderScheduler().permission(),
      isA<Err<WorkoutReminderPermission>>(),
    );
  });

  test(
    'pendingAnswers decodes yes answers and skips ones it does not know',
    () {
      final answers = decodeWorkoutReminderAnswers([
        {
          'date': '2026-12-14',
          'status': 'yes',
          'itemIds': ['a', 'b'],
          'answeredAt': 1000,
        },
        {
          'date': '2026-12-15',
          'status': 'notToday',
          'itemIds': ['a'],
          'answeredAt': 2000,
        },
        {
          'date': '2026-02-30',
          'status': 'yes',
          'itemIds': ['a'],
          'answeredAt': 3000,
        },
        {
          'date': '2026-12-16',
          'status': 'yes',
          'itemIds': <String>[],
          'answeredAt': 4,
        },
        {
          'date': '2026-12-17',
          'status': 'yes',
          'itemIds': ['a'],
        },
        'junk',
      ]);
      expect(answers, [
        WorkoutReminderAnswer(
          date: DateTime(2026, 12, 14),
          planItemIds: const ['a', 'b'],
          answeredAt: DateTime.fromMillisecondsSinceEpoch(1000),
        ),
      ]);
    },
  );

  test('pendingAnswers over the channel', () async {
    reply = (call) => [
      {
        'date': '2026-12-14',
        'status': 'yes',
        'itemIds': ['a'],
        'answeredAt': 5000,
      },
    ];
    final result = await MethodChannelWorkoutReminderScheduler()
        .pendingAnswers();
    expect(calls.single.method, 'pendingAnswers');
    expect(result, isA<Ok<List<WorkoutReminderAnswer>>>());
  });

  test('clearAnswers sends each date and answeredAt', () async {
    await MethodChannelWorkoutReminderScheduler().clearAnswers([
      WorkoutReminderAnswer(
        date: DateTime(2026, 12, 14),
        planItemIds: const ['a'],
        answeredAt: DateTime.fromMillisecondsSinceEpoch(7000),
      ),
    ]);
    expect(calls.single.method, 'clearAnswers');
    expect(calls.single.arguments, {
      'answers': [
        {'date': '2026-12-14', 'answeredAt': 7000},
      ],
    });
  });

  test('answersArrived fires on the native call', () async {
    final scheduler = MethodChannelWorkoutReminderScheduler();
    final arrived = scheduler.answersArrived.first;
    await messenger.handlePlatformMessage(
      workoutReminderChannelName,
      const StandardMethodCodec().encodeMethodCall(
        const MethodCall('answersArrived'),
      ),
      (_) {},
    );
    await arrived;
  });

  test('a platform error is a PlatformChannelFailure', () async {
    reply = (_) => throw PlatformException(code: 'scheduleFailed');
    final result = await MethodChannelWorkoutReminderScheduler().schedule(
      const [],
    );
    expect(result, isA<Err<Unit>>());
    expect((result as Err<Unit>).failure, isA<PlatformChannelFailure>());
  });
}

Matcher isOkWith(Object? value) =>
    isA<Ok<Object?>>().having((ok) => ok.value, 'value', value);
