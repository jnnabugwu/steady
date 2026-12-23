import 'package:checkin_domain/checkin_domain.dart';
import 'package:checkin_presentation/src/check_in_format.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

void main() {
  const partly = LoggingStatus.partial;
  const well = LoggingStatus.logged;
  const notToday = LoggingStatus.skipped;

  group('weekHeadline with no promise', () {
    String? headline(List<LoggingStatus?> days) =>
        weekHeadline(days, promised: false);

    test('counts the days that went well, out of days checked in', () {
      expect(headline([well, partly, notToday, null]), '1 of 3 days went well');
      expect(headline([well]), '1 of 1 day went well');
    });

    test('never says that none went well', () {
      expect(headline([partly]), '1 day checked in');
      expect(headline([partly, notToday]), '2 days checked in');
    });

    test('nothing for a week with no check-ins', () {
      expect(headline([null, null]), isNull);
    });
  });

  test('only the first answer depends on the promise', () {
    List<String> labels({required bool promised}) => [
      for (final status in CheckInStatus.values)
        checkInLabel(status, promised: promised),
    ];
    expect(labels(promised: false), ['Went well', 'Partly', 'Not today']);
    expect(labels(promised: true), ['Kept it', 'Partly', 'Not today']);
  });
}
