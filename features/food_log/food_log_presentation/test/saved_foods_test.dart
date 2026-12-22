import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_presentation/food_log_presentation.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

import 'helpers.dart';

void main() {
  late FoodFakes fakes;
  late int writeAsks;

  Future<Result<FoodWriteAccess>> askWrite() async {
    writeAsks++;
    await fakes.log.requestWriteAccess();
    return await fakes.log.writeAccess();
  }

  final oatmeal = SavedFood(
    id: 'oats',
    name: 'Oatmeal',
    amount: '1 cup',
    kcal: 155,
    proteinGrams: 5.3,
    carbsGrams: 27,
    fatGrams: 2.6,
    savedAt: DateTime.utc(2026, 12),
  );

  setUp(() {
    fakes = FoodFakes();
    writeAsks = 0;
    fakes.saved.foods[oatmeal.id] = oatmeal;
  });

  ProviderContainer container() {
    final c = ProviderContainer(overrides: fakes.overrides);
    addTearDown(c.dispose);
    return c;
  }

  Future<void> logEarlier(String name, String? amount, int kcal, int hour) =>
      fakes.log.saveMeal([
        FoodItemDraft(name: name, amount: amount, kcal: kcal),
      ], eatenAt: DateTime(2026, 12, 9, hour));

  group('QuickLogController (one-tap logging)', () {
    test('a saved food: writes the multiplied values to Health at once, '
        'after asking for write access', () async {
      final c = container();
      final sub = c.listen(quickLogControllerProvider, (_, _) {});
      addTearDown(sub.close);
      final logged = await c
          .read(quickLogControllerProvider.notifier)
          .logSavedFood(oatmeal, FoodPortion.oneAndHalf, askWrite: askWrite);

      expect(writeAsks, 1);
      final entry = fakes.log.entries.values.single;
      expect(logged?.entries, [entry]);
      expect(logged?.name, 'Oatmeal');
      expect(entry.name, 'Oatmeal');
      expect(entry.amount, '1½ × 1 cup');
      expect(entry.kcal, 233); // 155 × 1.5 = 232.5
      expect(entry.proteinGrams, 8); // 7.95, to one decimal
      expect(entry.carbsGrams, 40.5);
      expect(entry.fatGrams, 3.9);
      expect(entry.loggedAt, testNow);
      expect(entry.estimated, isFalse);
      expect(fakes.analytics.events.single.properties, {
        'method': 'saved',
        'items': 1,
        'edited': false,
      });
    });

    test(
      'a recent food: logs as recent, the latest numbers, doubled',
      () async {
        fakes.log.access = FoodWriteAccess.allowed;
        await logEarlier('Latte', '12 oz', 190, 8);
        final c = container();
        final recent = await c.read(recentFoodsProvider.future);
        expect(recent.single.name, 'Latte');
        final sub = c.listen(quickLogControllerProvider, (_, _) {});
        addTearDown(sub.close);
        final logged = await c
            .read(quickLogControllerProvider.notifier)
            .logRecentFood(recent.single, FoodPortion.two, askWrite: askWrite);
        expect(logged!.entries.single.kcal, 380);
        expect(logged.entries.single.amount, '2 × 12 oz');
        expect(fakes.log.entries, hasLength(2));
        expect(fakes.analytics.events.single.properties['method'], 'recent');
      },
    );

    test('undo removes exactly the samples it wrote', () async {
      fakes.log.access = FoodWriteAccess.allowed;
      await logEarlier('Toast', null, 120, 7);
      final c = container();
      final sub = c.listen(quickLogControllerProvider, (_, _) {});
      addTearDown(sub.close);
      final controller = c.read(quickLogControllerProvider.notifier);
      final logged = await controller.logSavedFood(
        oatmeal,
        FoodPortion.one,
        askWrite: askWrite,
      );
      expect(fakes.log.entries, hasLength(2));
      expect(await controller.undoQuickLog(logged!), isTrue);
      expect(fakes.log.entries.values.map((e) => e.name), ['Toast']);
    });

    test('write access turned off: denied, nothing written', () async {
      fakes.log.allowWhenAsked = false;
      final c = container();
      final sub = c.listen(quickLogControllerProvider, (_, _) {});
      addTearDown(sub.close);
      final logged = await c
          .read(quickLogControllerProvider.notifier)
          .logSavedFood(oatmeal, FoodPortion.one, askWrite: askWrite);
      expect(logged, isNull);
      expect(fakes.log.entries, isEmpty);
      expect(
        c.read(quickLogControllerProvider).error,
        isA<FoodLogWriteDeniedFailure>(),
      );
      expect(fakes.analytics.events, isEmpty);
    });

    test(
      'more than one entry takes: a ValidationFailure, never asked',
      () async {
        final c = container();
        final sub = c.listen(quickLogControllerProvider, (_, _) {});
        addTearDown(sub.close);
        final logged = await c
            .read(quickLogControllerProvider.notifier)
            .logSavedFood(
              oatmeal.copyWith(kcal: 3000),
              FoodPortion.two,
              askWrite: askWrite,
            );
        expect(logged, isNull);
        expect(writeAsks, 0);
        expect(
          c.read(quickLogControllerProvider).error,
          isA<ValidationFailure>(),
        );
      },
    );
  });

  group('QuickLogController, a saved meal (#367)', () {
    final bowl = Meal(
      id: 'meal-7',
      name: 'Post-gym bowl',
      savedAt: DateTime.utc(2026, 12),
      items: const [
        FoodItemDraft(name: 'Rice', amount: '1 cup', kcal: 200, carbsGrams: 45),
        FoodItemDraft(
          name: 'Chicken',
          kcal: 280,
          proteinGrams: 40,
          estimated: true,
        ),
      ],
    );

    Future<ProviderContainer> listening() async {
      final c = container();
      final sub = c.listen(quickLogControllerProvider, (_, _) {});
      addTearDown(sub.close);
      return c;
    }

    test('writes every item scaled, as one meal carrying its name and id, '
        'after asking for write access', () async {
      final c = await listening();
      final logged = await c
          .read(quickLogControllerProvider.notifier)
          .logMeal(bowl, FoodPortion.oneAndHalf, askWrite: askWrite);

      expect(writeAsks, 1);
      final entries = fakes.log.entries.values.toList();
      expect(logged?.entries, entries);
      expect(logged?.name, 'Post-gym bowl');
      expect(entries.map((e) => e.name), ['Rice', 'Chicken']);
      expect(entries.map((e) => e.kcal), [300, 420]);
      expect(entries.map((e) => e.mealName).toSet(), {'Post-gym bowl'});
      expect(entries.map((e) => e.mealTemplateId).toSet(), {'meal-7'});
      expect(entries.map((e) => e.mealId).toSet(), hasLength(1));
      expect(entries.map((e) => e.estimated), [false, true]);
      // The food log's own event, then the meal's: counts and fixed labels,
      // never the name or a number of calories.
      final events = fakes.analytics.events;
      expect(events.map((e) => e.name), ['food_logged', 'meal_logged']);
      expect(events.first.properties, {
        'method': 'saved',
        'items': 2,
        'edited': false,
      });
      expect(events.last.properties, {
        'items': 2,
        'portion': 'oneAndHalf',
        'from': 'list',
      });
      expect(
        fakes.analytics.events.map((e) => e.properties.toString()).join(),
        isNot(contains('Post-gym')),
      );
    });

    test('a food that is not from a meal has neither', () async {
      final c = await listening();
      await c
          .read(quickLogControllerProvider.notifier)
          .logSavedFood(oatmeal, FoodPortion.one, askWrite: askWrite);
      final entry = fakes.log.entries.values.single;
      expect(entry.mealName, isNull);
      expect(entry.mealTemplateId, isNull);
    });

    test('Undo removes every item', () async {
      final c = await listening();
      final controller = c.read(quickLogControllerProvider.notifier);
      final logged = await controller.logMeal(
        bowl,
        FoodPortion.one,
        askWrite: askWrite,
      );
      expect(fakes.log.entries, hasLength(2));
      expect(await controller.undoQuickLog(logged!), isTrue);
      expect(fakes.log.entries, isEmpty);
    });

    test('renaming or deleting the meal later leaves past entries as '
        'logged', () async {
      final c = await listening();
      await c
          .read(quickLogControllerProvider.notifier)
          .logMeal(bowl, FoodPortion.one, askWrite: askWrite);
      await fakes.meals.addMeal(name: bowl.name, items: bowl.items);
      await fakes.meals.deleteAllMeals();
      expect(fakes.log.entries.values.map((e) => e.mealName).toSet(), {
        'Post-gym bowl',
      });
    });

    test('a portion that makes an item more than Health takes saves '
        'nothing and never asks', () async {
      final c = await listening();
      final big = bowl.copyWith(items: [bowl.items.first.copyWith(kcal: 3000)]);
      final logged = await c
          .read(quickLogControllerProvider.notifier)
          .logMeal(big, FoodPortion.two, askWrite: askWrite);
      expect(logged, isNull);
      expect(writeAsks, 0);
      expect(fakes.log.entries, isEmpty);
      expect(
        c.read(quickLogControllerProvider).error,
        isA<ValidationFailure>(),
      );
    });
  });

  group('SavedFoodsSection', () {
    late List<QuickLogged> logged;
    late int edits;

    Future<void> pump(WidgetTester tester, {bool compact = false}) => pumpFood(
      tester,
      fakes,
      Scaffold(
        child: SingleChildScrollView(
          child: SavedFoodsSection(
            compact: compact,
            onLogged: logged.add,
            onEditRequested: () => edits++,
            onHealthWriteRequested: askWrite,
            onOpenSettings: () {},
          ),
        ),
      ),
    );

    setUp(() {
      logged = [];
      edits = 0;
    });

    testWidgets('nothing saved or recent: nothing shown', (tester) async {
      fakes.saved.foods.clear();
      await pump(tester);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('savedFoodsSection')), findsNothing);
    });

    testWidgets('saved, then recent; a recent that is a saved food is left '
        'out', (tester) async {
      fakes.log.access = FoodWriteAccess.allowed;
      await logEarlier('Oatmeal', '1 cup', 150, 7);
      await logEarlier('Latte', '12 oz', 190, 8);
      await pump(tester);
      await tester.pumpAndSettle();
      expect(find.text('SAVED'), findsOneWidget);
      expect(find.text('RECENT'), findsOneWidget);
      expect(find.text('Oatmeal'), findsOneWidget);
      expect(find.text('Latte'), findsOneWidget);
      expect(find.text('1 cup · 155 cal'), findsOneWidget);
      expect(find.text('12 oz · 190 cal'), findsOneWidget);
      await tapKey(tester, 'savedFoodsEdit');
      expect(edits, 1);
    });

    testWidgets('the amount picker changes what a tap logs, and the tap '
        'logs it', (tester) async {
      await pump(tester);
      await tester.pumpAndSettle();
      await tapKey(tester, 'foodPortion-two');
      expect(find.text('2 × 1 cup · 310 cal'), findsOneWidget);
      await tapKey(tester, 'savedFood-oats');
      await tester.pumpAndSettle();
      expect(logged.single.entries.single.kcal, 310);
      expect(fakes.log.entries.values.single.amount, '2 × 1 cup');
    });

    testWidgets('compact (the + sheet, #310): chips in one row, the amount as '
        'one pill that cycles, and a tap logs it', (tester) async {
      fakes.log.access = FoodWriteAccess.allowed;
      await logEarlier('Latte', '12 oz', 190, 8);
      await pump(tester, compact: true);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('savedFoodsChips')), findsOneWidget);
      expect(find.byKey(const Key('foodPortion-two')), findsNothing);
      expect(find.text('Oatmeal'), findsOneWidget);
      expect(find.text('Latte'), findsOneWidget);
      expect(find.text('1×'), findsOneWidget);
      await tapKey(tester, 'foodPortionCycle');
      expect(find.text('1½×'), findsOneWidget);
      await tapKey(tester, 'foodPortionCycle');
      await tapKey(tester, 'foodPortionCycle');
      expect(find.text('½×'), findsOneWidget); // two, then around to half
      await tapKey(tester, 'foodPortionCycle');
      await tapKey(tester, 'foodPortionCycle');
      await tapKey(tester, 'savedFood-oats');
      await tester.pumpAndSettle();
      expect(logged.single.entries.single.kcal, 233); // 155 × 1.5
      expect(fakes.log.entries.values.length, 2);
    });

    group('meals (#369)', () {
      final bowl = Meal(
        id: 'meal-7',
        name: 'Post-gym bowl',
        savedAt: DateTime.utc(2026, 12),
        items: const [
          FoodItemDraft(name: 'Rice', kcal: 200),
          FoodItemDraft(name: 'Chicken', kcal: 280),
        ],
      );

      Future<void> logMealEarlier(String id, String name, DateTime at) =>
          fakes.log.saveMeal(
            const [
              FoodItemDraft(name: 'Rice', kcal: 200),
              FoodItemDraft(name: 'Chicken', kcal: 280),
            ],
            eatenAt: at,
            mealName: name,
            mealTemplateId: id,
          );

      testWidgets('a saved meal is a chip first; one tap logs it at the '
          'picked amount, as one meal', (tester) async {
        await fakes.meals.addMeal(name: bowl.name, items: bowl.items);
        await pump(tester, compact: true);
        await tester.pumpAndSettle();
        final chip = find.byWidgetPredicate(
          (w) => w.key.toString().contains('savedMeal-'),
        );
        expect(chip, findsOneWidget);
        expect(find.text('Post-gym bowl'), findsOneWidget);
        expect(find.text('480'), findsOneWidget);
        await tapKey(tester, 'foodPortionCycle'); // 1½×
        await tester.tap(chip);
        await tester.pumpAndSettle();
        expect(logged.single.name, 'Post-gym bowl');
        expect(logged.single.entries.map((e) => e.kcal), [300, 420]);
        final names = {for (final e in fakes.log.entries.values) e.mealName};
        expect(names, {'Post-gym bowl'});
        expect(fakes.analytics.events.last.properties, {
          'items': 2,
          'portion': 'oneAndHalf',
          'from': 'chip',
        });
      });

      testWidgets('logging a meal never fills Recent with its items; a '
          'recent meal still saved shows once', (tester) async {
        fakes.log.access = FoodWriteAccess.allowed;
        final saved = ((await fakes.meals.addMeal(
          name: bowl.name,
          items: bowl.items,
        )) as Ok<Meal>).value;
        await logMealEarlier(
          saved.id,
          'Post-gym bowl',
          DateTime(2026, 12, 9, 8),
        );
        await pump(tester);
        await tester.pumpAndSettle();
        expect(find.text('Post-gym bowl'), findsOneWidget);
        expect(find.text('Rice'), findsNothing);
        expect(find.text('Chicken'), findsNothing);
      });

      testWidgets('a recent meal whose definition was deleted still shows '
          'and logs its items again as one meal', (tester) async {
        fakes.log.access = FoodWriteAccess.allowed;
        await logMealEarlier('gone', 'Old bowl', DateTime(2026, 12, 9, 8));
        await pump(tester, compact: true);
        await tester.pumpAndSettle();
        expect(find.text('Old bowl'), findsOneWidget);
        await tapKey(tester, 'recentMeal-gone');
        await tester.pumpAndSettle();
        expect(logged.single.entries, hasLength(2));
        expect(
          fakes.log.entries.values.where((e) => e.mealName == 'Old bowl'),
          hasLength(4),
        );
      });

      testWidgets('only meals saved: the section and See all still show', (
        tester,
      ) async {
        fakes.saved.foods.clear();
        await fakes.meals.addMeal(name: bowl.name, items: bowl.items);
        await pump(tester, compact: true);
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('savedFoodsSection')), findsOneWidget);
        await tapKey(tester, 'savedFoodsEdit');
        expect(edits, 1);
      });
    });

    testWidgets('Health write off: says where, with Open Settings', (
      tester,
    ) async {
      fakes.log.allowWhenAsked = false;
      await pump(tester);
      await tester.pumpAndSettle();
      await tapKey(tester, 'savedFood-oats');
      await tester.pumpAndSettle();
      expect(logged, isEmpty);
      expect(find.byKey(const Key('savedFoodsOpenSettings')), findsOneWidget);
    });
  });

  group('the undo banner', () {
    testWidgets('Undo removes the food from Health, says so, then goes', (
      tester,
    ) async {
      fakes.log.access = FoodWriteAccess.allowed;
      final saved = (await fakes.log.saveMeal([
        oatmeal.toDraft(),
      ], eatenAt: testNow) as Ok<List<FoodEntry>>).value;
      var undone = 0;
      await pumpFood(
        tester,
        fakes,
        Builder(
          builder: (context) => PrimaryButton(
            key: const Key('show'),
            onPressed: () => showFoodLoggedBanner(
              context,
              QuickLogged(name: 'Oatmeal', entries: saved),
              bottom: 100,
              onUndone: () => undone++,
            ),
            child: const Text('show'),
          ),
        ),
      );
      await tapKey(tester, 'show');
      expect(find.text('Logged Oatmeal'), findsOneWidget);
      await tapKey(tester, 'foodLoggedUndo');
      await tester.pump();
      expect(fakes.log.entries, isEmpty);
      expect(find.text('Removed from Apple Health'), findsOneWidget);
      expect(undone, 1);
      await tester.pump(const Duration(seconds: 3));
      expect(find.byKey(const Key('foodLoggedBanner')), findsNothing);
    });

    testWidgets('goes by itself, leaving the food logged', (tester) async {
      fakes.log.access = FoodWriteAccess.allowed;
      final saved = (await fakes.log.saveMeal([
        oatmeal.toDraft(),
      ], eatenAt: testNow) as Ok<List<FoodEntry>>).value;
      await pumpFood(
        tester,
        fakes,
        Builder(
          builder: (context) => PrimaryButton(
            key: const Key('show'),
            onPressed: () => showFoodLoggedBanner(
              context,
              QuickLogged(name: 'Oatmeal', entries: saved),
              bottom: 100,
            ),
            child: const Text('show'),
          ),
        ),
      );
      await tapKey(tester, 'show');
      expect(find.byKey(const Key('foodLoggedBanner')), findsOneWidget);
      await tester.pump(foodLoggedBannerDuration);
      await tester.pump();
      expect(find.byKey(const Key('foodLoggedBanner')), findsNothing);
      expect(fakes.log.entries, hasLength(1));
    });
  });

  group('SavedFoodsModule', () {
    testWidgets('rename and change one; Health is untouched', (tester) async {
      fakes.log.access = FoodWriteAccess.allowed;
      await logEarlier('Oatmeal', '1 cup', 155, 7);
      final before = Map.of(fakes.log.entries);
      await pumpFood(tester, fakes, SavedFoodsModule(onBack: () {}));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Changing or deleting a saved food doesn’t change anything '
          'you’ve already logged.',
        ),
        findsOneWidget,
      );
      await tapKey(tester, 'savedFoodEdit-oats');
      await tester.enterText(
        find.byKey(const Key('foodItemName')),
        'Overnight oats',
      );
      await tester.enterText(find.byKey(const Key('foodItemKcal')), '180');
      await tester.pump();
      await tapKey(tester, 'savedFoodSave');
      await tester.pumpAndSettle();
      final food = fakes.saved.foods['oats']!;
      expect((food.name, food.kcal), ('Overnight oats', 180));
      expect(find.text('Overnight oats'), findsOneWidget);
      expect(fakes.log.entries, before);
    });

    testWidgets('a name another saved food has: says so, keeps both', (
      tester,
    ) async {
      fakes.saved.foods['latte'] = SavedFood(
        id: 'latte',
        name: 'Latte',
        kcal: 190,
        savedAt: DateTime.utc(2026, 12),
      );
      await pumpFood(tester, fakes, SavedFoodsModule(onBack: () {}));
      await tester.pumpAndSettle();
      await tapKey(tester, 'savedFoodEdit-oats');
      await tester.enterText(find.byKey(const Key('foodItemName')), 'latte');
      await tester.pump();
      await tapKey(tester, 'savedFoodSave');
      await tester.pumpAndSettle();
      expect(
        find.text('Another saved food already has that name'),
        findsOneWidget,
      );
      expect(fakes.saved.foods['oats']!.name, 'Oatmeal');
    });

    testWidgets('delete one', (tester) async {
      await pumpFood(tester, fakes, SavedFoodsModule(onBack: () {}));
      await tester.pumpAndSettle();
      await tapKey(tester, 'savedFoodEdit-oats');
      await tapKey(tester, 'savedFoodDelete');
      await tester.pumpAndSettle();
      expect(fakes.saved.foods, isEmpty);
      expect(find.byKey(const Key('savedFoodsEmpty')), findsOneWidget);
    });
  });

  group('See all: saved foods and meals (#369)', () {
    late List<QuickLogged> logged;
    late List<String> editedMeals;
    late int creates;

    setUp(() {
      logged = [];
      editedMeals = [];
      creates = 0;
      fakes.log.access = FoodWriteAccess.allowed;
    });

    Future<Meal> addBowl() async {
      final result = await fakes.meals.addMeal(
        name: 'Post-gym bowl',
        items: const [
          FoodItemDraft(name: 'Rice', kcal: 200),
          FoodItemDraft(name: 'Chicken', kcal: 280),
        ],
      );
      return (result as Ok<Meal>).value;
    }

    Future<void> pump(WidgetTester tester) async {
      await pumpFood(
        tester,
        fakes,
        SavedFoodsModule(
          onBack: () {},
          onLogged: logged.add,
          onHealthWriteRequested: askWrite,
          onCreateMealRequested: () => creates++,
          onEditMealRequested: editedMeals.add,
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('Charles asks what is on the menu; All lists foods and meals '
        'A to Z, a meal tagged', (tester) async {
      final bowl = await addBowl();
      await pump(tester);
      expect(find.text('What’s on the menu?'), findsOneWidget);
      expect(find.byType(SteadyTortoise), findsOneWidget);
      expect(find.byKey(Key('mealRow-${bowl.id}')), findsOneWidget);
      expect(find.text('Meal'), findsOneWidget);
      expect(find.text('2 items · 480 cal'), findsOneWidget);
      final mealTop = tester.getTopLeft(find.byKey(Key('mealRow-${bowl.id}')));
      final foodTop = tester.getTopLeft(
        find.byKey(const Key('savedFoodRow-oats')),
      );
      expect(foodTop.dy, lessThan(mealTop.dy)); // Oatmeal, then Post-gym
    });

    testWidgets('the tabs show only meals or only foods; search filters on '
        'the phone', (tester) async {
      final bowl = await addBowl();
      await pump(tester);
      await tapKey(tester, 'seeAllTab-meals');
      expect(find.byKey(Key('mealRow-${bowl.id}')), findsOneWidget);
      expect(find.byKey(const Key('savedFoodRow-oats')), findsNothing);
      await tapKey(tester, 'seeAllTab-foods');
      expect(find.byKey(Key('mealRow-${bowl.id}')), findsNothing);
      expect(find.byKey(const Key('savedFoodRow-oats')), findsOneWidget);
      await tapKey(tester, 'seeAllTab-all');
      await tester.enterText(find.byKey(const Key('seeAllSearch')), 'bowl');
      await tester.pump();
      expect(find.byKey(Key('mealRow-${bowl.id}')), findsOneWidget);
      expect(find.byKey(const Key('savedFoodRow-oats')), findsNothing);
      await tester.enterText(find.byKey(const Key('seeAllSearch')), 'zzz');
      await tester.pump();
      expect(find.text('Nothing here matches that.'), findsOneWidget);
    });

    testWidgets('a row logs on its +, at the pill amount; a meal as one '
        'meal', (tester) async {
      final bowl = await addBowl();
      await pump(tester);
      await tapKey(tester, 'foodPortionCycle'); // 1½×
      await tapKey(tester, 'mealLog-${bowl.id}');
      await tester.pumpAndSettle();
      expect(logged.single.name, 'Post-gym bowl');
      expect(logged.single.entries.map((e) => e.kcal), [300, 420]);
      await tapKey(tester, 'savedFoodLog-oats');
      await tester.pumpAndSettle();
      expect(logged.last.entries.single.kcal, 233);
    });

    testWidgets('Create a meal is pinned, and the empty states say what to '
        'do', (tester) async {
      fakes.saved.foods.clear();
      await pump(tester);
      expect(find.byKey(const Key('seeAllCreateMeal')), findsOneWidget);
      expect(
        find.text(
          'Nothing saved yet. Create a meal, or turn on “Save for next time” '
          'when you log food.',
        ),
        findsOneWidget,
      );
      await tapKey(tester, 'seeAllTab-meals');
      expect(
        find.text(
          'No meals yet. Create one from foods you often eat together.',
        ),
        findsOneWidget,
      );
      await tapKey(tester, 'seeAllCreateMeal');
      expect(creates, 1);
    });

    testWidgets('a meal opens to edit', (tester) async {
      final bowl = await addBowl();
      await pump(tester);
      await tapKey(tester, 'mealEdit-${bowl.id}');
      expect(editedMeals, [bowl.id]);
    });

    testWidgets('without the logging callbacks there is no +', (tester) async {
      await addBowl();
      await pumpFood(tester, fakes, SavedFoodsModule(onBack: () {}));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('savedFoodLog-oats')), findsNothing);
      expect(find.byKey(const Key('foodPortionCycle')), findsNothing);
      expect(find.byKey(const Key('seeAllCreateMeal')), findsNothing);
    });
  });

  group('SavedFoodsSettingsCard', () {
    testWidgets('Delete saved foods asks first, then deletes them all, and '
        'nothing in Health', (tester) async {
      fakes.log.access = FoodWriteAccess.allowed;
      await logEarlier('Oatmeal', '1 cup', 155, 7);
      await fakes.meals.addMeal(
        name: 'Post-gym bowl',
        items: const [FoodItemDraft(name: 'Rice', kcal: 200)],
      );
      var edits = 0;
      await pumpFood(
        tester,
        fakes,
        SavedFoodsSettingsCard(onEditRequested: () => edits++),
      );
      await tester.pumpAndSettle();
      expect(find.text('1 saved food · 1 meal'), findsOneWidget);
      expect(find.byKey(const Key('savedFoodsStorageLine')), findsOneWidget);
      await tapKey(tester, 'savedFoodsEditButton');
      expect(edits, 1);

      await tapKey(tester, 'savedFoodsDeleteButton');
      await tester.pumpAndSettle();
      await tapKey(tester, 'savedFoodsDeleteCancel');
      await tester.pumpAndSettle();
      expect(fakes.saved.foods, hasLength(1));

      await tapKey(tester, 'savedFoodsDeleteButton');
      await tester.pumpAndSettle();
      await tapKey(tester, 'savedFoodsDeleteConfirm');
      await tester.pumpAndSettle();
      expect(fakes.saved.foods, isEmpty);
      expect(
        await fakes.meals.meals(),
        isA<Ok<List<Meal>>>().having((r) => r.value, 'meals', isEmpty),
      );
      expect(find.text('Saved foods and meals deleted.'), findsOneWidget);
      expect(find.text('No saved foods · No meals'), findsOneWidget);
      expect(fakes.log.entries, hasLength(1));
    });

    testWidgets('renders nothing where food logging is not bound', (
      tester,
    ) async {
      fakes.supported = false;
      await pumpFood(
        tester,
        fakes,
        SavedFoodsSettingsCard(onEditRequested: () {}),
      );
      expect(find.byKey(const Key('savedFoodsSettingsCard')), findsNothing);
    });
  });
}
