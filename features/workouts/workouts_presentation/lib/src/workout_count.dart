import 'package:workouts_domain/workouts_domain.dart';

/// The most stones a row draws: a full row of seven, the plan's own limit
/// (times a week is 1 to 7) and the Week grid's seven days (#312).
const workoutStoneRowMax = 7;

/// Whether [count] is past a full row: from eight, Today's card shows a
/// number ("8×") instead of stones, and the Week tab a number beside the
/// row's name. What's counted (Apple Health workouts and "yes" answers)
/// isn't capped; only the plan is.
bool isManyWorkouts(int count) => count > workoutStoneRowMax;

/// "8×": the number a row shows once [isManyWorkouts].
String workoutManyLabel(int count) => '$count×';

/// The row's summary: "2 of 3" up to seven, "8 this week · 5 planned" past
/// it. Never "extra" or "over": only what was done and what was planned.
String workoutCountSummary(PlanItemWeek item) => isManyWorkouts(item.count)
    ? '${item.count} this week · ${item.item.timesPerWeek} planned'
    : '${item.count} of ${item.item.timesPerWeek}';

/// What a screen reader says for a row, "Lift: 8 this week, 5 planned" past
/// seven, "Lift: 2 of 3 this week" up to it.
String workoutCountSemantics(PlanItemWeek item) => isManyWorkouts(item.count)
    ? '${item.item.name}: ${item.count} this week, '
          '${item.item.timesPerWeek} planned'
    : '${item.item.name}: ${item.count} of ${item.item.timesPerWeek} '
          'this week';
