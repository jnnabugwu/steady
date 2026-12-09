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
  late int given;
  late int notNow;
  late int policy;

  setUp(() {
    consent = InMemoryFoodEstimateConsentRepository();
    given = 0;
    notNow = 0;
    policy = 0;
  });

  Future<void> pump(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          foodEstimateConsentRepositoryProvider.overrideWithValue(consent),
        ],
        child: ShadcnApp(
          theme: steadyTheme,
          home: FoodEstimateConsentModule(
            onConsentGiven: () => given++,
            onNotNow: () => notNow++,
            onPrivacyPolicyRequested: () => policy++,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String key) async {
    await tester.ensureVisible(find.byKey(Key(key)));
    await tester.tap(find.byKey(Key(key)));
    await tester.pump();
  }

  bool enabled(WidgetTester tester, String key) {
    final button = tester.widget(find.byKey(Key(key)));
    return switch (button) {
      PrimaryButton(:final onPressed) => onPressed != null,
      OutlineButton(:final onPressed) => onPressed != null,
      IconButton(:final onPressed) => onPressed != null,
      _ => fail('not a button: $button'),
    };
  }

  testWidgets("shows the whole consent text: what's sent, to whom, what "
      'stays on the iPhone, and how long Anthropic keeps it', (tester) async {
    await pump(tester);
    for (final line in [
      FoodEstimateConsent.title,
      FoodEstimateConsent.intro,
      ...FoodEstimateConsent.staysOnPhone,
      FoodEstimateConsent.retention,
      FoodEstimateConsent.privacyPolicy,
      FoodEstimateConsent.closing,
      FoodEstimateConsent.byHand,
      FoodEstimateConsent.allow,
      FoodEstimateConsent.notNow,
    ]) {
      expect(find.text(line), findsOneWidget, reason: line);
    }
    for (final key in [
      'foodConsentAllow',
      'foodConsentNotNow',
      'foodConsentPrivacy',
    ]) {
      expect(
        tester.getSize(find.byKey(Key(key))).height,
        greaterThanOrEqualTo(44),
        reason: key,
      );
    }
    // Nothing is read or written by showing it, beyond the one read.
    expect(consent.calls, ['read']);
  });

  testWidgets('the privacy policy link opens the policy and changes nothing', (
    tester,
  ) async {
    await pump(tester);
    await tap(tester, 'foodConsentPrivacy');
    expect(policy, 1);
    expect(given, 0);
    expect(notNow, 0);
    expect(consent.agreed, isNull);
  });

  testWidgets('"Allow and continue" saves the current version, then calls '
      'back', (tester) async {
    await pump(tester);
    await tap(tester, 'foodConsentAllow');
    await tester.pumpAndSettle();
    expect(consent.agreed, FoodEstimateConsent.currentVersion);
    expect(given, 1);
    expect(notNow, 0);
  });

  testWidgets('"Not now" and Close change nothing', (tester) async {
    await pump(tester);
    await tap(tester, 'foodConsentNotNow');
    await tap(tester, 'foodConsentClose');
    expect(notNow, 2);
    expect(given, 0);
    expect(consent.calls, ['read']);
  });

  testWidgets('while the answer is saved, every button waits, Close '
      'included', (tester) async {
    await pump(tester);
    consent.holdWrites = Completer<void>();
    await tap(tester, 'foodConsentAllow');
    for (final key in [
      'foodConsentAllow',
      'foodConsentNotNow',
      'foodConsentClose',
    ]) {
      expect(enabled(tester, key), isFalse, reason: key);
    }
    consent.holdWrites!.complete();
    await tester.pumpAndSettle();
    expect(given, 1);
    expect(notNow, 0);
  });

  testWidgets("a save that doesn't work says so, and doesn't call back", (
    tester,
  ) async {
    await pump(tester);
    consent.failNext = const FoodEstimateConsentStorageFailure('disk');
    await tap(tester, 'foodConsentAllow');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('foodConsentError')), findsOneWidget);
    expect(given, 0);
    expect(enabled(tester, 'foodConsentAllow'), isTrue);

    await tap(tester, 'foodConsentAllow');
    await tester.pumpAndSettle();
    expect(given, 1);
    expect(consent.agreed, FoodEstimateConsent.currentVersion);
  });
}
