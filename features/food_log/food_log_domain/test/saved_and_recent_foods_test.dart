import 'package:failures/failures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_domain/testing.dart';

void main() {
  FoodEntry entry(
    String id,
    DateTime at, {
    String? name,
    String? amount,
    int kcal = 100,
    double? protein,
  }) => FoodEntry(
    entryId: id,
    mealId: 'meal-$id',
    kcal: kcal,
    loggedAt: at,
    name: name,
    amount: amount,
    proteinGrams: protein,
  );

  group('recentFoodsOf (the recents merge)', () {
    test(
      'merges by name and amount, newest first, with the latest numbers',
      () {
        final recent = recentFoodsOf([
          entry(
            'a',
            DateTime(2026, 12, 1, 8),
            name: 'Oatmeal',
            amount: '1 cup',
            kcal: 150,
          ),
          entry(
            'b',
            DateTime(2026, 12, 3, 8),
            name: ' oatmeal ',
            amount: '1  CUP',
            kcal: 160,
            protein: 5,
          ),
          entry(
            'c',
            DateTime(2026, 12, 2, 13),
            name: 'Latte',
            amount: '12 oz',
            kcal: 190,
          ),
          entry(
            'd',
            DateTime(2026, 12, 2, 9),
            name: 'Oatmeal',
            amount: '2 × 1 cup',
            kcal: 300,
          ),
        ]);
        expect(recent.map((r) => (r.name, r.amount, r.kcal)), [
          ('oatmeal', '1  CUP', 160),
          ('Latte', '12 oz', 190),
          ('Oatmeal', '2 × 1 cup', 300),
        ]);
        expect(recent.first.proteinGrams, 5);
        expect(recent.first.lastLoggedAt, DateTime(2026, 12, 3, 8));
      },
    );

    test('a different amount is a different food; no amount is its own', () {
      final recent = recentFoodsOf([
        entry('a', DateTime(2026, 12), name: 'Rice', amount: '1 cup'),
        entry('b', DateTime(2026, 12, 2), name: 'Rice'),
        entry('c', DateTime(2026, 12, 3), name: 'Rice', amount: ' '),
      ]);
      expect(recent.map((r) => r.amount), [null, '1 cup']);
    });

    test('leaves out entries with no name, and stops at the limit', () {
      final entries = [
        entry('blank', DateTime(2026, 12, 9), name: '  '),
        entry('none', DateTime(2026, 12, 9, 1)),
        for (var i = 0; i < 12; i++)
          entry('f$i', DateTime(2026, 12, 1, i), name: 'Food $i'),
      ];
      final recent = recentFoodsOf(entries);
      expect(recent, hasLength(recentFoodsLimit));
      expect(recent.first.name, 'Food 11');
      expect(recentFoodsOf(entries, limit: 2).map((r) => r.name), [
        'Food 11',
        'Food 10',
      ]);
    });
  });

  group('ReadRecentFoods', () {
    test('reads today and the 29 days before it, and merges them', () async {
      final now = DateTime(2026, 12, 9, 12);
      final log = _RangeRecordingLog(clock: () => now)
        ..access = FoodWriteAccess.allowed;
      await log.saveMeal([
        const FoodItemDraft(name: 'Toast', kcal: 120),
      ], eatenAt: DateTime(2026, 12, 9, 8));
      final recent = await ReadRecentFoods(log)(now: now);
      expect(log.ranges.single, (
        DateTime(2026, 11, 10),
        DateTime(2026, 12, 9),
      ));
      expect((recent as Ok<List<RecentFood>>).value.single.name, 'Toast');
    });

    test('passes a Health failure through', () async {
      final log = InMemoryFoodLogRepository()
        ..failure = const FoodLogHealthFailure('locked');
      expect(
        await ReadRecentFoods(log)(now: DateTime(2026, 12, 9)),
        isA<Err<List<RecentFood>>>(),
      );
    });
  });

  group('foodPortionOf', () {
    const oats = FoodItemDraft(
      name: 'Oatmeal',
      amount: '1 cup',
      kcal: 155,
      proteinGrams: 5.3,
      carbsGrams: 27,
      estimated: true,
    );

    test('1 is the food as it is', () {
      expect(foodPortionOf(oats, FoodPortion.one), oats);
    });

    test('multiplies every number and says so in the amount', () {
      final two = foodPortionOf(oats, FoodPortion.two);
      expect(two.kcal, 310);
      expect(two.proteinGrams, 10.6);
      expect(two.carbsGrams, 54);
      expect(two.fatGrams, isNull);
      expect(two.amount, '2 × 1 cup');
      expect(two.name, 'Oatmeal');
      expect(two.estimated, isTrue);

      final half = foodPortionOf(oats, FoodPortion.half);
      expect(half.kcal, 78); // 77.5 rounds up
      expect(half.proteinGrams, 2.7); // 2.65 to one decimal
      expect(half.amount, '½ × 1 cup');
      expect(foodPortionOf(oats, FoodPortion.oneAndHalf).kcal, 233);
    });

    test('with no amount, it counts servings', () {
      const tea = FoodItemDraft(name: 'Tea', kcal: 1);
      expect(foodPortionOf(tea, FoodPortion.two).amount, '2 servings');
      expect(foodPortionOf(tea, FoodPortion.half).amount, '½ serving');
      // Never below what Health takes.
      expect(foodPortionOf(tea, FoodPortion.half).kcal, foodItemMinKcal);
    });
  });

  group('saved foods', () {
    test('the 60-character limit counts code points, not UTF-16 units', () {
      final sixtyEmoji = '🍓' * 60; // 120 UTF-16 units, 60 code points
      expect(validateSavedFood(name: sixtyEmoji, kcal: 50), isNull);
      expect(validateSavedFood(name: '$sixtyEmoji!', kcal: 50), isNotNull);
      expect(
        validateSavedFood(name: 'Berries', amount: sixtyEmoji, kcal: 50),
        isNull,
      );
      expect(savedFoodAmountFits(null), isTrue);
      expect(savedFoodAmountFits('a' * 60), isTrue);
      expect(savedFoodAmountFits('a' * 61), isFalse);
    });

    test('capSavedFoodText trims and cuts to 60 code points, never splitting '
        'one', () {
      expect(capSavedFoodText('  Oats  '), 'Oats');
      expect(capSavedFoodText('a' * 70), 'a' * 60);
      final capped = capSavedFoodText('🍓' * 70);
      expect(capped.runes.length, 60);
      expect(capped, '🍓' * 60);
      expect(validateSavedFood(name: capped, kcal: 50), isNull);
    });

    test('validateSavedFood needs a name, and numbers Health takes', () {
      expect(validateSavedFood(name: 'Oatmeal', kcal: 150), isNull);
      expect(
        validateSavedFood(name: '  ', kcal: 150),
        isA<ValidationFailure>(),
      );
      expect(
        validateSavedFood(name: null, kcal: 150),
        isA<ValidationFailure>(),
      );
      expect(validateSavedFood(name: 'x' * 61, kcal: 1), isNotNull);
      expect(
        validateSavedFood(name: 'x', amount: 'y' * 61, kcal: 1),
        isNotNull,
      );
      expect(validateSavedFood(name: 'Big', kcal: 5001), isNotNull);
      expect(validateSavedFood(name: 'Odd', kcal: 10, fatGrams: -1), isNotNull);
    });

    test('combinedFoodDraft adds a meal up into one food', () {
      final one = combinedFoodDraft([
        const FoodItemDraft(
          name: 'Eggs',
          amount: '2 large',
          kcal: 180,
          proteinGrams: 12,
        ),
        const FoodItemDraft(
          name: 'Toast',
          kcal: 120,
          carbsGrams: 20,
          estimated: true,
        ),
      ], name: 'Breakfast');
      expect(one.name, 'Breakfast');
      expect(one.amount, isNull);
      expect(one.kcal, 300);
      expect(one.proteinGrams, 12);
      expect(one.carbsGrams, 20);
      expect(one.fatGrams, isNull);
      expect(one.estimated, isTrue);

      final single = combinedFoodDraft([
        const FoodItemDraft(name: 'Latte', amount: '12 oz', kcal: 190),
      ], name: 'My latte');
      expect(single.amount, '12 oz');
      expect(single.estimated, isFalse);
    });

    test('a saved food logs as itself', () {
      final food = SavedFood(
        id: 'x',
        name: 'Latte',
        amount: '12 oz',
        kcal: 190,
        fatGrams: 7,
        estimated: true,
        savedAt: DateTime.utc(2026, 12),
      );
      expect(
        food.toDraft(),
        const FoodItemDraft(
          name: 'Latte',
          amount: '12 oz',
          kcal: 190,
          fatGrams: 7,
          estimated: true,
        ),
      );
    });
  });
}

/// Records every range [entriesBetween] reads.
class _RangeRecordingLog extends InMemoryFoodLogRepository {
  _RangeRecordingLog({super.clock});

  final List<(DateTime, DateTime)> ranges = [];

  @override
  ResultFuture<List<FoodEntry>> entriesBetween(
    DateTime firstDay,
    DateTime lastDay,
  ) {
    ranges.add((firstDay, lastDay));
    return super.entriesBetween(firstDay, lastDay);
  }
}
