import 'package:freezed_annotation/freezed_annotation.dart';

part 'workout_answer.freezed.dart';

/// A "yes, I did it" for a planned workout Health didn't record (no watch,
/// or it wasn't worn). Kept on the phone only, shown apart from a recorded
/// workout, and **never written to Apple Health**
/// (`docs/technical_decisions.md`, "A workout week", point 4).
@freezed
abstract class WorkoutAnswer with _$WorkoutAnswer {
  /// Creates an answer for the plan item [planItemId] on [date].
  const factory WorkoutAnswer({
    /// The day it was for, at local midnight.
    required DateTime date,

    /// The `PlanItem.id` the person said yes to.
    required String planItemId,

    /// When the person answered.
    required DateTime answeredAt,
  }) = _WorkoutAnswer;

  const WorkoutAnswer._();

  /// Whether this and [other] are the same day and item. A day and an item
  /// hold one answer, so a second "yes" replaces the first.
  bool sameSlot(WorkoutAnswer other) =>
      planItemId == other.planItemId && _day(date) == _day(other.date);
}

DateTime _day(DateTime d) {
  final local = d.toLocal();
  return DateTime(local.year, local.month, local.day);
}
