// The workout reminders (#295) wired the way the app wires them: the real
// override list on iOS, real files in a temp directory, and the two channels
// the reminders reach (the reminder's own, and Health's) mocked at the
// channel. The mock of `steady/workout_reminder` is our reading of
// WorkoutReminderChannel.swift, not a recording: a real lock-screen answer
// still needs a check on a physical iPhone.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_sync_data/health_sync_data.dart';
import 'package:steady/providers.dart';
import 'package:steady/usage_sharing.dart';
import 'package:steady/workout_reminders.dart';
import 'package:workout_reminder_data/workout_reminder_data.dart';
import 'package:workout_reminder_domain/workout_reminder_domain.dart';
import 'package:workout_reminder_presentation/workout_reminder_presentation.dart';
import 'package:workouts_domain/workouts_domain.dart';
import 'package:workouts_presentation/workouts_presentation.dart';

import 'helpers/fake_post_hog.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const reminderChannel = MethodChannel(workoutReminderChannelName);
  const healthChannel = MethodChannel(HealthKitChannel.name);
  const pathChannel = MethodChannel('plugins.flutter.io/path_provider');

  // Monday 2026-12-14, 9 AM; its week is Fri Dec 11 to Thu Dec 17.
  final now = DateTime(2026, 12, 14, 9);
  const lift = PlanItem(
    id: 'lift',
    name: 'Lift',
    timesPerWeek: 3,
    days: [DateTime.monday],
  );

  late Directory support;
  late FakePostHogClient postHogClient;
  late PostHogAnalytics postHog;
  late List<MethodCall> reminderCalls;
  late List<Map<Object?, Object?>> pending;
  late String permission;

  ProviderContainer ios() => ProviderContainer.test(
    overrides: [
      ...appProviderOverridesFor(isIOS: true),
      workoutReminderClockProvider.overrideWithValue(() => now),
      // Usage events through the real sink (an App Store install, sharing
      // on) to a fake PostHog client.
      postHogAnalyticsProvider.overrideWithValue(postHog),
    ],
  );

  /// What reached PostHog, once the sink has set up.
  Future<List<List<Object>>> sent() async {
    await postHog.status;
    return [
      for (final (name, properties) in postHogClient.captured)
        [name, properties],
    ];
  }

  setUp(() {
    support = Directory.systemTemp.createTempSync('steady_support');
    postHogClient = FakePostHogClient();
    postHog = sharingPostHog(postHogClient);
    reminderCalls = [];
    pending = [];
    permission = 'notDetermined';
    messenger
      ..setMockMethodCallHandler(
        pathChannel,
        (call) async => call.method == 'getApplicationSupportDirectory'
            ? support.path
            : null,
      )
      ..setMockMethodCallHandler(healthChannel, (call) async => <Object?>[])
      ..setMockMethodCallHandler(reminderChannel, (call) async {
        reminderCalls.add(call);
        switch (call.method) {
          case 'permission':
            return permission;
          case 'requestPermission':
            permission = 'allowed';
            return permission;
          case 'pendingAnswers':
            return pending;
          case 'clearAnswers':
            // As iOS does: by date and answeredAt.
            final cleared = [
              for (final a in (call.arguments as Map)['answers'] as List)
                if (a case {'date': final d, 'answeredAt': final t}) '$d@$t',
            ];
            pending.removeWhere(
              (p) => cleared.contains('${p['date']}@${p['answeredAt']}'),
            );
            return null;
        }
        return null;
      });
  });

  tearDown(() {
    messenger
      ..setMockMethodCallHandler(pathChannel, null)
      ..setMockMethodCallHandler(healthChannel, null)
      ..setMockMethodCallHandler(reminderChannel, null);
    support.deleteSync(recursive: true);
  });

  List<Map<Object?, Object?>> lastSchedule() {
    final call = reminderCalls.lastWhere((c) => c.method == 'schedule');
    return [
      for (final n in (call.arguments as Map)['notices'] as List)
        n as Map<Object?, Object?>,
    ];
  }

  test('iOS binds the reminders to their own channel and '
      'workout_reminders.json; elsewhere they are unbound', () async {
    final c = ios();
    expect(c.read(workoutReminderSupportAvailableProvider), isTrue);
    expect(
      c.read(workoutReminderSchedulerProvider),
      isA<MethodChannelWorkoutReminderScheduler>(),
    );
    expect(
      c.read(workoutReminderSettingsRepositoryProvider),
      isA<FileWorkoutReminderSettingsRepository>(),
    );

    final other = ProviderContainer.test(
      overrides: appProviderOverridesFor(isIOS: false),
    );
    expect(other.read(workoutReminderSupportAvailableProvider), isFalse);
    expect(
      await setWorkoutReminders(other, evening: true),
      WorkoutReminderChange.failed,
    );
    expect(await readWorkoutReminders(other), isNull);
  });

  test('both start off, and nothing is asked or scheduled unasked', () async {
    final c = ios();
    final view = await readWorkoutReminders(c);
    expect(view?.settings.anyEnabled, isFalse);
    expect(view?.permission, WorkoutReminderPermission.notDetermined);
    // Read twice (build, then the refresh), never asked.
    expect(reminderCalls.map((c) => c.method), ['permission', 'permission']);
    expect(File('${support.path}/workout_reminders.json').existsSync(), false);
  });

  test('turning the evening on asks iOS, saves to the file and schedules '
      'only planned days', () async {
    final c = ios();
    await c
        .read(workoutsControllerProvider.notifier)
        .savePlan(const WorkoutPlan(items: [lift]));

    expect(
      await setWorkoutReminders(c, evening: true),
      WorkoutReminderChange.saved,
    );

    expect(reminderCalls.map((c) => c.method), contains('requestPermission'));
    final stored = jsonDecode(
      File('${support.path}/workout_reminders.json').readAsStringSync(),
    ) as Map<String, Object?>;
    expect((stored['evening']! as Map)['enabled'], isTrue);
    expect((stored['morning']! as Map)['enabled'], isFalse);
    // Mondays only: today at 7:30 PM, and no morning notices.
    final notices = lastSchedule();
    expect(notices.map((n) => n['id']), ['2026-12-14.evening']);
    expect(notices.single['title'], 'Did you get Lift in?');
    expect(notices.single['itemIds'], ['lift']);
    expect(notices.single['hour'], 19);
    expect(notices.single['minute'], 30);
  });

  test('a lock-screen "Yes, I did" is saved to the workout week on the next '
      "sync, cleared, and tonight's question goes", () async {
    final c = ios();
    await c
        .read(workoutsControllerProvider.notifier)
        .savePlan(const WorkoutPlan(items: [lift]));
    await setWorkoutReminders(c, evening: true);
    expect(lastSchedule(), isNotEmpty);

    pending.add({
      'date': '2026-12-14',
      'status': 'yes',
      'itemIds': ['lift'],
      'answeredAt': 1,
    });
    await c.read(workoutReminderSyncProvider.notifier).syncWorkoutReminders();

    final data = await c.read(workoutsControllerProvider.future);
    expect(data.answers.single.planItemId, 'lift');
    expect(data.answers.single.date, DateTime(2026, 12, 14));
    expect(pending, isEmpty, reason: 'cleared once saved');
    expect(reminderCalls.map((c) => c.method), contains('clearAnswers'));
    expect(lastSchedule(), isEmpty);
    // The answer is a usage event: yes, never which workout or when.
    expect(await sent(), [
      [
        'workout_answered',
        {'yes': true},
      ],
    ]);
    // It is in the workout week's own file, not the reminder's.
    expect(
      File('${support.path}/workouts.json').readAsStringSync(),
      contains('lift'),
    );
  });

  test('turning one off cancels what was scheduled', () async {
    final c = ios();
    await c
        .read(workoutsControllerProvider.notifier)
        .savePlan(const WorkoutPlan(items: [lift]));
    await setWorkoutReminders(c, evening: true);
    await setWorkoutReminders(c, evening: false);
    expect(lastSchedule(), isEmpty);
  });

  test('a no from iOS leaves it off', () async {
    final c = ios();
    messenger.setMockMethodCallHandler(reminderChannel, (call) async {
      reminderCalls.add(call);
      return switch (call.method) {
        'permission' || 'requestPermission' => 'denied',
        'pendingAnswers' => <Object?>[],
        _ => null,
      };
    });
    expect(
      await setWorkoutReminders(c, morning: true),
      WorkoutReminderChange.notAllowed,
    );
    final view = await readWorkoutReminders(c);
    expect(view?.settings.morningEnabled, isFalse);
  });

  test('the switches on screen: a saved change is a usage event with both '
      'switches, and only the flipped one changes', () async {
    final c = ios();
    expect(await readWorkoutReminderSwitches(c), (
      morning: false,
      evening: false,
    ));
    expect(
      await changeWorkoutReminderSwitches(c, morning: false, evening: true),
      isTrue,
    );
    expect(await readWorkoutReminderSwitches(c), (
      morning: false,
      evening: true,
    ));
    expect(await sent(), [
      [
        'workout_reminders_changed',
        {'morning': false, 'evening': true},
      ],
    ]);
  });

  test(
    'the switches on screen: a no from iOS answers false, sends nothing',
    () async {
      final c = ios();
      messenger.setMockMethodCallHandler(reminderChannel, (call) async {
        reminderCalls.add(call);
        return switch (call.method) {
          'permission' || 'requestPermission' => 'denied',
          'pendingAnswers' => <Object?>[],
          _ => null,
        };
      });
      expect(
        await changeWorkoutReminderSwitches(c, morning: true, evening: false),
        isFalse,
      );
      expect(await sent(), isEmpty);
      expect(await readWorkoutReminderSwitches(c), (
        morning: false,
        evening: false,
      ));
    },
  );
}
