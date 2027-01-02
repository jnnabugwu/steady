import 'package:failures/failures.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:workouts_domain/workouts_domain.dart';
import 'package:workouts_presentation/src/providers.dart';
import 'package:workouts_presentation/src/workout_week_window.dart';
import 'package:workouts_presentation/src/workouts_controller.dart';

part 'workout_week_state.g.dart';

DateTime _midnight(DateTime d) {
  final local = d.toLocal();
  return DateTime(local.year, local.month, local.day);
}

/// What one read of Apple Health's workouts found.
class RecordedWorkouts {
  /// Creates a read's result.
  const RecordedWorkouts(this.workouts, {this.failed = false});

  /// Nothing recorded, and nothing wrong (no Health bound).
  static const none = RecordedWorkouts([]);

  /// The workouts, oldest first. Empty when [failed].
  final List<HealthWorkout> workouts;

  /// Whether the read failed. Then [workouts] says nothing about what Health
  /// has, so nothing may claim Health has no workout.
  final bool failed;
}

/// What Apple Health recorded from [first] to [last] (local midnights,
/// inclusive), oldest first, read live and held in memory only (CLAUDE.md
/// §1, §7). Empty where there's no Health. A failed read is empty too, but
/// says so ([RecordedWorkouts.failed]): the plan and the person's own "yes"
/// answers still show without it, and the question stays quiet.
///
/// Auto-dispose, so the workouts live only while a screen shows them. The
/// app invalidates it on every return to the foreground, so a workout
/// recorded while Steady was away shows up.
@riverpod
Future<RecordedWorkouts> recordedWorkouts(
  Ref ref,
  DateTime first,
  DateTime last,
) async {
  final health = ref.watch(workoutsHealthKitRepositoryProvider);
  if (health == null) return RecordedWorkouts.none;
  final end = DateTime(last.year, last.month, last.day + 1);
  return switch (await health.workoutsBetween(first, end)) {
    Ok(:final value) => RecordedWorkouts(value),
    Err() => const RecordedWorkouts([], failed: true),
  };
}

/// One Friday-Thursday week of workouts against the plan, with what Today
/// and the Week tab show.
class WorkoutWeekState {
  /// Creates the state from the pure [week] and the week's recorded
  /// [workouts] (oldest first).
  const WorkoutWeekState({
    required this.day,
    required this.week,
    required this.workouts,
    this.readFailed = false,
  });

  /// The local day the week was built around (midnight).
  final DateTime day;

  /// The pure week (`workoutWeekOf`).
  final WorkoutWeek week;

  /// Every workout Health recorded in the week, oldest first.
  final List<HealthWorkout> workouts;

  /// Whether reading Health's workouts failed, so [workouts] is empty for
  /// want of a read, not because Health has none.
  final bool readFailed;

  /// Whether the person has a plan.
  bool get hasPlan => week.items.isNotEmpty;

  /// Whether there's anything to show: a plan, or a workout this week,
  /// recorded, logged by hand or done from the plan.
  bool get hasAnything =>
      hasPlan ||
      workouts.isNotEmpty ||
      week.allLogged.isNotEmpty ||
      week.unrecordedSessions.isNotEmpty;

  /// Workouts recorded today that aren't toward a plan item: "not in the
  /// plan", an item that left the plan, or a type not chosen for yet.
  List<HealthWorkout> get otherToday => [
    for (final w in [...week.other, ...week.unlinked])
      if (_midnight(w.start) == day) w,
  ]..sort((a, b) => a.start.compareTo(b.start));

  /// Whether [item]'s week has anything done on [date]: a workout Health
  /// recorded, one logged by hand or done from the plan, or a "yes".
  bool doneOn(PlanItemWeek item, DateTime date) =>
      item.recorded.any((w) => _midnight(w.start) == date) ||
      item.logged.any((w) => _midnight(w.date) == date) ||
      item.sessions.any((s) => _midnight(s.date) == date) ||
      item.saidYes.any((a) => _midnight(a.date) == date);

  /// The workout type recorded this week that the person hasn't chosen for,
  /// to ask about: its workouts count toward nothing until they do. `null`
  /// with no plan to count toward.
  String? get typeToAskAbout => hasPlan ? week.unlinkedTypes.firstOrNull : null;

  /// The first plan item that's planned for today with nothing recorded and
  /// no "yes", and that [dismissed] (item ids) hasn't dropped: the one to
  /// ask about. `null` when there's no question.
  ///
  /// Never asked when Health couldn't be read (it would claim Health has
  /// nothing), nor while a workout of a type not yet chosen for was recorded
  /// today: it may be this item's, and the question says Health has none.
  PlanItemWeek? questionItem(Set<String> dismissed) {
    if (readFailed) return null;
    if (week.unlinked.any((w) => _midnight(w.start) == day)) return null;
    for (final item in week.items) {
      if (item.item.plannedOn(day.weekday) &&
          !doneOn(item, day) &&
          !dismissed.contains(item.item.id)) {
        return item;
      }
    }
    return null;
  }
}

Duration? _retryUnlessFailure(int retryCount, Object error) =>
    error is Failure ? null : ProviderContainer.defaultRetry(retryCount, error);

/// The workout week around [day] (normalised to local midnight inside):
/// the stored plan, links and answers with Health's workouts. Recomputes
/// after every answer ([workoutsControllerProvider]) without reading
/// Health again; Health is read again when [recordedWorkoutsProvider] is
/// invalidated.
///
/// Throws the storage's `Failure` into `AsyncError` when the plan can't be
/// read.
@Riverpod(retry: _retryUnlessFailure)
Future<WorkoutWeekState> workoutWeekState(Ref ref, DateTime day) async {
  final today = _midnight(day);
  final window = workoutWindowContaining(today);
  final data = await ref.watch(workoutsControllerProvider.future);
  final read = await ref.watch(
    recordedWorkoutsProvider(window.first, window.last).future,
  );
  final workouts = read.workouts;
  final week = workoutWeekOf(data, workouts, window);
  return WorkoutWeekState(
    day: today,
    week: week,
    readFailed: read.failed,
    workouts: [
      for (final w in workouts)
        if (!_midnight(w.start).isBefore(window.first) &&
            !_midnight(w.start).isAfter(window.last))
          w,
    ]..sort((a, b) => a.start.compareTo(b.start)),
  );
}

/// Whether Today shows the workout card for [day]: only where the workout
/// week is bound and there's a plan or a workout this week (or it's still
/// reading). The app leaves the card out of Today's column otherwise, so a
/// hidden card takes no spacing.
@riverpod
bool todayWorkoutsVisible(Ref ref, DateTime day) {
  if (!ref.watch(workoutsSupportAvailableProvider)) return false;
  final state = ref.watch(workoutWeekStateProvider(_midnight(day)));
  final value = state.value;
  if (value == null) return !state.hasError;
  return value.hasAnything;
}

/// The plan items the person answered "Not today" to, for one day: so the
/// question is gone after one answer.
///
/// In memory only, like Today's "Not tonight" for the coach: "no" isn't
/// kept anywhere, and a relaunch asks again. `keepAlive`, so it outlives
/// Today's rebuilds.
@Riverpod(keepAlive: true)
class WorkoutQuestionDismissals extends _$WorkoutQuestionDismissals {
  @override
  Map<DateTime, Set<String>> build() => const {};

  /// Domain event: WorkoutNotTodayAnswered.
  void answerNotToday(DateTime date, String planItemId) {
    final day = _midnight(date);
    state = {
      // Only the day answered for is kept: older days never matter again.
      day: {...?state[day], planItemId},
    };
  }
}
