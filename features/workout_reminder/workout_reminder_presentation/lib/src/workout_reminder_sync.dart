import 'dart:async';
import 'dart:developer' as developer;

import 'package:failures/failures.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:workout_reminder_domain/workout_reminder_domain.dart';
import 'package:workout_reminder_presentation/src/providers.dart';
import 'package:workout_reminder_presentation/src/workout_reminder_items.dart';
import 'package:workouts_domain/workouts_domain.dart';

part 'workout_reminder_sync.g.dart';

/// What one [WorkoutReminderSync.syncWorkoutReminders] did.
typedef WorkoutReminderSyncResult = ({
  List<DateTime> savedDays,
  List<WorkoutReminderNotice> scheduled,
});

/// Brings the phone's workout notifications in line with Steady (#295). Run
/// at launch, on every return to the app, after every answer or workout
/// read, and when an answer arrives while Steady is running:
///
/// 1. **Saves "Yes, I did" answers given on the lock screen** as "yes"
///    answers for each item they asked about, through the workout week's
///    own controller (so the card and Week update). Each is cleared only
///    once every item is saved, so a failure leaves it for next time. This
///    happens even when the reminders have since been turned off. "Not
///    today" was never kept: it saves nothing.
/// 2. **Schedules the next week** ([workoutReminderNotices]), from the plan,
///    what Health recorded and the "yes" answers; or none while both are
///    off. If the settings, the plan or Health can't be read, the schedule
///    is left as it is until the next sync: a locked iPhone can't read
///    Health, and counting that as no workouts would say the whole plan is
///    left.
///
/// Runs one at a time: a call made while one is running runs after it, so
/// two never read the same answers.
///
/// `keepAlive`: app-scoped, like the reminders themselves.
@Riverpod(keepAlive: true)
class WorkoutReminderSync extends _$WorkoutReminderSync {
  Future<void> _queue = Future<void>.value();

  @override
  void build() {}

  /// Domain event: WorkoutRemindersSynced.
  Future<WorkoutReminderSyncResult> syncWorkoutReminders() {
    final next = _queue.then((_) => _sync());
    _queue = next.then<void>((_) {}, onError: (Object _) {});
    return next;
  }

  Future<WorkoutReminderSyncResult> _sync() async {
    final scheduler = ref.read(workoutReminderSchedulerProvider);
    final savedDays = await _saveAnswers(scheduler);

    final WorkoutReminderSettings settings;
    switch (await ref.read(workoutReminderSettingsRepositoryProvider).read()) {
      case Ok(:final value):
        settings = value;
      case Err(:final failure):
        // Leave the schedule as it is: cancelling it over a storage hiccup
        // would silently stop reminders someone turned on.
        return _logged<WorkoutReminderSyncResult>(failure, (
          savedDays: savedDays,
          scheduled: const <WorkoutReminderNotice>[],
        ));
    }

    var notices = const <WorkoutReminderNotice>[];
    if (settings.anyEnabled) {
      final now = ref.read(workoutReminderClockProvider)();
      final today = DateTime(now.year, now.month, now.day);
      final WorkoutsData data;
      switch (await _readData()) {
        case Ok(:final value):
          data = value;
        case Err(:final failure):
          return _logged<WorkoutReminderSyncResult>(failure, (
            savedDays: savedDays,
            scheduled: const <WorkoutReminderNotice>[],
          ));
      }
      final week = workoutReminderWeekOf(today);
      final List<HealthWorkout> workouts;
      switch (await _readHealth(week.first, now)) {
        case Ok(:final value):
          workouts = value;
        case Err(:final failure):
          return _logged<WorkoutReminderSyncResult>(failure, (
            savedDays: savedDays,
            scheduled: const <WorkoutReminderNotice>[],
          ));
      }
      notices = workoutReminderNotices(
        now: now,
        settings: settings,
        items: workoutReminderItems(
          data: data,
          workouts: workouts,
          today: today,
        ),
        weekOf: workoutReminderWeekOf,
      );
    }
    if (await scheduler.schedule(notices) case Err(:final failure)) {
      _logged(failure, null);
    }
    return (savedDays: savedDays, scheduled: notices);
  }

  Future<List<DateTime>> _saveAnswers(
    WorkoutReminderScheduler scheduler,
  ) async {
    final List<WorkoutReminderAnswer> answers;
    switch (await scheduler.pendingAnswers()) {
      case Ok(:final value):
        answers = [...value]
          ..sort((a, b) => a.answeredAt.compareTo(b.answeredAt));
      case Err(:final failure):
        return _logged<List<DateTime>>(failure, const []);
    }
    final saveYes = ref.read(workoutReminderSaveYesProvider);
    final saved = <WorkoutReminderAnswer>[];
    for (final answer in answers) {
      var all = true;
      for (final id in answer.planItemIds) {
        if (await saveYes(answer.date, id) case Err(:final failure)) {
          _logged(failure, null);
          all = false;
        }
      }
      if (all) saved.add(answer);
    }
    if (saved.isNotEmpty) {
      if (await scheduler.clearAnswers(saved) case Err(:final failure)) {
        // Saved but not cleared: saved again next time, to the same value
        // (a day and an item hold one "yes").
        _logged(failure, null);
      }
    }
    return [for (final a in saved) a.date];
  }

  ResultFuture<WorkoutsData> _readData() async {
    try {
      return await ref.read(workoutReminderReadWorkoutsDataProvider)();
    } on Object catch (e) {
      return Err(UnknownFailure(e.toString(), cause: e));
    }
  }

  ResultFuture<List<HealthWorkout>> _readHealth(
    DateTime from,
    DateTime to,
  ) async {
    try {
      return await ref.read(workoutReminderReadHealthWorkoutsProvider)(
        from,
        to,
      );
    } on Object catch (e) {
      return Err(UnknownFailure(e.toString(), cause: e));
    }
  }

  T _logged<T>(Failure failure, T fallback) {
    developer.log(
      'Workout reminders: ${failure.message}',
      name: 'steady',
      error: failure.cause ?? failure,
    );
    return fallback;
  }
}
