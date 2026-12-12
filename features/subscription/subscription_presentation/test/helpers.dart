import 'dart:async';

import 'package:failures/failures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:subscription_domain/subscription_domain.dart';
import 'package:subscription_domain/testing/in_memory_subscription_repository.dart';
import 'package:subscription_presentation/subscription_presentation.dart';
import 'package:ui_kit/ui_kit.dart';

/// "Now" in every test here.
final testNow = DateTime(2026, 11, 20, 9);

/// Pumps [child] at iPhone size over [store], with the subscription
/// supported unless [supported] is false, at [textScale] (Dynamic Type).
Future<void> pumpWithStore(
  WidgetTester tester,
  SubscriptionRepository store,
  Widget child, {
  bool supported = true,
  List<Override> overrides = const [],
  double textScale = 1,
  bool settle = true,
}) async {
  tester.view.physicalSize = const Size(390, 844) * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        subscriptionRepositoryProvider.overrideWithValue(store),
        subscriptionSupportAvailableProvider.overrideWithValue(supported),
        ...overrides,
      ],
      child: ShadcnApp(
        theme: steadyTheme,
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: child,
          ),
        ),
      ),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
}

/// [store], with its answers held while a gate is set: [holdStatus],
/// [holdOffer] or [holdRestore] each wait for their completer before
/// answering, so a test can see the screen while the store is busy.
class GatedSubscriptionRepository implements SubscriptionRepository {
  /// Gates [store].
  GatedSubscriptionRepository(this.store);

  /// The store behind the gates.
  final InMemorySubscriptionRepository store;

  /// When set, [status] waits for it.
  Completer<void>? holdStatus;

  /// When set, [offer] waits for it.
  Completer<void>? holdOffer;

  /// When set, [restore] waits for it.
  Completer<void>? holdRestore;

  @override
  ResultFuture<SubscriptionStatus> status() async {
    if (holdStatus case final hold?) await hold.future;
    return await store.status();
  }

  @override
  ResultFuture<SubscriptionOffer> offer() async {
    if (holdOffer case final hold?) await hold.future;
    return await store.offer();
  }

  @override
  ResultFuture<SubscriptionStatus> purchase(SubscriptionPlan plan) =>
      store.purchase(plan);

  @override
  ResultFuture<SubscriptionStatus> restore() async {
    if (holdRestore case final hold?) await hold.future;
    return await store.restore();
  }

  @override
  ResultFuture<Unit> presentOfferCodeRedemption() =>
      store.presentOfferCodeRedemption();
}

/// Scrolls to and taps [key], then settles.
Future<void> tapKey(WidgetTester tester, String key) async {
  await tester.ensureVisible(find.byKey(Key(key)));
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}

/// Every Text on screen, joined.
String allText(WidgetTester tester) => tester
    .widgetList<Text>(find.byType(Text))
    .map((t) => t.data ?? t.textSpan?.toPlainText() ?? '')
    .join('\n');

/// Registers shadcn_flutter's Geist under the app's system font names
/// (SF Pro doesn't resolve under flutter_test), so text measures as it
/// does on a phone rather than at flutter_test's placeholder sizes.
Future<void> loadRealFonts() async {
  const fonts = 'packages/shadcn_flutter/lib/fonts';
  FontLoader geistAs(String family) {
    final loader = FontLoader(family);
    for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      loader.addFont(rootBundle.load('$fonts/Geist-$weight.otf'));
    }
    return loader;
  }

  await Future.wait([
    geistAs(SteadyType.fontFamily).load(),
    geistAs(SteadyType.displayFontFamily).load(),
  ]);
}
