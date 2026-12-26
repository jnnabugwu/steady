import 'package:checkin_domain/checkin_domain.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:metrics_domain/metrics_domain.dart' show weekStartFor;

/// The stone friends see for [status], or `null` for none. A skipped day
/// has none, the same as a day nobody answered.
GroupStone? groupStoneFor(CheckInStatus? status) => switch (status) {
  CheckInStatus.logged => GroupStone.logged,
  CheckInStatus.partial => GroupStone.partial,
  CheckInStatus.skipped || null => null,
};

/// The days of [today]'s Friday to Thursday week, up to today.
List<DateTime> daysToSend(DateTime today) {
  final start = weekStartFor(today);
  return [
    for (var i = 0; i < 7; i++)
      if (DateTime(start.year, start.month, start.day + i) case final day
          when !day.isAfter(today))
        day,
  ];
}
