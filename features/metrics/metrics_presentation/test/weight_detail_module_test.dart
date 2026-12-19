import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:metrics_presentation/metrics_presentation.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

import 'helpers/fake_health_kit_repository.dart';

void main() {
  // A Monday: the week is Fri Dec 11 to Thu Dec 17.
  final today = DateTime(2026, 12, 14);
  late int closed;
  late int logged;

  HealthDayTotals weigh(int day, double kg) =>
      HealthDayTotals(date: DateTime(2026, 12, day), weightKg: kg);

  FakeHealthKitRepository health({
    WeightUnit unit = WeightUnit.kilograms,
    List<HealthDayTotals>? days,
  }) => FakeHealthKitRepository(
    weightUnit: unit,
    days:
        days ??
        [
          HealthDayTotals(date: DateTime(2026, 12, 4), weightKg: 84),
          weigh(9, 83),
          weigh(11, 82.6),
          weigh(12, 82.8),
          weigh(14, 82.5),
        ],
  );

  setUp(() {
    closed = 0;
    logged = 0;
  });

  Future<void> pump(
    WidgetTester tester,
    FakeHealthKitRepository fake, {
    DateTime? initialDay,
    bool withLog = true,
  }) async {
    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [metricsHealthKitRepositoryProvider.overrideWithValue(fake)],
        child: ShadcnApp(
          theme: steadyTheme,
          home: WeightDetailModule(
            today: today,
            onClosed: () => closed++,
            onLogWeight: withLog ? () => logged++ : null,
            initialDay: initialDay,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  String text(WidgetTester tester, String key) =>
      tester.widget<Text>(find.byKey(Key(key))).data!;

  testWidgets('the week shows the latest weigh-in and its change since '
      'before the period', (tester) async {
    await pump(tester, health());

    expect(text(tester, 'metricPeriodLabel'), 'Dec 11 – 17');
    expect(text(tester, 'metricReadoutLabel'), 'Latest · Mon, Dec 14');
    expect(text(tester, 'metricReadoutValue'), '82.5');
    expect(text(tester, 'metricReadoutSub'), '−0.5 kg since Wed, Dec 9');
    // Highest Sat, lowest Mon, three of four days so far.
    expect(find.text('82.8'), findsOneWidget);
    expect(find.text('Highest'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('of 4 days'), findsOneWidget);
    // The week before, Dec 4 – 10: 84 and 83.
    expect(text(tester, 'weightWeekBefore'), '83.5 kg average');
  });

  testWidgets('reads 30 days before the period, for its change', (
    tester,
  ) async {
    final fake = health();
    await pump(tester, fake);

    expect(fake.dailyTotalsCalls.last, (
      DateTime(2026, 11, 11),
      DateTime(2026, 12, 17),
    ));
  });

  testWidgets('days to come are empty slots with no point', (tester) async {
    await pump(tester, health());

    for (final i in [4, 5, 6]) {
      expect(find.byKey(Key('weightSlot_$i')), findsOneWidget);
      expect(find.byKey(Key('weightPoint_$i')), findsNothing);
    }
    // Only weigh-ins have a point: Fri, Sat and Mon.
    expect(find.byKey(const Key('weightPoint_0')), findsOneWidget);
    expect(find.byKey(const Key('weightPoint_1')), findsOneWidget);
    expect(find.byKey(const Key('weightPoint_2')), findsNothing);
    expect(find.byKey(const Key('weightPoint_3')), findsOneWidget);
  });

  testWidgets('tapping a point shows that day; tapping it again, the '
      'latest', (tester) async {
    await pump(tester, health());

    await tester.tap(find.byKey(const Key('weightPoint_1')));
    await tester.pump();
    expect(text(tester, 'metricReadoutLabel'), 'Sat, Dec 12');
    expect(text(tester, 'metricReadoutValue'), '82.8');

    await tester.tap(find.byKey(const Key('weightPoint_1')));
    await tester.pump();
    expect(text(tester, 'metricReadoutLabel'), 'Latest · Mon, Dec 14');
  });

  testWidgets('Month shows the 30 days, week by week', (tester) async {
    await pump(tester, health());

    await tester.tap(find.byKey(const Key('metricRange_month')));
    await tester.pumpAndSettle();

    expect(text(tester, 'metricPeriodLabel'), 'Nov 15 – Dec 14');
    expect(find.text('WEEK BY WEEK · AVERAGE'), findsOneWidget);
    expect(find.byKey(const Key('weightWeekBefore')), findsNothing);
    // Dec 8 – 14 holds 82.6, 82.8 and 82.5, and Dec 9's 83.
    expect(find.text('82.7 kg · 4 weigh-ins'), findsOneWidget);
    expect(find.text('No weigh-ins'), findsWidgets);
  });

  testWidgets('paging back keeps its change to the weigh-in before it', (
    tester,
  ) async {
    await pump(tester, health());

    await tester.tap(find.byKey(const Key('metricEarlier')));
    await tester.pumpAndSettle();

    expect(text(tester, 'metricPeriodLabel'), 'Dec 4 – 10');
    expect(text(tester, 'metricReadoutLabel'), 'Latest · Wed, Dec 9');
    expect(text(tester, 'metricReadoutValue'), '83.0');
    // Dec 4's 84 is in the period, so there's nothing before it to compare.
    expect(text(tester, 'metricReadoutSub'), 'Tap a day to see it');
  });

  testWidgets('opens on the week holding a day, with its point picked', (
    tester,
  ) async {
    await pump(tester, health(), initialDay: DateTime(2026, 12, 9));

    expect(text(tester, 'metricPeriodLabel'), 'Dec 4 – 10');
    expect(text(tester, 'metricReadoutLabel'), 'Wed, Dec 9');
    expect(text(tester, 'metricReadoutValue'), '83.0');
  });

  testWidgets('a day after today is ignored', (tester) async {
    await pump(tester, health(), initialDay: DateTime(2026, 12, 16));

    expect(text(tester, 'metricPeriodLabel'), 'Dec 11 – 17');
    expect(text(tester, 'metricReadoutLabel'), 'Latest · Mon, Dec 14');
  });

  testWidgets('shows pounds in the unit Health uses', (tester) async {
    await pump(tester, health(unit: WeightUnit.pounds));

    expect(text(tester, 'metricReadoutValue'), '181.9');
    expect(find.text('lb'), findsOneWidget);
    expect(text(tester, 'metricReadoutSub'), '−1.1 lb since Wed, Dec 9');
  });

  testWidgets('a period with no weigh-in says so, with no figures', (
    tester,
  ) async {
    await pump(tester, health(days: const []));

    expect(text(tester, 'metricReadoutValue'), '—');
    expect(text(tester, 'metricReadoutSub'), 'No weigh-ins in these days yet');
    expect(find.text('Highest'), findsNothing);
    expect(find.byKey(const Key('weightWeekBefore')), findsOneWidget);
  });

  testWidgets('a failed read shows the Failure, and Retry reads again', (
    tester,
  ) async {
    final fake = health()..failure = const UnknownFailure('Health is off');
    await pump(tester, fake);

    expect(find.textContaining('Health is off'), findsOneWidget);
    final calls = fake.dailyTotalsCalls.length;
    await tester.tap(find.byKey(const Key('metricDetailRetry')));
    await tester.pumpAndSettle();
    expect(fake.dailyTotalsCalls.length, calls + 1);
  });

  testWidgets('Log weight and Back call back; no callback, no button', (
    tester,
  ) async {
    await pump(tester, health());

    await tester.ensureVisible(find.byKey(const Key('weightDetailLogWeight')));
    await tester.tap(find.byKey(const Key('weightDetailLogWeight')));
    expect(logged, 1);
    await tester.tap(find.byKey(const Key('metricDetailBack')));
    expect(closed, 1);

    await pump(tester, health(), withLog: false);
    expect(find.byKey(const Key('weightDetailLogWeight')), findsNothing);
  });
}
