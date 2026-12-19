import 'package:failures/failures.dart';
import 'package:workouts_domain/src/logged_workout.dart';
import 'package:workouts_domain/src/workout_answer.dart';
import 'package:workouts_domain/src/workout_plan.dart';
import 'package:workouts_domain/src/workouts_data.dart';

/// Where the plan, links and answers are kept: on this iPhone only. Each
/// write returns the data as stored.
abstract class WorkoutsRepository {
  /// The stored data. `WorkoutsData.empty` if there's none, or if what's
  /// stored isn't something Steady wrote. `Err(WorkoutsStorageFailure)` if
  /// the storage itself can't be read.
  ResultFuture<WorkoutsData> read();

  /// Stores [plan] (`WorkoutsData.withPlan`).
  /// `Err(WorkoutPlanInvalidFailure)` if `!plan.isValid`; nothing is stored.
  ResultFuture<WorkoutsData> savePlan(WorkoutPlan plan);

  /// Stores a link (`WorkoutsData.withLink`).
  ResultFuture<WorkoutsData> linkWorkoutType(
    String activityType,
    String? planItemId,
  );

  /// Stores a "yes" (`WorkoutsData.withAnswer`).
  ResultFuture<WorkoutsData> saveAnswer(WorkoutAnswer answer);

  /// Takes a "yes" back (`WorkoutsData.withoutAnswer`).
  ResultFuture<WorkoutsData> removeAnswer(DateTime date, String planItemId);

  /// Stores a workout logged by hand (`WorkoutsData.withLoggedWorkout`).
  /// `Err(LoggedWorkoutInvalidFailure)` unless `workout.isValid`; nothing is
  /// stored.
  ResultFuture<WorkoutsData> saveLoggedWorkout(LoggedWorkout workout);

  /// Removes a logged workout (`WorkoutsData.withoutLoggedWorkout`).
  ResultFuture<WorkoutsData> removeLoggedWorkout(String id);
}

/// The workout data couldn't be read or written.
class WorkoutsStorageFailure extends Failure {
  /// Creates a [WorkoutsStorageFailure].
  const WorkoutsStorageFailure(super.message, {super.cause});
}

/// A plan that [WorkoutPlan.isValid] says can't be stored was refused.
class WorkoutPlanInvalidFailure extends Failure {
  /// Creates a [WorkoutPlanInvalidFailure].
  const WorkoutPlanInvalidFailure()
    : super('A plan has at most 5 items, each with a name.');
}

/// A logged workout that [LoggedWorkout.isValid] says can't be stored was
/// refused.
class LoggedWorkoutInvalidFailure extends Failure {
  /// Creates a [LoggedWorkoutInvalidFailure].
  const LoggedWorkoutInvalidFailure()
    : super('A logged workout needs a name, and minutes from 1 to 1440.');
}
