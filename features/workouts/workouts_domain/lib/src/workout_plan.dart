import 'package:freezed_annotation/freezed_annotation.dart';

part 'workout_plan.freezed.dart';

/// The most items a plan holds.
const int workoutPlanMaxItems = 5;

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
  }) = _PlanItem;

  const PlanItem._();

  /// Whether the item is planned for [weekday] (`DateTime.weekday`).
  bool plannedOn(int weekday) => days.contains(weekday);

  /// Whether the item can be stored: times a week 1 to 7 (also asserted on
  /// construction, which release builds skip), a name, and every day 1 to 7.
  bool get isValid =>
      timesPerWeek >= 1 &&
      timesPerWeek <= 7 &&
      name.trim().isNotEmpty &&
      days.every((d) => d >= 1 && d <= 7);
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
  /// each valid, with ids that are all different. Repositories refuse a plan
  /// that isn't (`WorkoutPlanInvalidFailure`).
  bool get isValid =>
      items.length <= workoutPlanMaxItems &&
      items.every((i) => i.isValid) &&
      {for (final i in items) i.id}.length == items.length;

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
