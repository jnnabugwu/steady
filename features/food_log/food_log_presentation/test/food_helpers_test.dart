import 'package:flutter_test/flutter_test.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_presentation/food_log_presentation.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

void main() {
  final now = DateTime(2026, 12, 9, 12, 30);

  test('labels: times, days, numbers, macros', () {
    expect(foodTimeLabel(DateTime(2026, 12, 9, 0, 5)), '12:05 AM');
    expect(
      foodDayTimeLabel(DateTime(2026, 12, 9, 8, 10), now: now),
      'Today, 8:10 AM',
    );
    expect(
      foodDayTimeLabel(DateTime(2026, 12, 8, 21, 30), now: now),
      'Yesterday, 9:30 PM',
    );
    expect(
      foodDayTimeLabel(DateTime(2026, 12, 3, 12, 40), now: now),
      'Dec 3, 12:40 PM',
    );
    expect(foodKcalLabel(1240, about: true), 'about 1,240');
    expect(foodKcalLabel(190, about: false), '190');
    expect(foodTotalLabel(525), 'About 525 cal');
    expect(foodMacrosLine(protein: 12, fat: 2.5), 'Protein 12 g · Fat 2.5 g');
    expect(foodMacrosLine(), isNull);
    expect(foodMacrosAreEmpty((protein: null, carbs: null, fat: null)), isTrue);
    expect(foodMacrosAreEmpty((protein: 0, carbs: null, fat: null)), isFalse);
  });

  test('a meal time is today or yesterday, never later than now', () {
    expect(
      mealTimeFor(
        yesterday: false,
        time: const TimeOfDay(hour: 8, minute: 10),
        now: now,
      ),
      DateTime(2026, 12, 9, 8, 10),
    );
    expect(
      mealTimeFor(
        yesterday: true,
        time: const TimeOfDay(hour: 23, minute: 0),
        now: now,
      ),
      DateTime(2026, 12, 8, 23),
    );
    expect(
      mealTimeFor(
        yesterday: false,
        time: const TimeOfDay(hour: 13, minute: 0),
        now: now,
      ),
      isNull,
    );
  });

  group('foodItemDraftFrom', () {
    FoodItemDraft? draft({
      String name = 'Toast',
      String kcal = '120',
      String protein = '',
      int minKcal = foodItemMinKcal,
      bool nameRequired = true,
    }) => foodItemDraftFrom(
      name: name,
      amount: ' 1 slice ',
      kcal: kcal,
      protein: protein,
      carbs: '',
      fat: '',
      minKcal: minKcal,
      nameRequired: nameRequired,
      estimated: false,
    );

    test('reads the fields, trimmed; blank macros are none', () {
      expect(
        draft(protein: '4,5'),
        const FoodItemDraft(
          name: 'Toast',
          amount: '1 slice',
          kcal: 120,
          proteinGrams: 4.5,
        ),
      );
    });

    test('calories are whole, in range; 0 only where allowed', () {
      expect(draft(kcal: ''), isNull);
      expect(draft(kcal: '5001'), isNull);
      expect(draft(kcal: '0'), isNull);
      expect(draft(kcal: '0', minKcal: 0)?.kcal, 0);
    });

    test('grams from 0 to 1,000', () {
      expect(draft(protein: '1001'), isNull);
      expect(draft(protein: 'abc'), isNull);
    });

    test('a name only where it is needed', () {
      expect(draft(name: ' '), isNull);
      expect(draft(name: ' ', nameRequired: false)?.name, isNull);
    });
  });

  group('background estimates (#231)', () {
    EstimatedItem item(String name) => EstimatedItem(
      name: name,
      kcal: 100,
      confidence: EstimateConfidence.high,
    );

    test('the meal is named by the time it was taken, never judged', () {
      expect(foodMealWord(DateTime(2026, 12, 9, 7, 30)), 'breakfast');
      expect(foodMealWord(DateTime(2026, 12, 9, 12, 40)), 'lunch');
      expect(foodMealWord(DateTime(2026, 12, 9, 16, 30)), 'meal');
      expect(foodMealWord(DateTime(2026, 12, 9, 19)), 'dinner');
      expect(foodMealWord(DateTime(2026, 12, 9, 23, 30)), 'meal');
      expect(
        FoodLogCopy.readyTitle(DateTime(2026, 12, 9, 12, 40)),
        'Your lunch estimate is ready',
      );
    });

    test('the items in a few words', () {
      expect(foodItemsSummary(const []), '');
      expect(foodItemsSummary([item('Eggs')]), 'Eggs');
      expect(foodItemsSummary([item('Eggs'), item('Toast')]), 'Eggs and toast');
      expect(
        foodItemsSummary([item('Burrito bowl'), item('Chips'), item('Salsa')]),
        'Burrito bowl and 2 more',
      );
    });

    test('the ready row and the notification say "about", and nothing '
        'counts yet', () {
      expect(
        FoodLogCopy.readyRow(1240),
        'About 1,240 · not counted until you check it',
      );
      expect(
        FoodLogCopy.readyNotificationBody(
          FoodEstimate(items: [item('Eggs'), item('Toast')]),
        ),
        'Eggs and toast, about 200 cal. Check it, then it’s saved to Apple '
        'Health.',
      );
    });
  });
}
