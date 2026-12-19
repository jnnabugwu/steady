import 'package:failures/failures.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:workouts_domain/workouts_domain.dart';
import 'package:workouts_presentation/src/providers.dart';

part 'workouts_controller.g.dart';

Duration? _retryUnlessFailure(int retryCount, Object error) =>
    error is Failure ? null : ProviderContainer.defaultRetry(retryCount, error);

/// The plan, the links, the "yes" answers and the workouts logged by hand
/// (`workouts.json`).
///
/// App-scoped, since Today's card, the Week tab's view and the setup all
/// read it. Each event writes through the repository and, when it's stored,
/// moves the state to what's stored; **when it isn't, the state stays as it
/// was** and the caller gets the `Err` to show in its own place, so a failed
/// save never blanks a plan that is on screen. A plan with no `workouts.json`
/// is `WorkoutsData.empty`.
@Riverpod(keepAlive: true, retry: _retryUnlessFailure)
class WorkoutsController extends _$WorkoutsController {
  @override
  Future<WorkoutsData> build() async {
    final result = await ref.watch(workoutsRepositoryProvider).read();
    return switch (result) {
      Ok(:final value) => value,
      Err(:final failure) => throw failure,
    };
  }

  /// Domain event: WorkoutPlanSaved.
  ///
  /// A link to an item that left the plan becomes unlinked, and answers for
  /// it are dropped (`WorkoutsData.withPlan`). `Err(WorkoutPlanInvalidFailure)`
  /// for a plan of more than 5 items, or an item with no name.
  Future<Result<WorkoutsData>> savePlan(WorkoutPlan plan) =>
      _write((repo) => repo.savePlan(plan));

  /// Domain event: WorkoutTypeLinked.
  ///
  /// Counts workouts of [activityType] toward the plan item [planItemId], or
  /// toward "not in the plan" when it's `null`.
  Future<Result<WorkoutsData>> linkWorkoutType(
    String activityType,
    String? planItemId,
  ) => _write((repo) => repo.linkWorkoutType(activityType, planItemId));

  /// Domain event: WorkoutYesAnswered.
  ///
  /// "Yes, I did it" for a planned workout Health didn't record. Kept on the
  /// phone only; never written to Apple Health.
  Future<Result<WorkoutsData>> answerYes(DateTime date, String planItemId) {
    // The local calendar day: a UTC instant near midnight can be another day.
    final local = date.toLocal();
    final answer = WorkoutAnswer(
      date: DateTime(local.year, local.month, local.day),
      planItemId: planItemId,
      answeredAt: ref.read(workoutsClockProvider)(),
    );
    return _write((repo) => repo.saveAnswer(answer));
  }

  /// Domain event: WorkoutYesWithdrawn.
  Future<Result<WorkoutsData>> withdrawYes(DateTime date, String planItemId) =>
      _write((repo) => repo.removeAnswer(date, planItemId));

  /// Domain event: WorkoutLogged.
  ///
  /// A workout the person logged by hand (#340), on [date]'s local day:
  /// toward [planItemId] if given, else the item [activityType] is linked
  /// to, else "Other". Kept on the phone only; never written to Apple
  /// Health, and no calories. Returns the stored workout, whose id undoes it
  /// ([removeLoggedWorkout]). `Err(LoggedWorkoutInvalidFailure)` for an
  /// empty name or minutes outside 1 to 1440.
  Future<Result<LoggedWorkout>> logWorkout({
    required DateTime date,
    required String name,
    String? planItemId,
    String? activityType,
    int? minutes,
  }) async {
    final local = date.toLocal();
    final now = ref.read(workoutsClockProvider)();
    final workout = LoggedWorkout(
      id: newLoggedWorkoutId(now),
      date: DateTime(local.year, local.month, local.day),
      name: name.trim(),
      loggedAt: now,
      planItemId: planItemId,
      activityType: activityType,
      minutes: minutes,
    );
    final result = await _write((repo) => repo.saveLoggedWorkout(workout));
    return switch (result) {
      Ok(:final value) => Ok(
        value.logged.firstWhere((w) => w.id == workout.id),
      ),
      Err(:final failure) => Err(failure),
    };
  }

  /// Domain event: LoggedWorkoutRemoved.
  ///
  /// Undo, or Delete from the week.
  Future<Result<WorkoutsData>> removeLoggedWorkout(String id) =>
      _write((repo) => repo.removeLoggedWorkout(id));

  Future<Result<WorkoutsData>> _write(
    ResultFuture<WorkoutsData> Function(WorkoutsRepository repo) write,
  ) async {
    final result = await write(ref.read(workoutsRepositoryProvider));
    if (ref.mounted && result is Ok<WorkoutsData>) {
      state = AsyncData(result.value);
    }
    return result;
  }
}
