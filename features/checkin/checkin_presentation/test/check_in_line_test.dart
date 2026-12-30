import 'package:checkin_presentation/src/check_in_line.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  String line(DateTime now, {bool newWeek = false}) => checkInLine(
    DateTime(now.year, now.month, now.day),
    now: now,
    newWeek: newWeek,
  );

  test('the date picks the line: the same all day, another the next', () {
    final morning = line(DateTime(2026, 10, 22, 6));
    expect(line(DateTime(2026, 10, 22, 14)), morning);
    expect(line(DateTime(2026, 10, 22, 20, 59)), morning);
    expect(line(DateTime(2026, 10, 23, 14)), isNot(morning));
  });

  test('every line comes round, by day and by night', () {
    Set<String> over(int days, int hour) => {
      for (var i = 0; i < days; i++) line(DateTime(2026, 10, 1 + i, hour)),
    };
    expect(over(11, 14), checkInDayLines.toSet());
    expect(over(3, 22), checkInNightLines.toSet());
  });

  test('the night lines run from 9 PM to 6 AM', () {
    for (final (hour, minute, night) in [
      (17, 0, false),
      (20, 59, false),
      (21, 0, true),
      (0, 0, true),
      (5, 59, true),
      (6, 0, false),
    ]) {
      final now = DateTime(2026, 10, 22, hour, minute);
      expect(isCharlesNight(now), night, reason: '$hour:$minute');
      expect(
        (night ? checkInNightLines : checkInDayLines).contains(line(now)),
        isTrue,
        reason: '$hour:$minute',
      );
    }
  });

  test("a week's first day never talks about a pile", () {
    final seen = {
      for (var i = 0; i < 60; i++)
        line(DateTime(2026, 10, 1 + i, 14), newWeek: true),
    };
    expect(seen, checkInDayLines.toSet().difference(checkInPileLines));
    expect(checkInDayLines, containsAll(checkInPileLines));
  });

  test('a daylight saving change skips and repeats nothing', () {
    // Clocks change on 2026-11-01 in the US, where CI runs its tests.
    for (var d = 28; d < 38; d++) {
      final at = checkInDayLines.indexOf(line(DateTime(2026, 10, d, 14)));
      final next = checkInDayLines.indexOf(line(DateTime(2026, 10, d + 1, 14)));
      expect(next, (at + 1) % checkInDayLines.length);
    }
  });

  test('curly apostrophes only', () {
    for (final line in [...checkInDayLines, ...checkInNightLines]) {
      expect(line, isNot(contains("'")));
    }
  });
}
