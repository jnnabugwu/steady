import 'dart:async';

import 'package:failures/failures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_presentation/food_log_presentation.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

import 'helpers.dart';

void main() {
  late FoodFakes fakes;
  late int logFood;
  late List<String> opened;

  setUp(() {
    fakes = FoodFakes()..log.access = FoodWriteAccess.allowed;
    logFood = 0;
    opened = [];
  });

  Future<void> pump(
    WidgetTester tester, {
    bool compact = false,
    bool withButton = true,
    FoodMacroTotals? macros,
  }) async {
    await pumpFood(
      tester,
      fakes,
      Scaffold(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: FoodTodayCard(
            day: testNow,
            compact: compact,
            onLogFood: withButton ? () => logFood++ : null,
            onEntrySelected: opened.add,
            macrosEaten: macros,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> saveMeals() async {
    await fakes.log.saveMeal(const [
      FoodItemDraft(name: 'Oatmeal with banana', kcal: 350, estimated: true),
    ], eatenAt: DateTime(2026, 12, 9, 8, 10));
    await fakes.log.saveMeal(const [
      FoodItemDraft(name: 'Turkey sandwich', kcal: 520, estimated: true),
      FoodItemDraft(name: 'Apple', kcal: 95, estimated: true),
    ], eatenAt: DateTime(2026, 12, 9, 11, 40));
    await fakes.log.saveMeal(const [
      FoodItemDraft(kcal: 190),
    ], eatenAt: DateTime(2026, 12, 9, 10));
    // Yesterday's isn't today's.
    await fakes.log.saveMeal(const [
      FoodItemDraft(name: 'Pasta', kcal: 600),
    ], eatenAt: DateTime(2026, 12, 8, 20));
  }

  testWidgets('nothing logged: says what logging is, with Log food', (
    tester,
  ) async {
    await pump(tester);
    expect(find.text('Food today'), findsOneWidget);
    expect(
      find.text('Say or type what you ate. Steady saves it to Apple Health.'),
      findsOneWidget,
    );
    await tapKey(tester, 'foodTodayLogFood');
    expect(logFood, 1);
  });

  testWidgets('entries grouped by meal, in time order, with how they were '
      'logged; tapping one opens it', (tester) async {
    await saveMeals();
    await pump(tester);
    expect(find.text('Pasta'), findsNothing);
    expect(find.text('8:10 AM · Described'), findsOneWidget);
    expect(find.text('10:00 AM · By hand'), findsOneWidget);
    expect(find.text('11:40 AM · Described'), findsOneWidget);
    expect(find.text('about 350'), findsOneWidget);
    expect(find.text('190'), findsOneWidget);
    expect(find.text('Food'), findsOneWidget);

    final times = [
      for (final text in ['8:10 AM', '10:00 AM', '11:40 AM'])
        tester.getTopLeft(find.textContaining(text)).dy,
    ];
    expect(times, orderedEquals([...times]..sort()));

    final apple = fakes.log.entries.values.firstWhere((e) => e.name == 'Apple');
    await tapKey(tester, 'foodTodayEntry-${apple.entryId}');
    expect(opened, [apple.entryId]);
  });

  testWidgets("without the card's button, the empty text points at +", (
    tester,
  ) async {
    await pump(tester, withButton: false);
    expect(find.byKey(const Key('foodTodayLogFood')), findsNothing);
    expect(
      find.text(
        'Tap + to describe a meal or add it by hand. Steady saves it to '
        'Apple Health.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('compact (Cal AI): a Log food row and the note', (tester) async {
    await pump(tester, compact: true);
    expect(find.text('Food today'), findsNothing);
    expect(find.byKey(const Key('foodTodayLogFood')), findsOneWidget);
    expect(
      find.text('Already in Cal AI? No need to log it here too.'),
      findsOneWidget,
    );
  });

  testWidgets('no button (logging opens from +): compact with nothing '
      'logged takes no space', (tester) async {
    await pump(tester, compact: true, withButton: false);
    expect(find.byKey(const Key('foodTodayCard')), findsNothing);
  });

  testWidgets('compact with no button still says when the read fails', (
    tester,
  ) async {
    fakes.log.failure = const FoodLogHealthFailure('locked');
    await pump(tester, compact: true, withButton: false);
    expect(find.byKey(const Key('foodTodayError')), findsOneWidget);
  });

  testWidgets('a Health read that fails says so', (tester) async {
    fakes.log.failure = const FoodLogHealthFailure('locked');
    await pump(tester);
    expect(find.byKey(const Key('foodTodayError')), findsOneWidget);
  });

  testWidgets('loading shows the bar and a skeleton, then the entries', (
    tester,
  ) async {
    final read = Completer<Result<List<FoodEntry>>>();
    fakes.log.heldRead = read.future;
    await pumpFood(
      tester,
      fakes,
      FoodTodayCard(day: testNow, onEntrySelected: (_) {}),
    );
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(SteadyProgressBar), findsOneWidget);
    expect(find.byType(SteadySkeleton), findsWidgets);
    read.complete(const Ok([]));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('foodTodayEmpty')), findsOneWidget);
  });

  group("the day's macros (#232)", () {
    testWidgets('under the title, each labelled, with its swatch; never a '
        'target or what is left', (tester) async {
      await saveMeals();
      await pump(tester, macros: (protein: 96.4, carbs: 182, fat: 7.5));
      expect(find.text('Protein 96 g'), findsOneWidget);
      expect(find.text('Carbs 182 g'), findsOneWidget);
      expect(find.text('Fat 7.5 g'), findsOneWidget);
      // Under the title, above the first meal.
      final macros = tester.getTopLeft(
        find.byKey(const Key('foodTodayMacros')),
      );
      expect(
        macros.dy,
        greaterThan(tester.getTopLeft(find.text('Food today')).dy),
      );
      expect(
        macros.dy,
        lessThan(tester.getTopLeft(find.text('8:10 AM · Described')).dy),
      );
      Color swatch(String key) {
        final box = tester.widget<DecoratedBox>(
          find
              .descendant(
                of: find.byKey(Key(key)),
                matching: find.byType(DecoratedBox),
              )
              .last,
        );
        return (box.decoration as BoxDecoration).color!;
      }

      expect(swatch('foodMacroProtein'), SteadyColors.protein);
      expect(swatch('foodMacroCarbs'), SteadyColors.carbs);
      expect(swatch('foodMacroFat'), SteadyColors.fat);
      expect(
        find.bySemanticsLabel(
          'Eaten today: Protein 96 g, Carbs 182 g, Fat 7.5 g',
        ),
        findsOneWidget,
      );
      for (final word in ['left', 'remaining', 'goal', 'target']) {
        expect(find.textContaining(word), findsNothing);
      }
    });

    testWidgets('only the ones the day has', (tester) async {
      await pump(tester, macros: (protein: 30, carbs: null, fat: null));
      expect(find.text('Protein 30 g'), findsOneWidget);
      expect(find.byKey(const Key('foodMacroCarbs')), findsNothing);
      expect(find.byKey(const Key('foodMacroFat')), findsNothing);
    });

    testWidgets('none, or not read yet: no chips', (tester) async {
      await pump(tester, macros: (protein: null, carbs: null, fat: null));
      expect(find.byKey(const Key('foodTodayMacros')), findsNothing);
      await pump(tester);
      expect(find.byKey(const Key('foodTodayMacros')), findsNothing);
    });

    testWidgets('compact (Cal AI) with no button: the card shows for the '
        "day's macros alone, with its title and note", (tester) async {
      await pump(
        tester,
        compact: true,
        withButton: false,
        macros: (protein: 40, carbs: 120, fat: 30),
      );
      expect(find.byKey(const Key('foodTodayCard')), findsOneWidget);
      expect(find.text('Food today'), findsOneWidget);
      expect(find.text('Carbs 120 g'), findsOneWidget);
      expect(find.byKey(const Key('foodTodayCalAiNote')), findsOneWidget);
    });
  });

  testWidgets('nothing where food logging is not bound', (tester) async {
    fakes.supported = false;
    await pump(tester, macros: (protein: 30, carbs: 40, fat: 10));
    expect(find.byKey(const Key('foodTodayCard')), findsNothing);
  });

  test('foodMealsOf groups by meal, ordered by time', () {
    FoodEntry entry(String id, String meal, int hour) => FoodEntry(
      entryId: id,
      mealId: meal,
      kcal: 100,
      loggedAt: DateTime(2026, 12, 9, hour),
    );
    final meals = foodMealsOf([
      entry('a', 'lunch', 12),
      entry('b', 'breakfast', 8),
      entry('c', 'lunch', 12),
    ]);
    expect(meals.map((m) => m.mealId), ['breakfast', 'lunch']);
    expect(meals.last.items.map((e) => e.entryId), ['a', 'c']);
  });
}
