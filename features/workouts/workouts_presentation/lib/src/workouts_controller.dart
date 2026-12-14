import 'package:failures/failures.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:workouts_domain/workouts_domain.dart';
import 'package:workouts_presentation/src/providers.dart';

part 'workouts_controller.g.dart';

Duration? _retryUnlessFailure(int retryCount, Object error) =>
    error is Failure ? null : ProviderContainer.defaultRetry(retryCount, error);

/// The plan, the links and the "yes" answers (`workouts.json`).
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
