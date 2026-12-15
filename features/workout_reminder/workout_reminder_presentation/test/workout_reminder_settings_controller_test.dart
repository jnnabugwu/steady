import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workout_reminder_domain/testing.dart';
import 'package:workout_reminder_domain/workout_reminder_domain.dart';
import 'package:workout_reminder_presentation/workout_reminder_presentation.dart';
import 'package:workouts_domain/testing.dart';
import 'package:workouts_domain/workouts_domain.dart';

void main() {
  late FakeWorkoutReminderScheduler scheduler;
  late InMemoryWorkoutReminderSettingsRepository settings;
  late InMemoryWorkoutsRepository workouts;

  ProviderContainer makeContainer() {
    final container = ProviderContainer(
      overrides: [
        workoutReminderSchedulerProvider.overrideWithValue(scheduler),
        workoutReminderSettingsRepositoryProvider.overrideWithValue(settings),
        workoutReminderClockProvider.overrideWithValue(
          () => DateTime(2026, 12, 14, 9),
        ),
        workoutReminderReadWorkoutsDataProvider.overrideWithValue(
          workouts.read,
        ),
        workoutReminderSaveYesProvider.overrideWithValue(
          (date, id) async => const Ok(unit),
        ),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  WorkoutReminderSettingsController controllerOf(ProviderContainer c) =>
      c.read(workoutReminderSettingsControllerProvider.notifier);

  setUp(() {
    scheduler = FakeWorkoutReminderScheduler();
    settings = InMemoryWorkoutReminderSettingsRepository();
    workouts = InMemoryWorkoutsRepository(
      const WorkoutsData(
        plan: WorkoutPlan(
          items: [
            PlanItem(
              id: 'lift',
              name: 'Lift',
              timesPerWeek: 3,
              days: [DateTime.monday],
            ),
          ],
        ),
      ),
    );
  });

  test('starts with both off and the permission as iOS has it', () async {
    final view = await makeContainer().read(
      workoutReminderSettingsControllerProvider.future,
    );
    expect(view.settings, WorkoutReminderSettings.initial);
    expect(view.permission, WorkoutReminderPermission.notDetermined);
    expect(scheduler.permissionRequests, 0);
  });

  test('turning one on asks iOS first, saves and schedules', () async {
    final c = makeContainer();
    final result = await controllerOf(c).setWorkoutReminders(evening: true);
    expect(result, WorkoutReminderChange.saved);
    expect(scheduler.permissionRequests, 1);
    expect(settings.settings.eveningEnabled, isTrue);
    expect(settings.settings.morningEnabled, isFalse);
    expect(scheduler.scheduled, isNotEmpty);
    expect(
      c.read(workoutReminderSettingsControllerProvider).requireValue.settings,
      settings.settings,
    );
  });

  test('both at once ask once', () async {
    final c = makeContainer();
    await controllerOf(c).setWorkoutReminders(morning: true, evening: true);
    expect(scheduler.permissionRequests, 1);
    expect(settings.settings.morningEnabled, isTrue);
    expect(settings.settings.eveningEnabled, isTrue);
  });

  test('already allowed: no sheet', () async {
    scheduler.permissionNow = WorkoutReminderPermission.allowed;
    await controllerOf(makeContainer()).setWorkoutReminders(morning: true);
    expect(scheduler.permissionRequests, 0);
    expect(settings.settings.morningEnabled, isTrue);
  });

  test('a no from iOS leaves it off and says so', () async {
    scheduler.answerOnRequest = WorkoutReminderPermission.denied;
    final c = makeContainer();
    final result = await controllerOf(c).setWorkoutReminders(morning: true);
    expect(result, WorkoutReminderChange.notAllowed);
    expect(settings.settings.morningEnabled, isFalse);
    expect(
      c.read(workoutReminderSettingsControllerProvider).requireValue.permission,
      WorkoutReminderPermission.denied,
    );
  });

  test('already denied: no sheet again, still off', () async {
    scheduler.permissionNow = WorkoutReminderPermission.denied;
    final result = await controllerOf(
      makeContainer(),
    ).setWorkoutReminders(evening: true);
    expect(result, WorkoutReminderChange.notAllowed);
    expect(scheduler.permissionRequests, 0);
    expect(settings.settings.eveningEnabled, isFalse);
  });

  test('turning off never asks, and cancels', () async {
    settings.settings = WorkoutReminderSettings.initial.copyWith(
      morningEnabled: true,
      eveningEnabled: true,
    );
    scheduler.permissionNow = WorkoutReminderPermission.denied;
    final result = await controllerOf(
      makeContainer(),
    ).setWorkoutReminders(morning: false, evening: false);
    expect(result, WorkoutReminderChange.saved);
    expect(scheduler.permissionRequests, 0);
    expect(settings.settings.anyEnabled, isFalse);
    expect(scheduler.scheduleCalls, 1, reason: 'the schedule is re-run');
    expect(scheduler.scheduled, isEmpty);
  });

  test(
    'the permission is read again after it changed in iOS Settings',
    () async {
      scheduler.permissionNow = WorkoutReminderPermission.denied;
      final c = makeContainer();
      expect(
        (await c.read(
          workoutReminderSettingsControllerProvider.future,
        )).permission,
        WorkoutReminderPermission.denied,
      );
      scheduler.permissionNow = WorkoutReminderPermission.allowed;
      await controllerOf(c).refreshWorkoutReminderPermission();
      expect(
        c
            .read(workoutReminderSettingsControllerProvider)
            .requireValue
            .permission,
        WorkoutReminderPermission.allowed,
      );
    },
  );

  test('null leaves the other one as it is', () async {
    settings.settings = WorkoutReminderSettings.initial.copyWith(
      morningEnabled: true,
    );
    scheduler.permissionNow = WorkoutReminderPermission.allowed;
    await controllerOf(makeContainer()).setWorkoutReminders(evening: true);
    expect(settings.settings.morningEnabled, isTrue);
    expect(settings.settings.eveningEnabled, isTrue);
  });

  test('changing a time keeps the switch and saves', () async {
    settings.settings = WorkoutReminderSettings.initial.copyWith(
      eveningEnabled: true,
    );
    final c = makeContainer();
    final result = await controllerOf(
      c,
    ).changeEveningWorkoutReminderTime(hour: 20, minute: 15);
    expect(result, WorkoutReminderChange.saved);
    expect(settings.settings.eveningHour, 20);
    expect(settings.settings.eveningMinute, 15);
    expect(settings.settings.eveningEnabled, isTrue);
    await controllerOf(c).changeMorningWorkoutReminderTime(hour: 7, minute: 0);
    expect(settings.settings.morningHour, 7);
  });

  test('a failed read is a failed change, and does not stick', () async {
    settings.failWith = const WorkoutReminderStorageFailure('no');
    final c = makeContainer();
    expect(
      await controllerOf(c).setWorkoutReminders(morning: true),
      WorkoutReminderChange.failed,
    );
    expect(scheduler.permissionRequests, 0);
  });

  test('a failed write is a failed change', () async {
    scheduler.permissionNow = WorkoutReminderPermission.allowed;
    final c = makeContainer();
    await c.read(workoutReminderSettingsControllerProvider.future);
    settings.failWith = const WorkoutReminderStorageFailure('no');
    expect(
      await controllerOf(c).setWorkoutReminders(morning: true),
      WorkoutReminderChange.failed,
    );
  });

  test('opens iOS Settings', () async {
    expect(
      await controllerOf(makeContainer()).openNotificationSettings(),
      true,
    );
    expect(scheduler.settingsOpened, 1);
  });
}
