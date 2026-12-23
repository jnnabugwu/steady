import 'package:checkin_domain/checkin_domain.dart';
import 'package:ui_kit/ui_kit.dart';

/// Maps to `ui_kit`'s status ladder for the swatches and stones.
/// Presentation-only: `CheckInStatus` stays its own domain enum.
LoggingStatus loggingStatusFor(CheckInStatus status) => switch (status) {
  CheckInStatus.logged => LoggingStatus.logged,
  CheckInStatus.partial => LoggingStatus.partial,
  CheckInStatus.skipped => LoggingStatus.skipped,
};

/// A status's name on its button. In a week with a promise ([promised]) the
/// check-in answers it; otherwise it's about how the day went. Only the
/// first answer differs.
String checkInLabel(CheckInStatus status, {required bool promised}) =>
    switch (status) {
      CheckInStatus.logged => promised ? 'Kept it' : 'Went well',
      CheckInStatus.partial => 'Partly',
      CheckInStatus.skipped => 'Not today',
    };

/// A week in one line, or `null` with no check-ins: "5 of 6 days went
/// well", or, in a week with a promise, "3 of 6 days kept". Partly is
/// neither: the counts beside it say "partly" on their own. With no day that
/// went well it only says "2 days checked in", never "0 of 2".
String? weekHeadline(
  Iterable<LoggingStatus?> statuses, {
  required bool promised,
}) {
  final checkedIn = statuses.nonNulls.toList();
  if (checkedIn.isEmpty) return null;
  final counted = checkedIn.where((s) => s == LoggingStatus.logged).length;
  final days = checkedIn.length == 1 ? 'day' : 'days';
  if (!promised && counted == 0) return '${checkedIn.length} $days checked in';
  return '$counted of ${checkedIn.length} $days '
      '${promised ? 'kept' : 'went well'}';
}
