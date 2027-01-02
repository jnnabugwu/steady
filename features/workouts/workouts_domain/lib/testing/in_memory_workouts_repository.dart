import 'package:failures/failures.dart';
import 'package:workouts_domain/workouts_domain.dart';

/// A [WorkoutsRepository] in memory, for tests.
class InMemoryWorkoutsRepository implements WorkoutsRepository {
  /// Creates a store holding [data].
  InMemoryWorkoutsRepository([this.data = WorkoutsData.empty]);

  /// The stored data.
  WorkoutsData data;

  /// When set, every call fails with it.
  Failure? failWith;

  ResultFuture<WorkoutsData> _change(
    WorkoutsData Function(WorkoutsData) change,
  ) async {
    if (failWith != null) return Err(failWith!);
    return Ok(data = change(data));
  }

  @override
  ResultFuture<WorkoutsData> read() async =>
      failWith != null ? Err(failWith!) : Ok(data);

  @override
  ResultFuture<WorkoutsData> savePlan(WorkoutPlan plan) async {
    if (failWith != null) return Err(failWith!);
    if (!plan.isValid) return const Err(WorkoutPlanInvalidFailure());
    return await _change((d) => d.withPlan(plan));
  }

  @override
  ResultFuture<WorkoutsData> linkWorkoutType(
    String activityType,
    String? planItemId,
  ) => _change((d) => d.withLink(activityType, planItemId));

  @override
  ResultFuture<WorkoutsData> saveAnswer(WorkoutAnswer answer) =>
      _change((d) => d.withAnswer(answer));

  @override
  ResultFuture<WorkoutsData> removeAnswer(DateTime date, String planItemId) =>
      _change((d) => d.withoutAnswer(date, planItemId));

  @override
  ResultFuture<WorkoutsData> saveLoggedWorkout(LoggedWorkout workout) async {
    if (failWith != null) return Err(failWith!);
    if (!workout.isValid) return const Err(LoggedWorkoutInvalidFailure());
    return await _change((d) => d.withLoggedWorkout(workout));
  }

  @override
  ResultFuture<WorkoutsData> removeLoggedWorkout(String id) =>
      _change((d) => d.withoutLoggedWorkout(id));

  @override
  ResultFuture<WorkoutsData> saveSession(WorkoutSession session) async {
    if (failWith != null) return Err(failWith!);
    if (!session.isValid) return const Err(WorkoutSessionInvalidFailure());
    return await _change((d) => d.withSession(session));
  }

  @override
  ResultFuture<WorkoutsData> removeSession(String id) =>
      _change((d) => d.withoutSession(id));
}
