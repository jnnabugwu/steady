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
/// check-in answers it; otherwise it's about logging.
String checkInLabel(CheckInStatus status, {required bool promised}) =>
    switch (status) {
      CheckInStatus.logged => promised ? 'Kept it' : 'Logged fully',
      CheckInStatus.partial => promised ? 'Partly' : 'Partial',
      CheckInStatus.skipped => promised ? 'Not today' : 'Skipped',
    };

/// A week in one line, or `null` with no check-ins: "5 of 6 days logged"
/// (fully or partly), or, in a week with a promise, "3 of 6 days kept".
/// Partly isn't kept: the counts beside it say "partly" on their own.
String? weekHeadline(
  Iterable<LoggingStatus?> statuses, {
  required bool promised,
}) {
  final checkedIn = statuses.nonNulls.toList();
  if (checkedIn.isEmpty) return null;
  final counted = checkedIn.where(
    (s) => promised ? s == LoggingStatus.logged : s != LoggingStatus.skipped,
  );
  return '${counted.length} of ${checkedIn.length} '
      '${checkedIn.length == 1 ? 'day' : 'days'} '
      '${promised ? 'kept' : 'logged'}';
}
