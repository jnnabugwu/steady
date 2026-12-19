import 'package:flutter_test/flutter_test.dart';
import 'package:metrics_presentation/metrics_presentation.dart';
import 'package:metrics_presentation/src/metric_detail_module.dart'
    show longDay, periodLabel;

void main() {
  // A Monday.
  final monday = DateTime(2026, 12, 14);

  group('metricPeriod', () {
    test('a week is the Friday to Thursday week holding today', () {
      final week = metricPeriod(MetricRange.week, monday);
      expect(week.start, DateTime(2026, 12, 11));
      expect(week.end, DateTime(2026, 12, 17));
      expect(week.days, hasLength(7));
      expect(week.days.first.weekday, DateTime.friday);
      expect(week.days.last.weekday, DateTime.thursday);
    });

    test('a Friday starts its own week, a Thursday ends one', () {
      expect(
        metricPeriod(MetricRange.week, DateTime(2026, 12, 11)).start,
        DateTime(2026, 12, 11),
      );
      expect(
        metricPeriod(MetricRange.week, DateTime(2026, 12, 17)).start,
        DateTime(2026, 12, 11),
      );
    });

    test('paging back a week moves seven days', () {
      final week = metricPeriod(MetricRange.week, monday, back: 1);
      expect(week.start, DateTime(2026, 12, 4));
      expect(week.end, DateTime(2026, 12, 10));
    });

    test('a month is the 30 days ending today, and pages by 30', () {
      final month = metricPeriod(MetricRange.month, monday);
      expect(month.start, DateTime(2026, 11, 15));
      expect(month.end, monday);
      expect(month.days, hasLength(30));
      final earlier = metricPeriod(MetricRange.month, monday, back: 1);
      expect(earlier.end, DateTime(2026, 11, 14));
      expect(earlier.start, DateTime(2026, 10, 16));
    });

    test('every day is local midnight across a DST change', () {
      // US clocks fall back on Sunday, Nov 1 2026.
      final week = metricPeriod(MetricRange.week, DateTime(2026, 11, 2));
      final month = metricPeriod(MetricRange.month, DateTime(2026, 11, 20));
      for (final d in [...week.days, ...month.days]) {
        expect(d, DateTime(d.year, d.month, d.day));
      }
      expect(week.days.toSet(), hasLength(7));
      expect(month.days.toSet(), hasLength(30));
    });
  });

  group('metricReadWindow', () {
    test('a week reads the week before it too', () {
      final week = metricPeriod(MetricRange.week, monday);
      final window = metricReadWindow(MetricRange.week, week);
      expect(window.start, DateTime(2026, 12, 4));
      expect(window.end, DateTime(2026, 12, 17));
      expect(window.days, hasLength(14));
      expect(window.days.sublist(7), week.days);
    });

    test('a month reads just itself', () {
      final month = metricPeriod(MetricRange.month, monday);
      expect(metricReadWindow(MetricRange.month, month), month);
    });
  });

  group('summarizeMetric', () {
    test('leaves a day with no value out, never counts it as 0', () {
      final s = summarizeMetric([2000, null, 1000, null]);
      expect(s.average, 1500);
      expect(s.total, 3000);
      expect(s.daysWithValue, 2);
      expect(s.highest, 0);
      expect(s.lowest, 2);
    });

    test('nothing at all has no average, highest or lowest', () {
      final s = summarizeMetric([null, null]);
      expect(s.average, isNull);
      expect(s.highest, isNull);
      expect(s.lowest, isNull);
      expect(s.total, 0);
    });

    test('the first day wins a tie', () {
      final s = summarizeMetric([5, 9, 9, 5]);
      expect(s.highest, 1);
      expect(s.lowest, 0);
    });

    test('a zero is a value', () {
      expect(summarizeMetric([0, null]).daysWithValue, 1);
    });
  });

  test('weekByWeek gives the last four weeks, newest first', () {
    final month = metricPeriod(MetricRange.month, monday);
    // Nov 17–20 (indexes 2–5) have nothing.
    final values = <int?>[
      for (var i = 0; i < 30; i++)
        if (i >= 2 && i <= 5) null else 100 + i,
    ];
    final weeks = weekByWeek(month.days, values);
    expect(weeks, hasLength(4));
    expect(weeks.first.start, DateTime(2026, 12, 8));
    expect(weeks.first.end, monday);
    expect(weeks.first.average, 126);
    expect(weeks.last.start, DateTime(2026, 11, 17));
    expect(weeks.last.end, DateTime(2026, 11, 23));
    // Only Nov 21–23 count: 106, 107, 108.
    expect(weeks.last.average, 107);
  });

  test('MetricKind.byName knows the route segments, and nothing else', () {
    expect(MetricKind.byName('steps'), MetricKind.steps);
    expect(MetricKind.byName('weight'), isNull);
  });

  group('labels', () {
    test('periodLabel', () {
      final today = monday;
      expect(
        periodLabel(metricPeriod(MetricRange.week, today), today),
        'Dec 11 – 17',
      );
      expect(
        periodLabel(metricPeriod(MetricRange.month, today), today),
        'Nov 15 – Dec 14',
      );
      final january = DateTime(2027, 1, 2);
      expect(
        periodLabel(metricPeriod(MetricRange.week, january), january),
        'Jan 1 – 7',
      );
      expect(
        periodLabel(
          metricPeriod(MetricRange.week, january, back: 1),
          january,
        ),
        'Dec 25 2026 – Dec 31 2026',
      );
    });

    test('longDay', () {
      expect(longDay(DateTime(2026, 12, 12)), 'Sat, Dec 12');
    });
  });
}
