import 'package:failures/failures.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:workout_reminder_domain/workout_reminder_domain.dart';
import 'package:workouts_domain/workouts_domain.dart';

part 'providers.g.dart';

/// Reads the plan, links and "yes" answers (the workout week's own store).
typedef WorkoutReminderReadWorkoutsData = ResultFuture<WorkoutsData> Function();

/// Reads the workouts Apple Health recorded from [from] to [to], live. A
/// failure when Health can't be read (the iPhone is locked), never an empty
/// list: that would say nothing was done this week.
typedef WorkoutReminderReadHealthWorkouts =
    ResultFuture<List<HealthWorkout>> Function(DateTime from, DateTime to);

/// Saves a "yes" for the plan item [planItemId] on [date]. The app binds it
/// to the workout week's controller, so every screen showing the week
/// updates.
typedef WorkoutReminderSaveYes = ResultFuture<Unit> Function(
  DateTime date,
  String planItemId,
);

/// Whether this device has the workout reminders: `false` by default, so the
/// parked Mac and tests that don't opt in never touch the providers below.
/// `app/lib/providers.dart` sets it on iOS only.
///
/// `keepAlive`: a constant for the app's lifetime.
@Riverpod(keepAlive: true)
bool workoutReminderSupportAvailable(Ref ref) => false;

/// The phone's notifications for the workout reminders. Bound on iOS only,
/// to the `steady/workout_reminder` channel; tests use
/// `FakeWorkoutReminderScheduler`.
///
/// `keepAlive`: it holds the channel's listener for answers.
@Riverpod(keepAlive: true)
WorkoutReminderScheduler workoutReminderScheduler(Ref ref) =>
    throw UnimplementedError(
      'workoutReminderSchedulerProvider is bound on iOS only',
    );

/// Where the settings are kept (`workout_reminders.json`, device-only).
///
/// `keepAlive`: cheap; the file is the state.
@Riverpod(keepAlive: true)
WorkoutReminderSettingsRepository workoutReminderSettingsRepository(Ref ref) =>
    throw UnimplementedError(
      'workoutReminderSettingsRepositoryProvider is bound on iOS only',
    );

/// The plan, links and answers the reminders read. The app binds it to the
/// workout week's store (CLAUDE.md §9).
///
/// `keepAlive`: cheap and stateless.
@Riverpod(keepAlive: true)
WorkoutReminderReadWorkoutsData workoutReminderReadWorkoutsData(Ref ref) =>
    throw UnimplementedError(
      'workoutReminderReadWorkoutsDataProvider is bound on iOS only',
    );

/// Apple Health's workouts, read live. Unbound, it reads none.
///
/// `keepAlive`: cheap and stateless.
@Riverpod(keepAlive: true)
WorkoutReminderReadHealthWorkouts workoutReminderReadHealthWorkouts(Ref ref) =>
    (from, to) async => const Ok(<HealthWorkout>[]);

/// Where a "yes" given on the lock screen is saved.
///
/// `keepAlive`: cheap and stateless.
@Riverpod(keepAlive: true)
WorkoutReminderSaveYes workoutReminderSaveYes(Ref ref) =>
    throw UnimplementedError(
      'workoutReminderSaveYesProvider is bound on iOS only',
    );

/// The clock the reminders schedule from. Tests pin it.
///
/// `keepAlive`: cheap and stateless.
@Riverpod(keepAlive: true)
DateTime Function() workoutReminderClock(Ref ref) => DateTime.now;
