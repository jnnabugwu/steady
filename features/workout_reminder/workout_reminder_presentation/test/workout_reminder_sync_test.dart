import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:workout_reminder_domain/testing.dart';
import 'package:workout_reminder_domain/workout_reminder_domain.dart';
import 'package:workout_reminder_presentation/workout_reminder_presentation.dart';
import 'package:workouts_domain/testing.dart';
import 'package:workouts_domain/workouts_domain.dart';

// 2026-12-14 is a Monday; its week is Fri Dec 11 to Thu Dec 17.
final monday = DateTime(2026, 12, 14);
final thursday = DateTime(2026, 12, 17);
final now = DateTime(2026, 12, 14, 9);

const lift = PlanItem(
  id: 'lift',
  name: 'Lift',
  timesPerWeek: 3,
  days: [DateTime.monday, DateTime.thursday],
);
const tennis = PlanItem(id: 'tennis', name: 'Tennis', timesPerWeek: 2);

const eveningOn = WorkoutReminderSettings(
  morningEnabled: false,
  morningHour: 8,
  morningMinute: 0,
  eveningEnabled: true,
  eveningHour: 19,
  eveningMinute: 30,
);

HealthWorkout recorded(String type, DateTime start) => HealthWorkout(
  activityType: type,
  start: start,
  end: start.add(const Duration(hours: 1)),
  durationSeconds: 3600,
);

