import 'package:flutter_test/flutter_test.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:metrics_presentation/metrics_presentation.dart';

void main() {
  // A Monday: the week is Fri Dec 11 to Thu Dec 17.
  final monday = DateTime(2026, 12, 14);

  group('metricPeriodsBack', () {
    test('a day in the current Friday–Thursday week is 0 back', () {
      for (final d in [11, 12, 13, 14]) {
        expect(
          metricPeriodsBack(MetricRange.week, monday, DateTime(2026, 12, d)),
          0,
          reason: 'Dec $d',
        );
      }
    });

    test('Thursday Dec 10 is the week before, and Dec 3 two before', () {
      expect(
        metricPeriodsBack(MetricRange.week, monday, DateTime(2026, 12, 10)),
        1,
      );
      expect(
        metricPeriodsBack(MetricRange.week, monday, DateTime(2026, 12, 4)),
        1,
      );
      expect(
        metricPeriodsBack(MetricRange.week, monday, DateTime(2026, 12, 3)),
        2,
      );
    });

    test('the period it gives holds the day', () {
      for (var i = 0; i < 60; i++) {
        final day = DateTime(2026, 12, 14 - i);
        for (final range in MetricRange.values) {
          final back = metricPeriodsBack(range, monday, day);
          expect(
            metricPeriod(range, monday, back: back).days,
            contains(day),
            reason: '${range.name}, Dec 14 − $i',
          );
        }
      }
    });

    test('a day after today is 0 back', () {
      expect(
        metricPeriodsBack(MetricRange.week, monday, DateTime(2026, 12, 16)),
        0,
      );
      expect(
        metricPeriodsBack(MetricRange.month, monday, DateTime(2026, 12, 20)),
        0,
      );
    });

    test('a month is 30-day blocks ending today', () {
      expect(
        metricPeriodsBack(MetricRange.month, monday, DateTime(2026, 11, 15)),
        0,
      );
      expect(
        metricPeriodsBack(MetricRange.month, monday, DateTime(2026, 11, 14)),
        1,
      );
    });

    test('a daylight saving change does not move a day', () {
      // US clocks went back on Sun Nov 1, 2026. Today is Sun Nov 8, so the
      // week is Fri Nov 6 – Thu Nov 12, and Sat Oct 31 is the week before.
      final today = DateTime(2026, 11, 8);
      expect(
        metricPeriodsBack(MetricRange.week, today, DateTime(2026, 10, 31)),
        1,
      );
      expect(
        metricPeriodsBack(MetricRange.week, today, DateTime(2026, 11, 6)),
        0,
      );
    });
  });

  group('weight readings', () {
    HealthDayTotals day(int d, {double? kg}) =>
        HealthDayTotals(date: DateTime(2026, 12, d), weightKg: kg);

    test('keep only days with a weight, oldest first', () {
      final readings = weightReadings({
        DateTime(2026, 12, 13): day(13, kg: 82),
        DateTime(2026, 12, 9): day(9, kg: 83),
        DateTime(2026, 12, 11): day(11),
      });
      expect(readings, [
        (day: DateTime(2026, 12, 9), kg: 83),
        (day: DateTime(2026, 12, 13), kg: 82.0),
      ]);
    });

    test('weightsOn gives a value per day, null for none', () {
      final readings = [(day: DateTime(2026, 12, 12), kg: 82.5)];
      expect(
        weightsOn([
          DateTime(2026, 12, 11),
          DateTime(2026, 12, 12),
          DateTime(2026, 12, 13),
        ], readings),
        [null, 82.5, null],
      );
    });

    test('the read window reaches 30 days before the period', () {
      final period = metricPeriod(MetricRange.week, monday);
      final window = weightReadWindow(period);
      expect(window.start, DateTime(2026, 11, 11));
      expect(window.end, DateTime(2026, 12, 17));
    });
  });

  group('summarizeWeight', () {
    test('counts the weigh-ins and finds latest, highest and lowest', () {
      final s = summarizeWeight([null, 83.0, 82.0, null, 82.5, null]);
      expect(s.count, 3);
      expect(s.latest, 4);
      expect(s.highest, 1);
      expect(s.lowest, 2);
    });

    test('the first wins a tie', () {
      final s = summarizeWeight([82.0, 82.0]);
      expect(s.highest, 0);
      expect(s.lowest, 0);
    });

    test('no weigh-ins is all null', () {
      final s = summarizeWeight([null, null]);
      expect(s.count, 0);
      expect(s.latest, isNull);
      expect(s.highest, isNull);
    });
  });

  group('weightChangeBefore', () {
    final readings = <WeightReading>[
      (day: DateTime(2026, 12, 4), kg: 84.0),
      (day: DateTime(2026, 12, 9), kg: 83),
      (day: DateTime(2026, 12, 13), kg: 82.5),
    ];

    test('is against the last weigh-in strictly before the day', () {
      final c = weightChangeBefore(
        readings,
        DateTime(2026, 12, 11),
        latestKg: 82.5,
      )!;
      expect(c.deltaKg, closeTo(-0.5, 1e-9));
      expect(c.since, DateTime(2026, 12, 9));
    });

    test('a weigh-in on the day itself is not before it', () {
      final c = weightChangeBefore(
        readings,
        DateTime(2026, 12, 9),
        latestKg: 82.5,
      )!;
      expect(c.since, DateTime(2026, 12, 4));
    });

    test('is null with no earlier weigh-in', () {
      expect(
        weightChangeBefore(readings, DateTime(2026, 12, 4), latestKg: 82.5),
        isNull,
      );
    });
  });

  group('weightRowFigures', () {
    // Last Friday, as the recap counts it, is Dec 18.
    final sunday = DateTime(2026, 12, 27);

    test('is null with no weigh-in', () {
      expect(weightRowFigures(const [], sunday), isNull);
    });

    test("measures the latest from last Friday's", () {
      final readings = <WeightReading>[
        (day: DateTime(2026, 12, 17), kg: 84),
        (day: DateTime(2026, 12, 18), kg: 83),
        (day: DateTime(2026, 12, 23), kg: 82.8),
        (day: DateTime(2026, 12, 25), kg: 82.5),
      ];
      final f = weightRowFigures(readings, sunday)!;
      expect(f.latest.day, DateTime(2026, 12, 25));
      expect(f.change!.since, DateTime(2026, 12, 18));
      expect(f.change!.deltaKg, closeTo(-0.5, 1e-9));
      // The recap gives the same change.
      expect(
        recapWeightDeltaKg(recapWeight(readings, sunday)!),
        f.change!.deltaKg,
      );
    });

    test('with none that Friday, from the closest to it', () {
      final f = weightRowFigures(<WeightReading>[
        (day: DateTime(2026, 12, 10), kg: 84),
        (day: DateTime(2026, 12, 19), kg: 83),
        (day: DateTime(2026, 12, 26), kg: 82.5),
      ], sunday)!;
      expect(f.change!.since, DateTime(2026, 12, 19));
    });

    test('has no change when the closest is the latest', () {
      final f = weightRowFigures(<WeightReading>[
        (day: DateTime(2026, 11, 30), kg: 84),
        (day: DateTime(2026, 12, 19), kg: 83),
      ], sunday)!;
      expect(f.latest.day, DateTime(2026, 12, 19));
      expect(f.change, isNull);
    });
  });

  group('weightWeekByWeek', () {
    test('averages each of the last four weeks, newest first', () {
      final days = metricPeriod(MetricRange.month, monday).days;
      final values = <double?>[
        for (var i = 0; i < 30; i++)
          if (i == 29 || i == 27) 80.0 + i else null,
      ];
      final weeks = weightWeekByWeek(days, values);
      expect(weeks, hasLength(4));
      expect(weeks.first.end, DateTime(2026, 12, 14));
      expect(weeks.first.count, 2);
      expect(weeks.first.averageKg, closeTo(108.0, 1e-9));
      expect(weeks[1].count, 0);
      expect(weeks[1].averageKg, isNull);
    });
  });

  group('formatWeightChange', () {
    test('kilograms stay kilograms, with a true minus', () {
      final f = formatWeightChange(-0.54, WeightUnit.kilograms);
      expect((f.value, f.unit, f.zero), ('−0.5', 'kg', false));
    });

    test('pounds and stones show pounds', () {
      expect(formatWeightChange(0.5, WeightUnit.pounds).value, '+1.1');
      final stones = formatWeightChange(-0.5, WeightUnit.stones);
      expect((stones.value, stones.unit), ('−1.1', 'lb'));
    });

    test('a change that rounds to nothing has no sign', () {
      final f = formatWeightChange(0.02, WeightUnit.kilograms);
      expect((f.value, f.zero), ('0.0', true));
    });
  });

  group('year and all time', () {
    test('years meet: one starts the day after the one before it ends', () {
      final today = DateTime(2026, 12, 14);
      expect(weightYear(today), (start: DateTime(2025, 12, 15), end: today));
      expect(weightYear(today, back: 1), (
        start: DateTime(2024, 12, 15),
        end: DateTime(2025, 12, 14),
      ));
      for (final day in [DateTime(2028, 2, 29), DateTime(2027, 2, 28)]) {
        for (var back = 0; back < 5; back++) {
          final later = weightYear(day, back: back).start;
          expect(
            weightYear(day, back: back + 1).end,
            DateTime(later.year, later.month, later.day - 1),
            reason: '$day, $back back',
          );
        }
      }
    });

    final readings = <WeightReading>[
      (day: DateTime(2025, 11, 30), kg: 90),
      (day: DateTime(2025, 12), kg: 88),
      (day: DateTime(2025, 12, 31), kg: 86),
      (day: DateTime(2026, 3, 5), kg: 84),
    ];

    test('weighInsIn keeps both ends', () {
      expect(
        weighInsIn(readings, (
          start: DateTime(2025, 12),
          end: DateTime(2025, 12, 31),
        )),
        readings.sublist(1, 3),
      );
    });

    test('averages by month or year, newest first, empty ones left out', () {
      expect(weightAverages(readings, byYear: false), [
        (start: DateTime(2026, 3), averageKg: 84.0),
        (start: DateTime(2025, 12), averageKg: 87.0),
        (start: DateTime(2025, 11), averageKg: 90.0),
      ]);
      expect(weightAverages(readings, byYear: true), [
        (start: DateTime(2026), averageKg: 84.0),
        (start: DateTime(2025), averageKg: 88.0),
      ]);
    });
  });
}
