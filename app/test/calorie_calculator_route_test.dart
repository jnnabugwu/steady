import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_sync_data/health_sync_data.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:metrics_presentation/metrics_presentation.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:steady/app_router.dart';
import 'package:steady/main.dart';
import 'package:steady/providers.dart';
import 'package:steady/usage_sharing.dart';

import 'helpers/fake_post_hog.dart';

/// The calorie calculator (`/week/calculator`, #532) in the real app: the one
/// way in, and that nothing entered leaves the screen.
void main() {
  testWidgets('opens from the Week tab, and what is entered goes nowhere', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final now = DateTime.now();
    // PostHog's client, so this sees what would really be sent.
    final client = FakePostHogClient();
    final postHog = sharingPostHog(client);
    final opened = <Uri>[];
    final container = ProviderContainer(
      overrides: [
        ...appProviderOverridesFor(isIOS: false),
        postHogAnalyticsProvider.overrideWithValue(postHog),
        appLinkOpenerProvider.overrideWithValue((uri) async {
          opened.add(uri);
          return true;
        }),
        healthKitRepositoryProvider.overrideWithValue(
          InMemoryHealthKitRepository(
            status: HealthAuthorizationStatus.requested,
            days: [
              HealthDayTotals(
                date: DateTime(now.year, now.month, now.day),
                weightKg: 82.5,
              ),
            ],
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const SteadyApp()),
    );
    await tester.runAsync(() => postHog.status);
    await tester.pumpAndSettle();
    expect(find.textContaining('alculator'), findsNothing);

    Future<void> tap(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    Finder key(String key) => find.byKey(Key(key));

    await tap(
      find.descendant(of: key('appTabBar'), matching: find.text('Week')),
    );
    await tap(key('weekCalculator'));
    expect(find.byType(CalorieCalculatorModule), findsOneWidget);
    expect(find.text('From Apple Health, today'), findsOneWidget);
    final location = container.read(routerProvider).state.uri.toString();
    expect(location, '/week/calculator');
    expect(client.screens.last, 'calorieCalculator');
    final before = client.captured.length;

    await tester.enterText(key('calculator_Height'), '178');
    await tester.enterText(key('calculator_Age'), '35');
    await tap(key('calculator_male'));
    await tap(key('calculator_someWalking'));
    await tap(key('calculatorShow'));
    expect(key('calculatorRange'), findsOneWidget);
    await tap(key('calculatorSource'));
    await tap(key('calculatorFormulaStudy'));

    expect(opened, [CalorieCalculatorModule.formulaStudy]);
    expect(client.captured, hasLength(before));
    expect(client.screens.last, 'calorieCalculator');
    expect(container.read(routerProvider).state.uri.toString(), location);

    await tap(key('calculatorBack'));
    expect(find.byType(MetricsHistoryModule), findsOneWidget);
  });
}
