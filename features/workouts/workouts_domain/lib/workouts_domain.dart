/// The workout week (#291, tracking #297): a plan of up to 5 items, links
/// from Apple Health's workout types to plan items, the person's own "yes"
/// answers, workouts logged by hand (#340), the workouts inside a plan and the
/// sets done in them (#558), and `workoutWeek`, the pure view of a
/// Friday-Thursday week.
///
/// Device-only (CLAUDE.md §7). `package:workouts_domain/testing.dart` has the
/// in-memory repository.
library;

export 'src/logged_workout.dart';
export 'src/plan_reading_consent.dart';
export 'src/plan_workout.dart';
export 'src/workout_answer.dart';
export 'src/workout_plan.dart';
export 'src/workout_session.dart';
export 'src/workout_type_names.dart';
export 'src/workout_week.dart';
export 'src/workouts_data.dart';
export 'src/workouts_repository.dart';
