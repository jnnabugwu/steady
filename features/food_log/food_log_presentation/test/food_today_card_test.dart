import 'dart:async';

import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_domain/testing.dart';
import 'package:food_log_presentation/food_log_presentation.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

import 'helpers.dart';

void main() {
  late FoodFakes fakes;
  late int logFood;
  late List<String> opened;
  late List<String> reviews;
  late List<String> byHand;
  late int unlocks;
  late List<FoodEstimateUnavailableFailure> unlockedFor;
  late bool unlockAnswer;

  setUp(() {
    fakes = FoodFakes()..log.access = FoodWriteAccess.allowed;
    logFood = 0;
    opened = [];
    reviews = [];
    byHand = [];
    unlocks = 0;
    unlockedFor = [];
    unlockAnswer = true;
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
            onReviewRequested: reviews.add,
            onAddByHandRequested: byHand.add,
            onUnlockRequested: (failure) async {
              unlocks++;
              unlockedFor.add(failure);
              return unlockAnswer;
            },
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
    expect(find.text('8:10 AM'), findsOneWidget);
    expect(find.text('10:00 AM'), findsOneWidget);
    expect(find.text('11:40 AM'), findsOneWidget);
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
    expect(find.text('Tap + to log a meal.'), findsOneWidget);
  });

  testWidgets('compact (Cal AI): a Log food row, never telling them not to '
      'log here', (tester) async {
    await pump(tester, compact: true);
    expect(find.text('Food today'), findsNothing);
    expect(find.byKey(const Key('foodTodayLogFood')), findsOneWidget);
    expect(find.textContaining('Cal AI'), findsNothing);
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
      FoodTodayCard(
        day: testNow,
        onEntrySelected: (_) {},
        onReviewRequested: (_) {},
        onAddByHandRequested: (_) {},
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(SteadyProgressBar), findsOneWidget);
    expect(find.byType(SteadySkeleton), findsWidgets);
    read.complete(const Ok([]));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('foodTodayEmpty')), findsOneWidget);
  });

  group('meals waiting for their estimate (#231)', () {
    /// A meal described at [at], waiting; with [estimate] when it's back.
    Future<String> waiting(
      WidgetTester tester, {
      DateTime? at,
      FoodEstimate? estimate,
    }) async {
      late String id;
      await tester.runAsync(() async {
        final repo = InMemoryPendingEstimateRepository(
          clock: () => at ?? testNow,
        );
        final meal = await repo.start(
          kind: FoodEstimateKind.described,
          locale: 'en-US',
          text: 'lunch',
        );
        var stored = (meal as Ok<PendingEstimate>).value;
        if (estimate != null) {
          stored = (await repo.markReady(
            stored.id,
            estimate,
          ) as Ok<PendingEstimate>).value;
        }
        // Each repository here counts its ids from one.
        stored = stored.copyWith(
          id: '${stored.id}${fakes.pending.stored.length}',
        );
        id = stored.id;
        fakes.pending.stored = [...fakes.pending.stored, stored];
      });
      return id;
    }

    ProviderContainer containerOf(WidgetTester tester) =>
        ProviderScope.containerOf(tester.element(find.byType(FoodTodayCard)));

    testWidgets('estimating: the bar over a skeleton, in time order with '
        'the saved meals', (tester) async {
      await saveMeals();
      final id = await waiting(tester, at: DateTime(2026, 12, 9, 9));
      await pump(tester);
      await tester.pump(const Duration(milliseconds: 400));
      final row = find.byKey(Key('foodTodayPending-$id'));
      expect(row, findsOneWidget);
      expect(find.text('9:00 AM'), findsOneWidget);
      expect(
        find.descendant(of: row, matching: find.byType(SteadyProgressBar)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: row, matching: find.byType(SteadySkeleton)),
        findsWidgets,
      );
      final times = [
        for (final text in ['8:10 AM', '9:00 AM', '10:00 AM'])
          tester.getTopLeft(find.textContaining(text)).dy,
      ];
      expect(times, orderedEquals([...times]..sort()));
    });

    group('Charles (#519)', () {
      const soup = FoodEstimate(
        items: [
          EstimatedItem(
            name: 'Soup',
            kcal: 300,
            confidence: EstimateConfidence.high,
          ),
        ],
      );
      final charles = find.byType(ThinkingCharles);
      bool thinks(WidgetTester tester) =>
          tester.widget<ThinkingCharles>(charles).thinking;

      testWidgets('thinks beside the first meal being estimated only, with '
          'the bar still there', (tester) async {
        final semantics = tester.ensureSemantics();
        final first = await waiting(tester, at: DateTime(2026, 12, 9, 9));
        await waiting(tester, at: DateTime(2026, 12, 9, 10));
        await pump(tester);
        await tester.pump(const Duration(milliseconds: 400));
        final row = find.byKey(Key('foodTodayPending-$first'));
        expect(charles, findsOneWidget);
        expect(thinks(tester), isTrue);
        expect(find.descendant(of: row, matching: charles), findsOneWidget);
        final bar = find.descendant(
          of: row,
          matching: find.byType(SteadyProgressBar),
        );
        // Beside it, bubble and all.
        expect(
          tester.getRect(charles).right +
              ThinkingCharles.bubbleOverhang(tester.getSize(charles).height),
          lessThan(tester.getRect(bar).left),
        );
        expect(find.bySemanticsLabel(RegExp('tortoise')), findsNothing);
        semantics.dispose();
      });

      testWidgets('is calm once the estimate is ready', (tester) async {
        await waiting(tester, estimate: soup);
        await pump(tester);
        expect(charles, findsOneWidget);
        expect(thinks(tester), isFalse);
      });

      testWidgets('is calm when it fails', (tester) async {
        fakes.estimator.results.add(const Err(FoodEstimateOfflineFailure()));
        await pump(tester);
        final container = containerOf(tester);
        await tester.runAsync(() async {
          final pending = container.read(pendingMealsProvider.notifier);
          await pending.estimateMealInBackground(
            kind: FoodEstimateKind.described,
            locale: 'en-US',
            text: 'soup',
          );
          await pending.settled;
        });
        await tester.pumpAndSettle();
        expect(charles, findsOneWidget);
        expect(thinks(tester), isFalse);
      });

      testWidgets('goes to the one still being estimated, past one that is '
          'ready', (tester) async {
        await waiting(tester, at: DateTime(2026, 12, 9, 9), estimate: soup);
        final second = await waiting(tester, at: DateTime(2026, 12, 9, 10));
        await pump(tester);
        await tester.pump(const Duration(milliseconds: 400));
        expect(charles, findsOneWidget);
        expect(thinks(tester), isTrue);
        expect(
          find.descendant(
            of: find.byKey(Key('foodTodayPending-$second')),
            matching: charles,
          ),
          findsOneWidget,
        );
      });

      testWidgets('is not there with nothing waiting', (tester) async {
        await saveMeals();
        await pump(tester);
        expect(charles, findsNothing);
      });
    });

    testWidgets('ready: about its calories, not counted until checked; '
        'Review opens it', (tester) async {
      final id = await waiting(
        tester,
        estimate: const FoodEstimate(
          items: [
            EstimatedItem(
              name: 'Burrito bowl',
              kcal: 640,
              confidence: EstimateConfidence.medium,
            ),
          ],
        ),
      );
      await pump(tester);
      expect(find.text('Burrito bowl'), findsOneWidget);
      expect(find.text('About 640 cal. Counts once you check it.'), findsOne);
      expect(find.byKey(const Key('foodTodayEmpty')), findsNothing);
      await tapKey(tester, 'foodTodayPendingReview-$id');
      expect(reviews, [id]);
    });

    testWidgets('nothing found: says so, with Add by hand and Discard', (
      tester,
    ) async {
      final id = await waiting(tester, estimate: FoodEstimate.nothingToLog);
      await pump(tester);
      expect(
        find.text('No food in that one. Add it by hand, or discard it.'),
        findsOneWidget,
      );
      await tapKey(tester, 'foodTodayPendingByHand-$id');
      expect(byHand, [id]);
      await tapKey(tester, 'foodTodayPendingDiscard-$id');
      await tester.pumpAndSettle();
      expect(find.byKey(Key('foodTodayPending-$id')), findsNothing);
      expect(fakes.pending.stored, isEmpty);
    });

    testWidgets('failed: why, then Try again sends the same meal', (
      tester,
    ) async {
      fakes.estimator.results
        ..add(const Err(FoodEstimateOfflineFailure()))
        ..add(
          const Ok(
            FoodEstimate(
              items: [
                EstimatedItem(
                  name: 'Soup',
                  kcal: 300,
                  confidence: EstimateConfidence.high,
                ),
              ],
            ),
          ),
        );
      await pump(tester);
      final container = containerOf(tester);
      late String id;
      await tester.runAsync(() async {
        final started = await container
            .read(pendingMealsProvider.notifier)
            .estimateMealInBackground(
              kind: FoodEstimateKind.described,
              locale: 'en-US',
              text: 'soup',
            );
        id = (started as Ok<PendingEstimate>).value.id;
        await container.read(pendingMealsProvider.notifier).settled;
      });
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Couldn’t reach Steady just now. Try again, or add it by hand.',
        ),
        findsOneWidget,
      );
      await tapKey(tester, 'foodTodayPendingRetry-$id');
      await tester.runAsync(
        () => container.read(pendingMealsProvider.notifier).settled,
      );
      await tester.pumpAndSettle();
      expect(unlocks, 0);
      expect(fakes.estimator.sent.map((r) => r.requestId), [id, id]);
      expect(find.text('About 300 cal. Counts once you check it.'), findsOne);
    });

    testWidgets('refused for no subscription: Try again unlocks first; '
        '"Not now" sends nothing', (tester) async {
      fakes.estimator.results.add(
        const Err(FoodEstimateNotSubscribedFailure()),
      );
      unlockAnswer = false;
      await pump(tester);
      final container = containerOf(tester);
      late String id;
      await tester.runAsync(() async {
        final started = await container
            .read(pendingMealsProvider.notifier)
            .estimateMealInBackground(
              kind: FoodEstimateKind.described,
              locale: 'en-US',
              text: 'soup',
            );
        id = (started as Ok<PendingEstimate>).value.id;
        await container.read(pendingMealsProvider.notifier).settled;
      });
      await tester.pumpAndSettle();
      expect(find.textContaining('part of Steady’s subscription'), findsOne);
      await tapKey(tester, 'foodTodayPendingRetry-$id');
      await tester.pumpAndSettle();
      expect(unlocks, 1);
      // The app reads the subscription again for this one (the proxy knew
      // first), so it's told which refusal it was.
      expect(unlockedFor.single, isA<FoodEstimateNotSubscribedFailure>());
      expect(fakes.estimator.sent, hasLength(1));
    });

    testWidgets('a meal from before midnight still waits on today’s card, '
        'with its day', (tester) async {
      final id = await waiting(
        tester,
        at: DateTime(2026, 12, 8, 23, 30),
        estimate: const FoodEstimate(
          items: [
            EstimatedItem(
              name: 'Noodles',
              kcal: 450,
              confidence: EstimateConfidence.medium,
            ),
          ],
        ),
      );
      await pump(tester);
      expect(find.byKey(Key('foodTodayPending-$id')), findsOneWidget);
      expect(find.text('Yesterday, 11:30 PM'), findsOneWidget);
    });

    testWidgets('waiting meals that can’t be read: the card says so', (
      tester,
    ) async {
      fakes.pending.failure = const PendingEstimateStorageFailure('disk');
      await pump(tester, compact: true, withButton: false);
      expect(find.byKey(const Key('foodTodayPendingError')), findsOneWidget);
      expect(find.text(FoodLogCopy.cantReadWaiting), findsOneWidget);
    });

    testWidgets('compact (Cal AI) with only a waiting meal still shows it', (
      tester,
    ) async {
      final id = await waiting(tester);
      await pump(tester, compact: true, withButton: false);
      expect(find.byKey(const Key('foodTodayCard')), findsOneWidget);
      expect(find.byKey(Key('foodTodayPending-$id')), findsOneWidget);
    });
  });

  group("the day's macros (#232)", () {
    testWidgets('under the title, each labelled; never a '
        'target or what is left', (tester) async {
      await saveMeals();
      await pump(tester, macros: (protein: 96.4, carbs: 182, fat: 7.5));
      expect(find.text('Protein 96 g, Carbs 182 g, Fat 7.5 g'), findsOneWidget);
      // Under the title, above the first meal.
      final macros = tester.getTopLeft(
        find.byKey(const Key('foodTodayMacros')),
      );
      expect(
        macros.dy,
        greaterThan(tester.getTopLeft(find.text('Food today')).dy),
      );
      expect(macros.dy, lessThan(tester.getTopLeft(find.text('8:10 AM')).dy));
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
      expect(find.textContaining('Carbs 120 g'), findsOneWidget);
      expect(find.textContaining('Cal AI'), findsNothing);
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

  group('a meal logged from a saved meal (#369)', () {
    testWidgets('is titled with the meal name, its time underneath', (
      tester,
    ) async {
      await fakes.log.saveMeal(
        const [
          FoodItemDraft(name: 'Rice', kcal: 200),
          FoodItemDraft(name: 'Grilled chicken', kcal: 280),
        ],
        eatenAt: DateTime(2026, 12, 9, 8, 10),
        mealName: 'Post-gym bowl',
        mealTemplateId: 'meal-7',
      );
      await pump(tester);
      expect(find.text('Post-gym bowl'), findsOneWidget);
      expect(find.text('480'), findsOneWidget);
      final caption = tester.widget<Text>(
        find.byWidgetPredicate(
          (w) => w.key.toString().contains('foodTodayMealCaption-'),
        ),
      );
      expect(caption.data, '8:10 AM');
    });

    testWidgets('food from no meal keeps its time and how it was logged', (
      tester,
    ) async {
      await saveMeals();
      await pump(tester);
      expect(
        find.byWidgetPredicate(
          (w) => w.key.toString().contains('foodTodayMealTitle-'),
        ),
        findsNothing,
      );
    });
  });
}
