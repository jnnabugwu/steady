import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_presentation/food_log_presentation.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

import 'helpers.dart';
import 'helpers/goldens.dart';

/// Goldens for the macros (#232): the review screen with each item's grams
/// and the meal's chips, and Today's food card with the day's macros under
/// its title. macOS only (`helpers/goldens.dart`).
void main() {
  late FoodFakes fakes;

  setUp(() {
    fakes = FoodFakes()..log.access = FoodWriteAccess.allowed;
  });

  /// Pumps [child] at iPhone size, 1x, with the golden fonts.
  Future<void> pumpGolden(WidgetTester tester, Widget child) async {
    await loadGoldenFonts();
    tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: fakes.overrides,
        child: ShadcnApp(theme: steadyTheme, home: child),
      ),
    );
    await tester.pumpAndSettle();
  }

  testGolden(
    'the review screen with macros',
    'goldens/food_log_review_macros.png',
    (tester) async {
      fakes.estimator.fallback = const Ok(
        FoodEstimate(
          items: [
            EstimatedItem(
              name: 'Cilantro-lime rice',
              amount: '¾ cup',
              kcal: 160,
              proteinGrams: 3,
              carbsGrams: 35,
              fatGrams: 1,
              confidence: EstimateConfidence.high,
            ),
            EstimatedItem(
              name: 'Grilled chicken',
              amount: '4 oz',
              kcal: 190,
              proteinGrams: 35,
              carbsGrams: 0,
              fatGrams: 5,
              confidence: EstimateConfidence.medium,
            ),
            EstimatedItem(
              name: 'Guacamole',
              amount: '2 tbsp',
              kcal: 70,
              proteinGrams: 1,
              carbsGrams: 4,
              fatGrams: 6,
              confidence: EstimateConfidence.low,
            ),
          ],
        ),
      );
      // Its estimate came back in the background (#231): opened at its
      // review.
      final estimate = (fakes.estimator.fallback as Ok<FoodEstimate>).value;
      late String mealId;
      await tester.runAsync(() async {
        final meal = await fakes.pending.start(
          kind: FoodEstimateKind.described,
          locale: 'en-US',
          text: 'Chicken burrito bowl',
        );
        mealId = (meal as Ok<PendingEstimate>).value.id;
        await fakes.pending.markReady(mealId, estimate);
      });
      await pumpGolden(
        tester,
        FoodLogModule(
          start: FoodLogStart.review,
          mealId: mealId,
          onUnlockRequested: () async => true,
          onEstimateStarted: (_) {},
          onHealthWriteRequested: () async => const Ok(FoodWriteAccess.allowed),
          onOpenSettings: () {},
          onSaved: () {},
          onClosed: () {},
        ),
      );
      expect(find.byKey(const Key('foodLogMacroTotals')), findsOneWidget);
      await expectLater(
        find.byType(FoodLogModule),
        matchesGoldenFile('goldens/food_log_review_macros.png'),
      );
    },
  );

  testGolden(
    "Today's food card with the day's macros",
    'goldens/food_today_card_macros.png',
    (tester) async {
      await fakes.log.saveMeal(const [
        FoodItemDraft(
          name: 'Greek yogurt, berries, granola',
          kcal: 310,
          proteinGrams: 18,
          carbsGrams: 42,
          fatGrams: 8,
          estimated: true,
        ),
      ], eatenAt: DateTime(2026, 12, 9, 8, 12));
      await fakes.log.saveMeal(const [
        FoodItemDraft(name: 'Protein bar', kcal: 200),
      ], eatenAt: DateTime(2026, 12, 9, 10, 5));
      await pumpGolden(
        tester,
        Scaffold(
          key: const Key('foodTodayGolden'),
          // Scrolls like Today, so the card takes its own height.
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(18),
            child: FoodTodayCard(
              day: testNow,
              onEntrySelected: (_) {},
              onReviewRequested: (_) {},
              onAddByHandRequested: (_) {},
              macrosEaten: (protein: 38, carbs: 64, fat: 15.5),
            ),
          ),
        ),
      );
      await expectLater(
        // The screen around it, so the glass shows over Today's background.
        find.byKey(const Key('foodTodayGolden')),
        matchesGoldenFile('goldens/food_today_card_macros.png'),
      );
    },
  );
}
