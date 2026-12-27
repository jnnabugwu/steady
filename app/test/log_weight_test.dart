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

/// Log weight (`/weight`): Today's weight card opens it on the iPhone, a
/// save goes to Apple Health and Today shows it; the Mac has no way in.
void main() {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final logWeight = find.byKey(const Key('todayLogWeight'));

  /// Pumps the real app. With [health], it's built on the macOS list plus
  /// that Health repository, the iPhone's Health binding without the
  /// platform channel (overrides can't be stacked on the iOS list).
  Future<ProviderContainer> pumpApp(
    WidgetTester tester, {
    InMemoryHealthKitRepository? health,
    String? coldStartLocation,
  }) async {
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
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

  test('LogWeightRoute.location is /weight', () {
    expect(const LogWeightRoute().location, '/weight');
  });

  testWidgets('iPhone: "Log weight" on the weight card saves to Health and '
      'Today shows the new reading', (tester) async {
    final health = InMemoryHealthKitRepository(
      status: HealthAuthorizationStatus.requested,
      days: [
        HealthDayTotals(
          date: today.subtract(const Duration(days: 1)),
          weightKg: 80,
        ),
      ],
    );
    await pumpApp(tester, health: health);
    expect(find.textContaining('No reading today'), findsOneWidget);

    await tester.ensureVisible(logWeight);
    await tester.pumpAndSettle();
    await tester.tap(logWeight);
    await tester.pumpAndSettle();
    expect(find.byType(LogWeightModule), findsOneWidget);

    await tester.tap(find.byKey(const Key('logWeightSave')));
    await tester.pumpAndSettle();

    // Asked to write the first time, then saved to Health only.
    expect(health.requestWeightWriteAccessCalls, 1);
    expect(health.savedWeights.single.kilograms, 80);
    expect(find.byType(LogWeightModule), findsNothing);
    expect(find.byType(TodayScreen), findsOneWidget);
    expect(find.textContaining("Today's reading: 80.0 kg"), findsOneWidget);
  });

  testWidgets('iPhone: with no weight in Health, Log weight is still on '
      'Today, and saving shows the weight card', (tester) async {
    final health = InMemoryHealthKitRepository(
      status: HealthAuthorizationStatus.requested,
    );
    await pumpApp(tester, health: health);
    expect(find.byKey(const Key('todayWeightCard')), findsNothing);

    await tester.ensureVisible(logWeight);
    await tester.pumpAndSettle();
    await tester.tap(logWeight);
    await tester.pumpAndSettle();
    // No reading to start from: Save waits for the ruler to move.
    final save = find.byKey(const Key('logWeightSave'));
    expect(tester.widget<PrimaryButton>(save).onPressed, isNull);
    final ruler = find.byKey(const Key('rulerPickerScroll'));
    final gesture = await tester.startGesture(tester.getCenter(ruler));
    await gesture.moveBy(const Offset(-kDragSlopDefault - 1, 0));
    await gesture.moveBy(const Offset(1, 0));
    await tester.pump(const Duration(milliseconds: 50));
    await gesture.moveBy(const Offset(-SteadyRulerPicker.tickSpacing * 12, 0));
    await tester.pump(const Duration(milliseconds: 300));
    await gesture.up();
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();

    expect(health.savedWeights.single.kilograms, closeTo(62.4, 1e-9));
    expect(find.byKey(const Key('todayLogWeightCard')), findsNothing);
    expect(find.byKey(const Key('todayWeightCard')), findsOneWidget);
    expect(find.textContaining("Today's reading: 62.4 kg"), findsOneWidget);
  });

  testWidgets('iPhone: a cold start at /weight opens it, with Today beneath', (
    tester,
  ) async {
    await pumpApp(
      tester,
      health: InMemoryHealthKitRepository(
        status: HealthAuthorizationStatus.requested,
      ),
      coldStartLocation: '/weight',
    );
    expect(find.byType(LogWeightModule), findsOneWidget);
    await tester.tap(find.byKey(const Key('logWeightClose')));
    await tester.pumpAndSettle();
    expect(find.byType(TodayScreen), findsOneWidget);
  });

  testWidgets('macOS: no Log weight, and /weight redirects home', (
    tester,
  ) async {
    final container = await pumpApp(tester, coldStartLocation: '/weight');
    expect(tester.takeException(), isNull);
    expect(find.byType(LogWeightModule), findsNothing);
    expect(find.byType(TodayScreen), findsOneWidget);
    expect(logWeight, findsNothing);
    expect(container.read(routerProvider).state.matchedLocation, '/');
  });
}