void main() {
  late FakeWorkoutReminderScheduler scheduler;
  late InMemoryWorkoutReminderSettingsRepository settings;
  late InMemoryWorkoutsRepository workouts;
  late List<HealthWorkout> health;
  late Exception? healthThrows;
  late Failure? healthFails;
  late Failure? saveYesFails;

  ProviderContainer makeContainer() {
    final container = ProviderContainer(
      overrides: [
        workoutReminderSchedulerProvider.overrideWithValue(scheduler),
        workoutReminderSettingsRepositoryProvider.overrideWithValue(settings),
        workoutReminderClockProvider.overrideWithValue(() => now),
        workoutReminderReadWorkoutsDataProvider.overrideWithValue(
          workouts.read,
        ),
        workoutReminderReadHealthWorkoutsProvider.overrideWithValue((
          from,
          to,
        ) async {
          if (healthThrows != null) throw healthThrows!;
          if (healthFails != null) return Err(healthFails!);
          return Ok(health);
        }),
        workoutReminderSaveYesProvider.overrideWithValue((date, id) async {
          if (saveYesFails != null) return Err(saveYesFails!);
          final saved = await workouts.saveAnswer(
            WorkoutAnswer(date: date, planItemId: id, answeredAt: now),
          );
          return switch (saved) {
            Ok() => const Ok(unit),
            Err(:final failure) => Err(failure),
          };
        }),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  Future<WorkoutReminderSyncResult> sync(ProviderContainer c) =>
      c.read(workoutReminderSyncProvider.notifier).syncWorkoutReminders();

  setUp(() {
    scheduler = FakeWorkoutReminderScheduler();
    settings = InMemoryWorkoutReminderSettingsRepository(eveningOn);
    workouts = InMemoryWorkoutsRepository(
      const WorkoutsData(
        plan: WorkoutPlan(items: [lift, tennis]),
        links: {'running': 'lift', 'tennis': 'tennis'},
      ),
    );
    health = [];
    healthThrows = null;
    healthFails = null;
    saveYesFails = null;
  });

  test(
    'both off: nothing scheduled, and the old schedule is cancelled',
    () async {
      settings.settings = WorkoutReminderSettings.initial;
      final result = await sync(makeContainer());
      expect(result.scheduled, isEmpty);
      expect(scheduler.scheduleCalls, 1);
      expect(scheduler.scheduled, isEmpty);
    },
  );

  test('schedules the evening question for a planned day', () async {
    final result = await sync(makeContainer());
    expect(result.scheduled.map((n) => n.at), [
      DateTime(2026, 12, 14, 19, 30),
      DateTime(2026, 12, 17, 19, 30),
    ]);
    expect(scheduler.scheduled.first.title, 'Did you get Lift in?');
    expect(scheduler.scheduled.first.planItemIds, ['lift']);
  });

  test("a workout Health recorded today drops tonight's question", () async {
    health = [recorded('running', DateTime(2026, 12, 14, 7))];
    await sync(makeContainer());
    expect(scheduler.scheduled.map((n) => n.at), [
      DateTime(2026, 12, 17, 19, 30),
    ]);
  });

  test('a workout type not linked to the plan does not count', () async {
    health = [recorded('cycling', DateTime(2026, 12, 14, 7))];
    await sync(makeContainer());
    expect(scheduler.scheduled, hasLength(2));
  });

  // A locked iPhone can't read Health. Taking that for "nothing recorded"
  // told someone their whole plan was left (2026-12-31).
  test('Health that cannot be read leaves the schedule as it is', () async {
    health = [recorded('running', DateTime(2026, 12, 14, 7))];
    final container = makeContainer();
    await sync(container);
    final before = scheduler.scheduled;
    expect(before, hasLength(1));

    healthFails = const UnknownFailure('Protected health data is inaccessible');
    await sync(container);
    expect(scheduler.scheduled, before);

    healthFails = null;
    healthThrows = Exception('no health');
    await sync(container);
    expect(scheduler.scheduled, before);
    expect(scheduler.scheduleCalls, 1);
  });

  test('an empty plan schedules nothing', () async {
    workouts.data = WorkoutsData.empty;
    final result = await sync(makeContainer());
    expect(result.scheduled, isEmpty);
    expect(scheduler.scheduleCalls, 1);
  });

  test('a lock-screen "Yes, I did" is saved as a yes, then cleared', () async {
    scheduler.answer(
      WorkoutReminderAnswer(
        date: monday,
        planItemIds: const ['lift'],
        answeredAt: DateTime(2026, 12, 13, 19, 31),
      ),
    );
    final result = await sync(makeContainer());
    expect(result.savedDays, [monday]);
    expect(workouts.data.answers.single.planItemId, 'lift');
    expect(workouts.data.answers.single.date, monday);
    expect(scheduler.answers, isEmpty);
    // Done today now, so tonight's question is gone.
    expect(scheduler.scheduled.map((n) => n.at), [
      DateTime(2026, 12, 17, 19, 30),
    ]);
  });

  test('an answer for several items saves a yes for each', () async {
    workouts.data = workouts.data.withPlan(
      const WorkoutPlan(
        items: [
          lift,
          PlanItem(
            id: 'run',
            name: 'Run',
            timesPerWeek: 1,
            days: [DateTime.monday],
          ),
        ],
      ),
    );
    scheduler.answer(
      WorkoutReminderAnswer(
        date: monday,
        planItemIds: const ['lift', 'run'],
        answeredAt: DateTime(2026, 12, 13, 19, 31),
      ),
    );
    await sync(makeContainer());
    expect(workouts.data.answers.map((a) => a.planItemId), ['lift', 'run']);
  });

  test('an answer that fails to save is kept for next time', () async {
    scheduler.answer(
      WorkoutReminderAnswer(
        date: monday,
        planItemIds: const ['lift'],
        answeredAt: DateTime(2026, 12, 13, 19, 31),
      ),
    );
    saveYesFails = const PlatformChannelFailure('store unavailable');
    final result = await sync(makeContainer());
    expect(result.savedDays, isEmpty);
    expect(scheduler.answers, hasLength(1));
    expect(workouts.data.answers, isEmpty);
  });

  test('answers are saved even when the reminders are now off', () async {
    settings.settings = WorkoutReminderSettings.initial;
    scheduler.answer(
      WorkoutReminderAnswer(
        date: monday,
        planItemIds: const ['lift'],
        answeredAt: DateTime(2026, 12, 13, 19, 31),
      ),
    );
    await sync(makeContainer());
    expect(workouts.data.answers, hasLength(1));
    expect(scheduler.scheduled, isEmpty);
  });

  test('with no answers, nothing is written to the workout week', () async {
    await sync(makeContainer());
    expect(workouts.data.answers, isEmpty);
  });

  test('an unreadable setting leaves the schedule as it is', () async {
    settings.failWith = const WorkoutReminderStorageFailure('no');
    await sync(makeContainer());
    expect(scheduler.scheduleCalls, 0);
  });

  test('an unreadable plan leaves the schedule as it is', () async {
    workouts.failWith = const WorkoutsStorageFailure('no');
    await sync(makeContainer());
    expect(scheduler.scheduleCalls, 0);
  });

  test('two syncs at once run one after the other', () async {
    final c = makeContainer();
    await Future.wait([sync(c), sync(c)]);
    expect(scheduler.scheduleCalls, 2);
  });

  test('the morning note, next to the evening question', () async {
    settings.settings = eveningOn.copyWith(morningEnabled: true);
    // Tennis has no days: no evening question, and no "today" note.
    await sync(makeContainer());
    final kinds = scheduler.scheduled.map((n) => n.kind).toSet();
    expect(kinds, {WorkoutReminderKind.morning, WorkoutReminderKind.evening});
    expect(
      scheduler.scheduled
          .where((n) => n.kind == WorkoutReminderKind.evening)
          .every((n) => n.planItemIds.every((id) => id != 'tennis')),
      isTrue,
    );
    expect(thursday.weekday, DateTime.thursday);
  });
}
