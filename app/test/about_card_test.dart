import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_log_domain/testing.dart';
import 'package:food_log_presentation/food_log_presentation.dart';
import 'package:steady/about_card.dart';
import 'package:steady/main.dart';
import 'package:steady/providers.dart';

/// Settings → About: Open Food Facts' credit (#238; its data is under the
/// ODbL), where barcodes are looked up (food logging, the iPhone).
void main() {
  final card = find.byKey(const Key('aboutCard'));
  final button = find.byKey(const Key('openFoodFactsButton'));

  Future<List<Uri>> pumpSettings(
    WidgetTester tester, {
    required bool foodLogging,
  }) async {
    final opened = <Uri>[];
    tester.platformDispatcher.defaultRouteNameTestValue = '/settings';
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    final container = ProviderContainer(
      overrides: [
        ...appProviderOverrides,
        if (foodLogging) ...[
          foodLogSupportAvailableProvider.overrideWithValue(true),
          foodEstimateConsentRepositoryProvider.overrideWithValue(
            InMemoryFoodEstimateConsentRepository(),
          ),
          pendingEstimateRepositoryProvider.overrideWithValue(
            InMemoryPendingEstimateRepository(),
          ),
          savedFoodRepositoryProvider.overrideWithValue(
            InMemorySavedFoodRepository(),
          ),
          mealRepositoryProvider.overrideWithValue(InMemoryMealRepository()),
        ],
        appLinkOpenerProvider.overrideWithValue((uri) async {
          opened.add(uri);
          return true;
        }),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const SteadyApp()),
    );
    await tester.pumpAndSettle();
    return opened;
  }

  testWidgets('credits Open Food Facts contributors, with a link', (
    tester,
  ) async {
    final opened = await pumpSettings(tester, foodLogging: true);
    await tester.scrollUntilVisible(button, 200);
    expect(card, findsOneWidget);
    expect(
      find.textContaining('© Open Food Facts contributors'),
      findsOneWidget,
    );
    expect(find.textContaining('Open Database License'), findsOneWidget);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(opened, [openFoodFactsUrl]);
  });

  testWidgets('not shown where food logging isn’t (the Mac)', (tester) async {
    await pumpSettings(tester, foodLogging: false);
    // The card would sit right under Privacy: bring that into view first.
    await tester.scrollUntilVisible(
      find.byKey(const Key('privacyPolicyButton')),
      200,
    );
    await tester.drag(
      find.byKey(const Key('privacyCard')),
      const Offset(0, -300),
    );
    await tester.pumpAndSettle();
    expect(card, findsNothing);
  });
}
