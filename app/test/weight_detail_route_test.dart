import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_sync_data/health_sync_data.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:metrics_presentation/metrics_presentation.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:steady/app_router.dart';
import 'package:steady/main.dart';
import 'package:steady/providers.dart';
import 'package:steady/today_screen.dart';
import 'package:ui_kit/ui_kit.dart';

/// Weight's screen (`/metrics/weight`, #351) and the chips in Every day that open
/// a metric's week: the routes, and the Week tab's way in.
void main() {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final tabBar = find.byKey(const Key('appTabBar'));

  /// Pumps the real app. With [health], it's built on the macOS list plus
  /// that Health repository: the iPhone's Health binding without the
  /// platform channel (overrides can't be stacked on the iOS list).
  Future<ProviderContainer> pumpApp(
    WidgetTester tester, {
    InMemoryHealthKitRepository? health,
    String? coldStartLocation,
  }) async {
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    if (coldStartLocation != null) {
      tester.platformDispatcher.defaultRouteNameTestValue = coldStartLocation;
      addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    }
    final container = ProviderContainer(
      overrides: [
        ...appProviderOverridesFor(isIOS: false),
        if (health != null)
          healthKitRepositoryProvider.overrideWithValue(health),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const SteadyApp()),
    );
    await tester.pumpAndSettle();
    return container;
  }

  InMemoryHealthKitRepository health() => InMemoryHealthKitRepository(
    status: HealthAuthorizationStatus.requested,
    days: [HealthDayTotals(date: today, steps: 5000, weightKg: 82.5)],
  );

  test('the route builds /metrics/<metric>, with ?day= for a day', () {
    expect(
      const MetricDetailRoute(metric: 'weight').location,
      '/metrics/weight',
    );
    expect(
      const MetricDetailRoute(metric: 'steps', day: '2026-12-09').location,
      '/metrics/steps?day=2026-12-09',
    );
  });

  group('cold start', () {
    testWidgets('/metrics/weight opens Weight over the shell, and back goes '
        'home', (tester) async {
      final container = await pumpApp(
        tester,
        health: health(),
        coldStartLocation: '/metrics/weight',
      );

      expect(find.byType(WeightDetailModule), findsOneWidget);
      expect(tabBar, findsNothing);

      await tester.tap(find.byKey(const Key('metricDetailBack')));
      await tester.pumpAndSettle();
      expect(find.byType(WeightDetailModule), findsNothing);
      expect(find.byType(TodayScreen), findsOneWidget);
      expect(container.read(routerProvider).state.matchedLocation, '/');
    });

    testWidgets('/metrics/weight goes home where there is no Health (the '
        'Mac)', (tester) async {
      await pumpApp(tester, coldStartLocation: '/metrics/weight');

      expect(find.byType(WeightDetailModule), findsNothing);
      expect(find.byType(TodayScreen), findsOneWidget);
    });

    testWidgets('?day= opens the week holding that day, picked', (
      tester,
    ) async {
      await pumpApp(tester, coldStartLocation: '/metrics/steps?day=2026-12-09');

      final module = tester.widget<MetricDetailModule>(
        find.byType(MetricDetailModule),
      );
      expect(module.initialDay, DateTime(2026, 12, 9));
    });

    for (final bad in ['garbage', '2026-02-30', '']) {
      testWidgets('?day=$bad is ignored: the current week', (tester) async {
        await pumpApp(tester, coldStartLocation: '/metrics/steps?day=$bad');

        final module = tester.widget<MetricDetailModule>(
          find.byType(MetricDetailModule),
        );
        expect(module.initialDay, isNull);
      });
    }
  });

  group('from the Week tab', () {
    Future<void> openWeek(WidgetTester tester) async {
      await tester.tap(
        find.descendant(of: tabBar, matching: find.text('Week')),
      );
      await tester.pumpAndSettle();
    }

    Future<void> openEveryDay(WidgetTester tester) async {
      await tester.ensureVisible(find.byKey(const Key('weekEveryDay')));
      await tester.tap(find.byKey(const Key('weekEveryDay')));
      await tester.pumpAndSettle();
    }

    testWidgets('the weight row opens Weight on the current week', (
      tester,
    ) async {
      await pumpApp(tester, health: health());
      await openWeek(tester);

      await tester.tap(find.byKey(const Key('historyWeightRow')));
      await tester.pumpAndSettle();

      final module = tester.widget<WeightDetailModule>(
        find.byType(WeightDetailModule),
      );
      expect(module.initialDay, isNull);
    });

    testWidgets("a day's weight chip opens Weight on that day, and Log "
        'weight opens the Log weight screen', (tester) async {
      await pumpApp(tester, health: health());
      await openWeek(tester);

      await openEveryDay(tester);
      await tester.tap(find.widgetWithText(MetricAccentChip, '82.5 kg'));
      await tester.pumpAndSettle();

      final module = tester.widget<WeightDetailModule>(
        find.byType(WeightDetailModule),
      );
      expect(module.initialDay, today);

      await tester.ensureVisible(
        find.byKey(const Key('weightDetailLogWeight')),
      );
      await tester.tap(find.byKey(const Key('weightDetailLogWeight')));
      await tester.pumpAndSettle();
      expect(find.byType(LogWeightModule), findsOneWidget);
    });

    testWidgets("a day's steps chip opens Steps on that day", (tester) async {
      await pumpApp(tester, health: health());
      await openWeek(tester);

      await openEveryDay(tester);
      await tester.tap(find.text('5,000 steps'));
      await tester.pumpAndSettle();

      final module = tester.widget<MetricDetailModule>(
        find.byType(MetricDetailModule),
      );
      expect(module.metric, MetricKind.steps);
      expect(module.initialDay, today);
    });

    testWidgets('on the Mac the Week tab has no weight row or chip', (
      tester,
    ) async {
      await pumpApp(tester);
      await openWeek(tester);

      expect(find.byKey(const Key('historyWeightRow')), findsNothing);
    });
  });
}
