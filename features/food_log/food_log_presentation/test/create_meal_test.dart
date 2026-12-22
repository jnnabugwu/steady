import 'package:failures/failures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_presentation/food_log_presentation.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import 'helpers.dart';

void main() {
  late FoodFakes fakes;
  late int backs;
  late List<(Meal, bool)> saved;
  late int deleted;

  final oatmeal = SavedFood(
    id: 'oats',
    name: 'Oatmeal',
    amount: '1 cup',
    kcal: 150,
    proteinGrams: 5,
    carbsGrams: 27,
    fatGrams: 3,
    savedAt: DateTime.utc(2026, 12),
  );
  final eggs = SavedFood(
    id: 'eggs',
    name: 'Eggs',
    kcal: 140,
    proteinGrams: 12,
    estimated: true,
    savedAt: DateTime.utc(2026, 12),
  );

  setUp(() {
    fakes = FoodFakes();
    backs = 0;
    saved = [];
    deleted = 0;
    fakes.saved.foods[oatmeal.id] = oatmeal;
    fakes.saved.foods[eggs.id] = eggs;
  });

  Future<void> pump(WidgetTester tester, {String? mealId}) => pumpFood(
    tester,
    fakes,
    CreateMealModule(
      mealId: mealId,
      onBack: () => backs++,
      onSaved: (meal, {required edited}) => saved.add((meal, edited)),
      onDeleted: () => deleted++,
    ),
  );

  Future<void> settle(WidgetTester tester) async {
    await tester.pumpAndSettle(const Duration(milliseconds: 50));
  }

  group('Create a meal', () {
    testWidgets('starts empty: no totals, Save is off, says where meals '
        'live', (tester) async {
      await pump(tester);
      expect(find.byKey(const Key('mealNoFoods')), findsOneWidget);
      expect(find.text('0 cal'), findsOneWidget);
      expect(isEnabled(tester, 'mealSave'), isFalse);
      expect(find.byKey(const Key('mealStorageNote')), findsOneWidget);
      expect(find.byKey(const Key('mealDelete')), findsNothing);
    });

    testWidgets('the picker toggles rows, counts them, and adds them in '
        'order; the totals are worked out from the items', (tester) async {
      await pump(tester);
      await tapKey(tester, 'mealAddItems');
      await settle(tester);
      expect(isEnabled(tester, 'mealPickerDone'), isFalse);
      expect(find.text('Add items'), findsWidgets);

      await tapKey(tester, 'mealPickerRow-saved-oats');
      expect(find.byKey(const Key('picked-saved-oats')), findsOneWidget);
      expect(find.text('Add 1 item'), findsOneWidget);
      await tapKey(tester, 'mealPickerRow-saved-eggs');
      expect(find.text('Add 2 items'), findsOneWidget);
      // A second tap takes it back out.
      await tapKey(tester, 'mealPickerRow-saved-eggs');
      expect(find.byKey(const Key('unpicked-saved-eggs')), findsOneWidget);
      expect(find.text('Add 1 item'), findsOneWidget);
      await tapKey(tester, 'mealPickerRow-saved-eggs');

      await tapKey(tester, 'mealPickerDone');
      await settle(tester);
      expect(find.byKey(const Key('mealItem-0')), findsOneWidget);
      expect(find.byKey(const Key('mealItem-1')), findsOneWidget);
      // 150 + 140, and one item is an estimate, so "about".
      expect(find.text('about 290 cal'), findsOneWidget);
      expect(find.textContaining('Protein 17 g'), findsOneWidget);
    });

    testWidgets('search filters the picker, on the phone; the Recent tab '
        'lists what was logged lately', (tester) async {
      fakes.log.access = FoodWriteAccess.allowed;
      await fakes.log.saveMeal([
        const FoodItemDraft(name: 'Latte', kcal: 190),
      ], eatenAt: DateTime(2026, 12, 9, 8));
      await pump(tester);
      await tapKey(tester, 'mealAddItems');
      await settle(tester);
      await tester.enterText(find.byKey(const Key('mealPickerSearch')), 'oat');
      await tester.pump();
      expect(find.byKey(const Key('mealPickerRow-saved-oats')), findsOneWidget);
      expect(find.byKey(const Key('mealPickerRow-saved-eggs')), findsNothing);
      await tester.enterText(find.byKey(const Key('mealPickerSearch')), 'zzz');
      await tester.pump();
      expect(find.byKey(const Key('mealPickerEmpty')), findsOneWidget);
      await tester.enterText(find.byKey(const Key('mealPickerSearch')), '');
      await tapKey(tester, 'mealPickerTabRecent');
      await settle(tester);
      expect(find.text('Latte'), findsOneWidget);
    });

    testWidgets('Add by hand joins the meal without being saved on its '
        'own', (tester) async {
      await pump(tester);
      await tapKey(tester, 'mealAddItems');
      await settle(tester);
      await tapKey(tester, 'mealPickerByHand');
      await settle(tester);
      expect(isEnabled(tester, 'mealPickerAddTyped'), isFalse);
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'Banana');
      await tester.enterText(fields.at(2), '105');
      await tester.pump();
      await tapKey(tester, 'mealPickerAddTyped');
      await settle(tester);
      // Back on the list with it picked.
      expect(find.text('Add 1 item'), findsOneWidget);
      await tapKey(tester, 'mealPickerDone');
      await settle(tester);
      expect(find.text('Banana'), findsOneWidget);
      expect(find.text('105 cal'), findsWidgets);
      expect(fakes.saved.foods.keys, unorderedEquals(['oats', 'eggs']));
    });

    testWidgets('Search all foods adds the product at one serving', (
      tester,
    ) async {
      await pump(tester);
      await tapKey(tester, 'mealAddItems');
      await settle(tester);
      await tapKey(tester, 'mealPickerAllFoods');
      await settle(tester);
      await tester.enterText(
        find.byKey(const Key('mealPickerAllFoodsField')),
        'nutella',
      );
      await tester.pump();
      await tapKey(tester, 'mealPickerAllFoodsSubmit');
      await settle(tester);
      await tapKey(tester, 'mealPickerHit-${nutella.code}');
      await settle(tester);
      expect(fakes.productLookup.lookedUp, [nutella.code]);
      expect(find.text('Add 1 item'), findsOneWidget);
      await tapKey(tester, 'mealPickerDone');
      await settle(tester);
      expect(find.textContaining('Hazelnut'), findsOneWidget);
      expect(find.text('200 cal'), findsWidgets);
    });

    testWidgets('a food can be taken out again, and Save needs a name and '
        'a food', (tester) async {
      await pump(tester);
      await tapKey(tester, 'mealAddItems');
      await settle(tester);
      await tapKey(tester, 'mealPickerRow-saved-oats');
      await tapKey(tester, 'mealPickerDone');
      await settle(tester);
      expect(isEnabled(tester, 'mealSave'), isFalse);
      await tester.enterText(find.byKey(const Key('mealNameField')), 'Bowl');
      await tester.pump();
      expect(isEnabled(tester, 'mealSave'), isTrue);
      await tapKey(tester, 'mealItemRemove-0');
      expect(find.byKey(const Key('mealNoFoods')), findsOneWidget);
      expect(isEnabled(tester, 'mealSave'), isFalse);
    });

    testWidgets('Save keeps the meal on this iPhone and goes back; nothing '
        'is written to Health', (tester) async {
      await pump(tester);
      await tapKey(tester, 'mealAddItems');
      await settle(tester);
      await tapKey(tester, 'mealPickerRow-saved-oats');
      await tapKey(tester, 'mealPickerDone');
      await settle(tester);
      await tester.enterText(
        find.byKey(const Key('mealNameField')),
        '  Post-gym bowl ',
      );
      await tester.pump();
      await tapKey(tester, 'mealSave');
      await settle(tester);
      expect(backs, 1);
      final meal = fakes.meals.store.values.single;
      expect(meal.name, 'Post-gym bowl');
      expect(meal.items.single.name, 'Oatmeal');
      expect(saved.single.$1.id, meal.id);
      expect(saved.single.$2, isFalse);
      expect(fakes.log.entries, isEmpty);
    });

    testWidgets('a name another meal has: says so, keeps the screen', (
      tester,
    ) async {
      await fakes.meals.addMeal(name: 'Bowl', items: [oatmeal.toDraft()]);
      await pump(tester);
      await tapKey(tester, 'mealAddItems');
      await settle(tester);
      await tapKey(tester, 'mealPickerRow-saved-oats');
      await tapKey(tester, 'mealPickerDone');
      await settle(tester);
      await tester.enterText(find.byKey(const Key('mealNameField')), 'bowl');
      await tester.pump();
      await tapKey(tester, 'mealSave');
      await settle(tester);
      expect(find.byKey(const Key('createMealProblem')), findsOneWidget);
      expect(find.textContaining('already has that name'), findsOneWidget);
      expect(backs, 0);
      expect(fakes.meals.store, hasLength(1));
    });

    testWidgets('the name is limited to 60 characters: more is refused', (
      tester,
    ) async {
      await pump(tester);
      final name = find.byKey(const Key('mealNameField'));
      String text() => tester
          .widget<EditableText>(
            find.descendant(of: name, matching: find.byType(EditableText)),
          )
          .controller
          .text;
      await tester.enterText(name, 'x' * 60);
      await tester.pump();
      expect(text().runes.length, 60);
      await tester.enterText(name, 'x' * 61);
      await tester.pump();
      expect(text().runes.length, 60);
    });
  });

  group('Edit a meal', () {
    late Meal bowl;

    setUp(() async {
      bowl = switch (await fakes.meals.addMeal(
        name: 'Post-gym bowl',
        items: [oatmeal.toDraft(), eggs.toDraft()],
      )) {
        Ok(:final value) => value,
        Err() => fail('could not add'),
      };
    });

    testWidgets('opens with the name and foods, saves a change in place', (
      tester,
    ) async {
      await pump(tester, mealId: bowl.id);
      await settle(tester);
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('mealNameField')))
            .controller!
            .text,
        'Post-gym bowl',
      );
      expect(find.byKey(const Key('mealItem-1')), findsOneWidget);
      await tapKey(tester, 'mealItemRemove-1');
      await tapKey(tester, 'mealSave');
      await settle(tester);
      final meal = fakes.meals.store[bowl.id]!;
      expect(meal.items.map((i) => i.name), ['Oatmeal']);
      expect(meal.savedAt, bowl.savedAt);
      expect(saved.single.$2, isTrue);
      expect(backs, 1);
    });

    testWidgets('editing a saved food never changes a meal that has it', (
      tester,
    ) async {
      await fakes.saved.updateSavedFood(oatmeal.copyWith(kcal: 999));
      await pump(tester, mealId: bowl.id);
      await settle(tester);
      expect(find.textContaining('150 cal'), findsOneWidget);
      expect(find.textContaining('999'), findsNothing);
      expect(fakes.meals.store[bowl.id]!.items.first.kcal, 150);
    });

    testWidgets('Delete meal asks once more, then deletes it; Health is '
        'untouched', (tester) async {
      fakes.log.access = FoodWriteAccess.allowed;
      await fakes.log.saveMeal(
        [const FoodItemDraft(name: 'Oatmeal', kcal: 150)],
        eatenAt: testNow,
        mealName: 'Post-gym bowl',
        mealTemplateId: bowl.id,
      );
      await pump(tester, mealId: bowl.id);
      await settle(tester);
      await tapKey(tester, 'mealDelete');
      expect(find.byKey(const Key('mealDeleteAsk')), findsOneWidget);
      await tapKey(tester, 'mealDeleteKeep');
      expect(find.byKey(const Key('mealDeleteAsk')), findsNothing);
      expect(fakes.meals.store, hasLength(1));
      await tapKey(tester, 'mealDelete');
      await tapKey(tester, 'mealDeleteConfirm');
      await settle(tester);
      expect(fakes.meals.store, isEmpty);
      expect(deleted, 1);
      expect(backs, 1);
      expect(fakes.log.entries.values.single.mealName, 'Post-gym bowl');
    });

    testWidgets('a meal that is gone says so', (tester) async {
      await pump(tester, mealId: 'nope');
      await settle(tester);
      expect(find.byKey(const Key('createMealGone')), findsOneWidget);
    });
  });
}
