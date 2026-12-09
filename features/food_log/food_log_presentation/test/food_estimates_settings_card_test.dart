import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_domain/testing.dart';
import 'package:food_log_presentation/food_log_presentation.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

void main() {
  late InMemoryFoodEstimateConsentRepository consent;
  late int asks;
  // What the app's consent screen does when the switch asks: by default
  // nothing (the person tapped "Not now").
  late Future<void> Function(WidgetRef ref) onAsk;

  setUp(() {
    consent = InMemoryFoodEstimateConsentRepository();
    asks = 0;
    onAsk = (_) async {};
  });

  Future<void> pump(WidgetTester tester, {bool available = true}) async {
    tester.view.physicalSize = const Size(390, 1200) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          foodLogSupportAvailableProvider.overrideWithValue(available),
          foodEstimateConsentRepositoryProvider.overrideWithValue(consent),
        ],
        child: ShadcnApp(
          theme: steadyTheme,
          home: Scaffold(
            child: SingleChildScrollView(
              child: Consumer(
                builder: (context, ref, _) => FoodEstimatesSettingsCard(
                  onConsentRequested: () {
                    asks++;
                    unawaited(onAsk(ref));
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  final switchFinder = find.byKey(const Key('foodEstimatesSwitch'));
  bool on(WidgetTester tester) => tester.widget<Switch>(switchFinder).value;

  Future<void> toggle(WidgetTester tester) async {
    await tester.tap(switchFinder);
    await tester.pumpAndSettle();
  }

  testWidgets('renders nothing where food logging is not bound (the Mac)', (
    tester,
  ) async {
    await pump(tester, available: false);
    expect(find.byKey(const Key('foodEstimatesSettingsCard')), findsNothing);
    expect(find.text('Food estimates'), findsNothing);
    expect(consent.calls, isEmpty);
  });

  testWidgets('says what it sends, and that adding by hand works either way', (
    tester,
  ) async {
    await pump(tester);
    expect(find.text('Food estimates'), findsOneWidget);
    expect(find.text(FoodEstimateConsent.settingsLine), findsOneWidget);
    expect(tester.getSize(switchFinder).height, greaterThanOrEqualTo(44));
  });

  testWidgets('off, turning it on asks through the consent screen and '
      'changes nothing by itself', (tester) async {
    await pump(tester);
    expect(on(tester), isFalse);
    await toggle(tester);
    expect(asks, 1);
    expect(on(tester), isFalse);
    expect(consent.calls, ['read']);
  });

  testWidgets('the switch follows the answer given on the consent screen', (
    tester,
  ) async {
    onAsk = (ref) => ref
        .read(foodEstimateConsentGivenProvider.notifier)
        .giveFoodEstimateConsent();
    await pump(tester);
    await toggle(tester);
    expect(on(tester), isTrue);
    expect(consent.agreed, FoodEstimateConsent.currentVersion);
  });

  testWidgets('on, turning it off withdraws at once, with no screen', (
    tester,
  ) async {
    consent.agreed = FoodEstimateConsent.currentVersion;
    await pump(tester);
    expect(on(tester), isTrue);
    await toggle(tester);
    expect(asks, 0);
    expect(on(tester), isFalse);
    expect(consent.agreed, isNull);
  });

  testWidgets('an earlier version reads as off', (tester) async {
    consent.agreed = FoodEstimateConsent.currentVersion - 1;
    await pump(tester);
    expect(on(tester), isFalse);
  });

  testWidgets("a withdrawal that doesn't save says so, and Save again "
      'retries', (tester) async {
    consent
      ..agreed = FoodEstimateConsent.currentVersion
      ..failNext = const FoodEstimateConsentStorageFailure('disk');
    await pump(tester);
    await toggle(tester);
    expect(on(tester), isFalse);
    expect(find.byKey(const Key('foodEstimatesError')), findsOneWidget);
    expect(consent.agreed, FoodEstimateConsent.currentVersion);

    await tester.tap(find.byKey(const Key('foodEstimatesRetry')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('foodEstimatesError')), findsNothing);
    expect(consent.agreed, isNull);
    expect(on(tester), isFalse);
  });
}
