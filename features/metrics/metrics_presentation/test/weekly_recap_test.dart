import 'package:daily_metrics_domain/daily_metrics_domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metrics_presentation/metrics_presentation.dart';

DateTime _dec(int day) => DateTime(2026, 12, day);

void main() {
  // Friday 25 December 2026: the recap is Fri 18 to Thu 24.
  final friday = _dec(25);

  group('recapWeek', () {
    test('is the last finished Friday to Thursday week, all week long', () {
      for (var d = 25; d <= 31; d++) {
        final week = recapWeek(DateTime(2026, 12, d, 21, 30));
        expect(week.start, _dec(18), reason: 'Dec $d');
        expect(week.end, _dec(24), reason: 'Dec $d');
        expect(week.days, hasLength(7), reason: 'Dec $d');
      }
    });

    test('the Thursday before still looks a week further back', () {
      expect(recapWeek(_dec(24)).start, _dec(11));
      expect(recapWeek(_dec(24)).end, _dec(17));
    });

    test('runs across a new year', () {
      final week = recapWeek(DateTime(2027, 1, 8));
      expect(week.start, DateTime(2027));
      expect(recapWeek(DateTime(2027, 1, 2)).start, _dec(25));
      expect(recapWeek(DateTime(2027, 1, 2)).end, _dec(31));
    });

    test('is seven local midnights across a clock change', () {
      // US clocks go back on Sunday 1 November 2026 and forward on Sunday
      // 14 March 2027; scripts/test.sh runs in America/Chicago.
      for (final (today, start) in [
        (DateTime(2026, 11, 6), DateTime(2026, 10, 30)),
        (DateTime(2027, 3, 19), DateTime(2027, 3, 12)),
      ]) {
        expect(recapWeek(today).days, [
          for (var i = 0; i < 7; i++)
            DateTime(start.year, start.month, start.day + i),
        ]);
      }
    });
  });

  test('the recap shows on Friday and Saturday only', () {
    expect(
      [
        for (var d = 24; d <= 31; d++)
          if (isRecapDay(_dec(d))) d,
      ],
      [25, 26],
    );
  });

  group('hasRecap', () {
    final week = recapWeek(friday);

    test('nothing in the week, or only outside it: no recap', () {
      expect(hasRecap(week, const []), isFalse);
      expect(
        hasRecap(week, [
          DailyMetric(date: _dec(17), steps: 9000),
          DailyMetric(date: _dec(18)),
          DailyMetric(date: friday, loggingStatus: LoggingStatus.logged),
        ]),
        isFalse,
      );
    });

    test('one check-in is enough, a skipped one too', () {
      for (final status in LoggingStatus.values) {
        expect(
          hasRecap(week, [DailyMetric(date: _dec(24), loggingStatus: status)]),
          isTrue,
          reason: status.name,
        );
      }
    });

    test('so is one number', () {
      expect(hasRecap(week, [DailyMetric(date: _dec(18), steps: 1)]), isTrue);
    });
  });

  group('averageOver', () {
    final week = recapWeek(friday).days;

    test('every day of the week, and none outside it', () {
      final days = [
        for (final (i, kcal) in const [
          2140, 2410, 2280, 1960, 2050, 1980, 2230, //
        ].indexed)
          DailyMetric(date: _dec(18 + i), caloriesEaten: kcal),
        DailyMetric(date: _dec(17), caloriesEaten: 9000),
        DailyMetric(date: friday, caloriesEaten: 9000),
      ];
      expect(averageOver(MetricKind.eaten, week, days), (value: 2150, days: 7));
    });

    test('a missing day is left out, never a zero', () {
      final days = [
        DailyMetric(date: _dec(18), steps: 6000),
        DailyMetric(date: _dec(19), caloriesEaten: 2000),
        DailyMetric(date: _dec(20), steps: 9001),
      ];
      expect(averageOver(MetricKind.steps, week, days), (value: 7501, days: 2));
    });

    test('a recorded zero counts', () {
      final days = [
        DailyMetric(date: _dec(18), steps: 0),
        DailyMetric(date: _dec(19), steps: 100),
      ];
      expect(averageOver(MetricKind.steps, week, days), (value: 50, days: 2));
    });

    test('burned is active plus resting', () {
      final days = [
        DailyMetric(
          date: _dec(18),
          caloriesBurnedActive: 600,
          caloriesBurnedBasal: 1800,
        ),
      ];
      expect(averageOver(MetricKind.burned, week, days), (
        value: 2400,
        days: 1,
      ));
    });

    test('no values: no average', () {
      expect(averageOver(MetricKind.eaten, week, const []), isNull);
    });
  });

  group('recapWeight', () {
    WeightReading on(int day, double kg) => (day: _dec(day), kg: kg);

    test('Friday to Friday when both have a weigh-in', () {
      final weight = recapWeight([
        on(16, 85),
        on(18, 83.3),
        on(22, 83),
        on(25, 82.7),
      ], friday)!;
      expect(weight.from, on(18, 83.3));
      expect(weight.to, on(25, 82.7));
      expect(weight.fromIsFriday, isTrue);
      expect(weight.toIsFriday, isTrue);
      expect(recapWeightDeltaKg(weight), closeTo(-0.6, 0.0001));
      expect(recapWeightPercent(weight), -0.7);
    });

    test('no weigh-in last Friday: the closest, after or before it', () {
      final after = recapWeight([
        on(14, 84),
        on(19, 83.2),
        on(25, 82),
      ], friday)!;
      expect(after.from, on(19, 83.2));
      expect(after.fromIsFriday, isFalse);

      final before = recapWeight([on(17, 84), on(20, 83), on(25, 82)], friday)!;
      expect(before.from, on(17, 84));
    });

    test('a tie goes to the earlier one, whatever order they come in', () {
      final weight = recapWeight([on(25, 82), on(20, 83), on(16, 84)], friday)!;
      expect(weight.from, on(16, 84));
    });

    test('no weigh-in this Friday: the latest', () {
      final weight = recapWeight([on(18, 83.3), on(23, 82.9)], friday)!;
      expect(weight.to, on(23, 82.9));
      expect(weight.toIsFriday, isFalse);
    });

    test("on Saturday, Friday's still wins over Saturday's", () {
      final weight = recapWeight([
        on(18, 83.3),
        on(25, 82.7),
        on(26, 82.1),
      ], _dec(26))!;
      expect(weight.to, on(25, 82.7));
    });

    test("on Saturday with none on Friday, Saturday's is the latest", () {
      final weight = recapWeight([on(18, 83.3), on(26, 82.1)], _dec(26))!;
      expect(weight.to, on(26, 82.1));
      expect(weight.toIsFriday, isFalse);
    });

    test('it never starts from this week: a gap runs from before it', () {
      final weight = recapWeight([on(2, 84), on(5, 83.8), on(25, 82)], friday)!;
      expect(weight.from, on(5, 83.8));
      expect(weight.fromIsFriday, isFalse);
      expect(weight.to, on(25, 82));

      final newcomer = recapWeight([on(25, 82), on(26, 81.9)], _dec(26))!;
      expect(newcomer.from, isNull);
      expect(newcomer.fromIsFriday, isFalse);
    });

    test('one weigh-in for both sides: a weight and no change', () {
      for (final only in [on(18, 83.3), on(21, 83), on(25, 82.7)]) {
        final weight = recapWeight([only], friday)!;
        expect(weight.to, only);
        expect(weight.from, isNull);
        expect(recapWeightDeltaKg(weight), isNull);
        expect(recapWeightPercent(weight), isNull);
      }
    });

    test('none, or only after today: nothing', () {
      expect(recapWeight(const [], friday), isNull);
      expect(recapWeight([on(26, 82)], friday), isNull);
    });

    test('up is as plain as down', () {
      final weight = recapWeight([on(18, 80), on(25, 80.4)], friday)!;
      expect(recapWeightPercent(weight), 0.5);
    });
  });
}
