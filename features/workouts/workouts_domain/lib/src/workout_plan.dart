import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:workouts_domain/src/plan_workout.dart';

part 'workout_plan.freezed.dart';

/// The most items a plan holds.
const int workoutPlanMaxItems = 5;

/// A new plan item's id, the one scheme for every screen that adds an item
/// (onboarding's screen 5, the plan screen and the setup from Today):
/// `w<microseconds since epoch at [now]>-<sequence>`, with [sequence]
/// counting up within one screen so two items added in the same instant
/// differ. Never derived from the item's name or workout type, so a new
/// item can't pick up the Health links or "yes" answers an old, removed
/// item left under the same id.
///
/// An item keeps its id for life: every edit (name, times, days) and every
/// screen copies it, which is what keeps its links and answers attached.
String newPlanItemId(DateTime now, int sequence) =>
    'w${now.microsecondsSinceEpoch}-$sequence';

/// One thing the person plans to do in a week ("Lift", 3 times). Only "how
/// many times": there are no durations, calories or other goals
/// (`docs/technical_decisions.md`, "A workout week", point 2).
@freezed
abstract class PlanItem with _$PlanItem {
  /// Creates an item that's planned [timesPerWeek] times a week.
  @Assert('timesPerWeek >= 1 && timesPerWeek <= 7', 'times a week is 1 to 7')
  const factory PlanItem({
    /// Stable for the item's life: links and answers point at it.
    required String id,

    /// What the person calls it.
    required String name,

    /// How many times a week, 1 to 7.
    required int timesPerWeek,

    /// Optional days it's planned for, as `DateTime.monday`..`sunday`
    /// (1 to 7). Empty: no fixed days.
    @Default(<int>[]) List<int> days,

    /// What's inside it, if the person's plan says (#558): "Lift" holds
    /// Day 1, Day 2 and Day 3. They stay one item, since Apple Health
    /// records all three as the same type. Empty: just a name and times.
    @Default(<PlanWorkout>[]) List<PlanWorkout> workouts,
  }) = _PlanItem;

  const PlanItem._();

  /// Whether the item is planned for [weekday] (`DateTime.weekday`).
  bool plannedOn(int weekday) => days.contains(weekday);

  /// Whether the item can be stored: times a week 1 to 7 (also asserted on
  /// construction, which release builds skip), a name, every day 1 to 7, and
  /// every workout valid.
  bool get isValid =>
      timesPerWeek >= 1 &&
      timesPerWeek <= 7 &&
      name.trim().isNotEmpty &&
      days.every((d) => d >= 1 && d <= 7) &&
      workouts.every((w) => w.isValid);
}

/// The week's plan: up to [workoutPlanMaxItems] items. Empty is no plan.
@freezed
abstract class WorkoutPlan with _$WorkoutPlan {
  /// Creates a plan of [items].
  const factory WorkoutPlan({@Default(<PlanItem>[]) List<PlanItem> items}) =
      _WorkoutPlan;

  const WorkoutPlan._();

  /// No plan.
  static const empty = WorkoutPlan();

  /// Whether the plan can be stored: at most [workoutPlanMaxItems] items,
  /// each valid, with ids that are all different, and the same for the
  /// workouts inside them. Repositories refuse a plan
  /// that isn't (`WorkoutPlanInvalidFailure`).
  bool get isValid =>
      items.length <= workoutPlanMaxItems &&
      items.every((i) => i.isValid) &&
      {for (final i in items) i.id}.length == items.length &&
      {for (final w in workouts) w.id}.length == workouts.length;

  /// Every item's workouts, in plan order.
  List<PlanWorkout> get workouts => [for (final i in items) ...i.workouts];

  /// What the person's workouts train in their own words, once each ignoring
  /// case: offered on every other workout, after [WorkoutFocus.builtIn].
  List<WorkoutFocus> get ownFocuses {
    final own = <WorkoutFocus>[];
    for (final focus in workouts.expand((w) => w.focuses)) {
      if (!focus.isBuiltIn && !own.any(focus.sameAs)) own.add(focus);
    }
    return own;
  }

  /// Whether there's nothing planned.
  bool get isEmpty => items.isEmpty;

  /// The item with [id], or `null`.
  PlanItem? itemById(String id) {
    for (final item in items) {
      if (item.id == id) return item;
    }
    return null;
  }
}
