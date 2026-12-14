import 'package:metrics_domain/metrics_domain.dart';
import 'package:workouts_domain/workouts_domain.dart';

/// The Friday-Thursday week containing [day], as local midnights. The same
/// week the cairn uses (`weekStartFor`), so the two can't disagree.
WorkoutWindow workoutWindowContaining(DateTime day) {
  final local = day.toLocal();
  final start = weekStartFor(DateTime(local.year, local.month, local.day));
  return (
    first: start,
    // Calendar arithmetic, not `Duration(days: 6)`: across a DST change that
    // would land off midnight.
    last: DateTime(start.year, start.month, start.day + 6),
  );
}
