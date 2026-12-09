import 'package:flutter_test/flutter_test.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:metrics_presentation/metrics_presentation.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// Tuesday 8 December 2026: "a week ago" is Tuesday 1 December.
final today = DateTime(2026, 12, 8);

DateTime daysAgo(int n) => DateTime(today.year, today.month, today.day - n);

/// Health days keyed by local midnight, as `healthDayTotalsProvider` gives
/// them, with a weight reading on each [readings] day (days ago → kg).
Map<DateTime, HealthDayTotals> weighIns(Map<int, double> readings) => {
  for (final MapEntry(key: ago, value: kg) in readings.entries)
    daysAgo(ago): HealthDayTotals(date: daysAgo(ago), weightKg: kg),
};

void main() {
  group('weeklyWeightChange', () {
    test('no weigh-in on or before a week ago: unavailable', () {
      expect(
        weeklyWeightChange(weighIns({6: 130, 3: 129, 0: 128}), today),
        isA<WeightChangeUnavailable>(),
      );
    });

    test('no weigh-in since a week ago: unavailable', () {
      expect(
        weeklyWeightChange(weighIns({20: 131, 7: 130}), today),
        isA<WeightChangeUnavailable>(),
      );
    });

    test('nothing at all: unavailable', () {
      expect(weeklyWeightChange({}, today), isA<WeightChangeUnavailable>());
    });

    test('the real readings, not the smoothed trend: latest against the one '
        'a week ago', () {
      // 130 kg a week ago, 128.7 kg today: exactly −1.0%. The smoothed trend
      // would have moved only about half of that.
      final change = weeklyWeightChange(
        weighIns({7: 130, 5: 129.6, 2: 129.1, 0: 128.7}),
        today,
      );
      expect(
        change,
        isA<WeightChanged>()
            .having((c) => c.percent, 'percent', -1.0)
            .having((c) => c.label, 'label', '−1.0%'),
      );
    });

    test('compares with the latest reading on or before a week ago, even an '
        'older one', () {
      // Nothing on the day a week ago: the reading 10 days ago counts.
      final change = weeklyWeightChange(
        weighIns({12: 140, 10: 100, 1: 99}),
        today,
      );
      expect(change, isA<WeightChanged>().having((c) => c.percent, 'p', -1.0));
    });

    test('a weigh-in 7 to 10 days old reads "this week"; an older one '
        'names its date', () {
      expect(
        weeklyWeightChange(weighIns({10: 100, 0: 99}), today),
        isA<WeightChanged>().having((c) => c.period, 'period', 'this week'),
      );
      // 8 December − 18 days = 20 November.
      expect(
        weeklyWeightChange(weighIns({18: 100, 0: 97.9}), today),
        isA<WeightChanged>()
            .having((c) => c.period, 'period', 'since Nov 20')
            .having((c) => c.label, 'label', '−2.1%'),
      );
      expect(
        weeklyWeightChange(weighIns({18: 100, 0: 100}), today),
        isA<WeightHoldingSteady>().having(
          (c) => c.period,
          'period',
          'since Nov 20',
        ),
      );
    });

    test('the latest reading is the one compared, not today only', () {
      // The last weigh-in was 2 days ago.
      final change = weeklyWeightChange(weighIns({7: 100, 2: 98}), today);
      expect(change, isA<WeightChanged>().having((c) => c.percent, 'p', -2.0));
    });

    test('the line holds one slot per day, the baseline first, gaps empty', () {
      final change = weeklyWeightChange(
        weighIns({9: 100, 4: 99.5, 0: 99}),
        today,
      ) as WeightChanged;
      expect(change.readingsKg, [100, null, null, 99.5, null, null, null, 99]);
    });

    test('a rise is shown the same way, with a plus sign', () {
      final change = weeklyWeightChange(weighIns({7: 100, 0: 100.4}), today);
      expect(
        change,
        isA<WeightChanged>().having((c) => c.label, 'label', '+0.4%'),
      );
    });

    test('less than 0.2% either way: holding steady', () {
      expect(
        weeklyWeightChange(weighIns({7: 100, 0: 100.1}), today),
        isA<WeightHoldingSteady>(),
      );
      expect(
        weeklyWeightChange(weighIns({7: 100, 0: 99.9}), today),
        isA<WeightHoldingSteady>(),
      );
    });

    test('readings after today are ignored', () {
      final health = weighIns({7: 100, 2: 99})
        ..[DateTime(2026, 12, 9)] = HealthDayTotals(
          date: DateTime(2026, 12, 9),
          weightKg: 150,
        );
      expect(
        weeklyWeightChange(health, today),
        isA<WeightChanged>().having((c) => c.percent, 'p', -1.0),
      );
    });

    test('the label uses a real minus sign and one decimal', () {
      expect(const WeightChanged(percent: -0.8, readingsKg: []).label, '−0.8%');
      expect(const WeightChanged(percent: 1.25, readingsKg: []).label, '+1.3%');
    });
  });

  group('WeeklyWeightCard', () {
    Future<void> pump(WidgetTester tester, WeightChangeKnown change) =>
        tester.pumpWidget(
          ShadcnApp(
            theme: steadyTheme,
            home: Center(
              child: SizedBox(
                width: 328,
                child: WeeklyWeightCard(change: change),
              ),
            ),
          ),
        );

    testWidgets('shows the percentage and "this week", never a weight', (
      tester,
    ) async {
      await pump(
        tester,
        const WeightChanged(percent: -0.8, readingsKg: [100, null, 99.2]),
      );
      expect(find.text('−0.8%'), findsOneWidget);
      expect(find.text('this week'), findsOneWidget);
      expect(find.text('From your weigh-ins'), findsOneWidget);
      expect(find.textContaining('kg'), findsNothing);
      expect(find.textContaining('lb'), findsNothing);
      expect(
        tester.getSemantics(find.byKey(const Key('weeklyWeightCard'))),
        matchesSemantics(label: 'Weight down 0.8 percent this week'),
      );
    });

    testWidgets('an older comparison names its date, never "this week"', (
      tester,
    ) async {
      await pump(
        tester,
        const WeightChanged(
          percent: -2.1,
          readingsKg: [100, 97.9],
          period: 'since Nov 20',
        ),
      );
      expect(find.text('since Nov 20'), findsOneWidget);
      expect(find.text('this week'), findsNothing);
      expect(
        tester.getSemantics(find.byKey(const Key('weeklyWeightCard'))),
        matchesSemantics(label: 'Weight down 2.1 percent since Nov 20'),
      );
    });

    testWidgets('a steady week says so', (tester) async {
      await pump(tester, const WeightHoldingSteady(readingsKg: [100, 100]));
      expect(find.text('Holding steady'), findsOneWidget);
      expect(find.text('this week'), findsNothing);
    });
  });
}
