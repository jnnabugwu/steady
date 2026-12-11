import 'dart:async';

import 'package:failures/failures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_presentation/food_log_presentation.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:speech_domain/speech_domain.dart';
import 'package:speech_domain/testing.dart';
import 'package:ui_kit/ui_kit.dart';

import 'helpers.dart';

void main() {
  late FoodFakes fakes;
  late int unlocks;
  late bool unlockAnswer;
  late int subscribes;
  late int saved;
  late int closed;
  late int settings;
  late int writeAsks;

  setUp(() {
    fakes = FoodFakes();
    unlocks = 0;
    unlockAnswer = true;
    subscribes = 0;
    saved = 0;
    closed = 0;
    settings = 0;
    writeAsks = 0;
  });

  Future<void> pump(
    WidgetTester tester, {
    FoodLogStart start = FoodLogStart.describe,
    bool needsSubscription = false,
    bool reduceMotion = false,
  }) => pumpFood(
    tester,
    fakes,
    FoodLogModule(
      start: start,
      needsSubscription: needsSubscription,
      onUnlockRequested: () async {
        unlocks++;
        return unlockAnswer;
      },
      onSubscribeRequested: () async {
        subscribes++;
        return true;
      },
      onHealthWriteRequested: () async {
        writeAsks++;
        await fakes.log.requestWriteAccess();
        return await fakes.log.writeAccess();
      },
      onOpenSettings: () => settings++,
      onSaved: () => saved++,
      onClosed: () => closed++,
    ),
    reduceMotion: reduceMotion,
  );

  Future<void> describe(WidgetTester tester, String words) async {
    await tester.enterText(find.byKey(const Key('foodLogWords')), words);
    await tester.pump();
  }

  Future<void> estimate(WidgetTester tester) async {
    await tapKey(tester, 'foodLogEstimate');
    await tester.pumpAndSettle();
  }

  group('describe', () {
    testWidgets('subscribed: Estimate has no badge; it needs words', (
      tester,
    ) async {
      await pump(tester);
      expect(find.text('What did you eat?'), findsOneWidget);
      expect(find.byType(PaidBadge), findsNothing);
      expect(find.byKey(const Key('foodLogEstimateIsPaid')), findsNothing);
      expect(isEnabled(tester, 'foodLogEstimate'), isFalse);
      await describe(tester, 'two eggs');
      expect(isEnabled(tester, 'foodLogEstimate'), isTrue);
    });

    testWidgets('not subscribed: the badge and the line say it is paid', (
      tester,
    ) async {
      await pump(tester, needsSubscription: true);
      expect(find.byType(PaidBadge), findsOneWidget);
      expect(
        find.text(
          'Steady estimates the meal for you. Part of the subscription.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('Estimate asks to unlock first; "Not now" sends nothing', (
      tester,
    ) async {
      unlockAnswer = false;
      await pump(tester, needsSubscription: true);
      await describe(tester, 'two eggs');
      await estimate(tester);
      expect(unlocks, 1);
      expect(fakes.estimator.sent, isEmpty);
      expect(find.byKey(const Key('foodLogDescribe')), findsOneWidget);
    });

    testWidgets('the Cal AI note only when asked for', (tester) async {
      await pump(tester);
      expect(find.byKey(const Key('foodLogCalAiNote')), findsNothing);
      await pumpFood(
        tester,
        fakes,
        FoodLogModule(
          calAiNote: true,
          onUnlockRequested: () async => true,
          onSubscribeRequested: () async => true,
          onHealthWriteRequested: () async => const Ok(FoodWriteAccess.allowed),
          onOpenSettings: () {},
          onSaved: () {},
          onClosed: () {},
        ),
      );
      expect(
        find.text('Already in Cal AI? No need to log it here too.'),
        findsOneWidget,
      );
    });

    testWidgets('no mic without speech-to-text', (tester) async {
      await pump(tester);
      expect(find.byKey(const Key('mealDictation')), findsNothing);
    });

    testWidgets('Add by hand instead opens the form; Back returns', (
      tester,
    ) async {
      await pump(tester);
      await describe(tester, 'soup');
      await tapKey(tester, 'foodLogByHandInstead');
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('foodLogByHand')), findsOneWidget);
      expect(find.text('Add by hand'), findsOneWidget);
      await tapKey(tester, 'foodLogBack');
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('foodLogDescribe')), findsOneWidget);
      expect(find.text('soup'), findsOneWidget);
    });

    testWidgets('✕ closes', (tester) async {
      await pump(tester);
      await tapKey(tester, 'foodLogClose');
      expect(closed, 1);
    });
  });

  group('speech', () {
    late FakeSpeechRecognizer speech;

    setUp(() {
      speech = FakeSpeechRecognizer();
      fakes.speech = speech;
    });

    testWidgets('the first tap explains the voice stays on the iPhone, '
        'then listens and fills the box', (tester) async {
      speech.permissionStatus = SpeechPermission.notDetermined;
      await pump(tester);
      await tester.pumpAndSettle();
      expect(find.text('Tap to speak'), findsOneWidget);

      await tapKey(tester, 'mealDictationMic');
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('mealDictationExplainer')), findsOneWidget);
      expect(speech.sessions, isEmpty);

      await tapKey(tester, 'mealDictationContinue');
      await tester.pumpAndSettle();
      expect(find.text('Listening… tap to stop'), findsOneWidget);
      expect(isEnabled(tester, 'foodLogEstimate'), isFalse);

      speech.lastSession!.emit(const SpeechEvent.transcript('two eggs'));
      await tester.pump();
      speech.lastSession!.emit(
        const SpeechEvent.finished(
          'two eggs and toast',
          SpeechStopReason.silence,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('two eggs and toast'), findsOneWidget);
      expect(find.text('Tap to speak'), findsOneWidget);

      await estimate(tester);
      await tapKey(tester, 'foodLogSave');
      await tester.pumpAndSettle();
      expect(fakes.analytics.events.single.properties['method'], 'voice');
    });

    testWidgets('microphone turned off: says where, and typing works', (
      tester,
    ) async {
      speech.permissionStatus = SpeechPermission.microphoneDenied;
      await pump(tester);
      await tester.pumpAndSettle();
      await tapKey(tester, 'mealDictationMic');
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Privacy & Security → Microphone'),
        findsOneWidget,
      );
      expect(speech.sessions, isEmpty);
    });

    testWidgets('hidden where on-device recognition is unavailable', (
      tester,
    ) async {
      speech.available = false;
      await pump(tester);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('mealDictation')), findsNothing);
    });
  });

  group('estimating', () {
    testWidgets('shows the calm tortoise, the bar and a skeleton, with '
        'reduced motion too; Cancel keeps the words', (tester) async {
      final gate = Completer<Result<FoodEstimate>>();
      fakes.estimatorOverride = _HeldEstimator(gate.future, fakes.estimator);
      await pump(tester, reduceMotion: true);
      await describe(tester, 'eggs');
      await tapKey(tester, 'foodLogEstimate');
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('foodLogEstimating')), findsOneWidget);
      expect(find.byType(SteadyTortoise), findsOneWidget);
      expect(find.text('Estimating your meal…'), findsOneWidget);
      expect(find.byType(SteadyStagedProgressBar), findsOneWidget);
      expect(find.byType(SteadySkeleton), findsWidgets);
      // The tortoise never moves here: no stone drops, reduced motion or
      // not. (The bar keeps easing by design; only the skeleton stills.)
      expect(
        tester
            .widget<SteadyTortoise>(find.byType(SteadyTortoise))
            .animateStones,
        isFalse,
      );
      await tester.pump(const Duration(seconds: 1));

      await tapKey(tester, 'foodLogCancel');
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('foodLogDescribe')), findsOneWidget);
      expect(find.text('eggs'), findsOneWidget);
      gate.complete(const Ok(FoodEstimate(items: [])));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('foodLogDescribe')), findsOneWidget);
    });
  });

  group('review', () {
    setUp(() {
      fakes.estimator.fallback = const Ok(
        FoodEstimate(
          items: [
            EstimatedItem(
              name: 'Scrambled eggs',
              amount: '2 large',
              kcal: 180,
              proteinGrams: 12,
              carbsGrams: 2,
              fatGrams: 14,
              confidence: EstimateConfidence.high,
            ),
            EstimatedItem(
              name: 'Latte',
              amount: '12 oz',
              kcal: 190,
              confidence: EstimateConfidence.low,
            ),
            EstimatedItem(
              name: 'Water',
              kcal: 0,
              confidence: EstimateConfidence.high,
            ),
          ],
        ),
      );
    });

    testWidgets('every number is "about"; a guess says so, muted; 0 kcal '
        'is not saved; the total counts what is', (tester) async {
      await pump(tester);
      await describe(tester, 'eggs, a latte and water');
      await estimate(tester);

      expect(find.text('Review'), findsOneWidget);
      expect(find.text('about 180'), findsOneWidget);
      expect(find.text('about 190'), findsOneWidget);
      final guess = tester.widget<Text>(
        find.byKey(const Key('foodLogItemRoughGuess1')),
      );
      expect(guess.data, 'rough guess');
      expect(guess.style?.color, SteadyColors.textMuted);
      expect(find.byKey(const Key('foodLogItemRoughGuess0')), findsNothing);
      expect(find.text('No calories, so it isn’t saved.'), findsOneWidget);
      expect(find.text('About 370 cal'), findsOneWidget);
      expect(find.text('Protein 12 g'), findsOneWidget);
      expect(
        find.text('Estimates can be off. Change any number before you save.'),
        findsOneWidget,
      );
      expect(find.textContaining('remaining'), findsNothing);
      expect(find.textContaining('left'), findsNothing);
    });

    testWidgets('✎ changes an item: its number is no longer "about"', (
      tester,
    ) async {
      await pump(tester);
      await describe(tester, 'meal');
      await estimate(tester);
      await tapKey(tester, 'foodLogItemEdit1');
      await tester.enterText(find.byKey(const Key('foodItemKcal')), '150');
      await tester.pump();
      await tapKey(tester, 'foodLogItemDone');
      await tester.pumpAndSettle();
      expect(find.text('150'), findsOneWidget);
      expect(find.byKey(const Key('foodLogItemRoughGuess1')), findsNothing);
      expect(find.text('About 330 cal'), findsOneWidget);
    });

    testWidgets('swipe left removes an item', (tester) async {
      await pump(tester);
      await describe(tester, 'meal');
      await estimate(tester);
      await tester.drag(
        find.byKey(const Key('foodLogItem0')),
        const Offset(-500, 0),
      );
      await tester.pumpAndSettle();
      expect(find.text('Scrambled eggs'), findsNothing);
      expect(find.text('About 190 cal'), findsOneWidget);
    });

    testWidgets('Add an item adds one typed by hand', (tester) async {
      await pump(tester);
      await describe(tester, 'meal');
      await estimate(tester);
      await tapKey(tester, 'foodLogAddItem');
      await tester.enterText(find.byKey(const Key('foodItemName')), 'Toast');
      await tester.enterText(find.byKey(const Key('foodItemKcal')), '120');
      await tester.pump();
      await tapKey(tester, 'foodLogItemDone');
      await tester.pumpAndSettle();
      expect(find.text('Toast'), findsOneWidget);
      expect(find.text('About 490 cal'), findsOneWidget);
    });

    testWidgets('Save asks for Health the first time, saves what has '
        'calories, and calls onSaved', (tester) async {
      await pump(tester);
      await describe(tester, 'meal');
      await estimate(tester);
      await tapKey(tester, 'foodLogSave');
      await tester.pumpAndSettle();
      expect(writeAsks, 1);
      expect(fakes.log.requestWriteAccessCalls, 1);
      expect(fakes.log.entries.values.map((e) => e.name), [
        'Scrambled eggs',
        'Latte',
      ]);
      expect(saved, 1);
    });

    testWidgets('Health write turned off: says where, with Open Settings', (
      tester,
    ) async {
      fakes.log.allowWhenAsked = false;
      await pump(tester);
      await describe(tester, 'meal');
      await estimate(tester);
      await tapKey(tester, 'foodLogSave');
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Steady can’t save to Apple Health. Turn on Steady in Settings → '
          'Health → Data Access & Devices.',
        ),
        findsOneWidget,
      );
      await tapKey(tester, 'foodLogOpenSettings');
      expect(settings, 1);
      expect(saved, 0);
      expect(fakes.log.entries, isEmpty);
    });

    testWidgets('Back returns to the words, which are kept', (tester) async {
      await pump(tester);
      await describe(tester, 'meal');
      await estimate(tester);
      await tapKey(tester, 'foodLogBack');
      await tester.pumpAndSettle();
      expect(find.text('meal'), findsOneWidget);
    });

    group('the Save switch (#237)', () {
      testWidgets('off by default: nothing is kept', (tester) async {
        await pump(tester);
        await describe(tester, 'meal');
        await estimate(tester);
        expect(find.byKey(const Key('foodLogSaveFoodName')), findsNothing);
        await tapKey(tester, 'foodLogSave');
        await tester.pumpAndSettle();
        expect(saved, 1);
        expect(fakes.saved.foods, isEmpty);
      });

      testWidgets('on: the meal is kept as one saved food, under the name '
          'given, once it is in Health', (tester) async {
        await pump(tester);
        await describe(tester, 'meal');
        await estimate(tester);
        await tapKey(tester, 'foodLogSaveFood');
        await tester.pumpAndSettle();
        final name = tester.widget<TextField>(
          find.byKey(const Key('foodLogSaveFoodName')),
        );
        // Water has no calories, so it isn't saved, or named.
        expect(name.controller?.text, 'Scrambled eggs, Latte');
        await tester.enterText(
          find.byKey(const Key('foodLogSaveFoodName')),
          'My breakfast',
        );
        await tester.pump();
        await tapKey(tester, 'foodLogSave');
        await tester.pumpAndSettle();

        expect(fakes.log.entries, hasLength(2));
        final food = fakes.saved.foods.values.single;
        expect(food.name, 'My breakfast');
        expect(food.kcal, 370);
        expect(food.proteinGrams, 12);
        expect(food.carbsGrams, 2);
        expect(food.fatGrams, 14);
        expect(food.amount, isNull);
        expect(food.estimated, isTrue);
        expect(saved, 1);
      });

      testWidgets('on with a blank name holds the save', (tester) async {
        await pump(tester);
        await describe(tester, 'meal');
        await estimate(tester);
        await tapKey(tester, 'foodLogSaveFood');
        await tester.enterText(
          find.byKey(const Key('foodLogSaveFoodName')),
          '  ',
        );
        await tester.pump();
        expect(find.text('Give it a name to save it.'), findsOneWidget);
        expect(isEnabled(tester, 'foodLogSave'), isFalse);
      });

      testWidgets('a meal too big for one entry cannot be saved as one food', (
        tester,
      ) async {
        fakes.estimator.fallback = const Ok(
          FoodEstimate(
            items: [
              EstimatedItem(
                name: 'Pizza',
                kcal: 3000,
                confidence: EstimateConfidence.high,
              ),
              EstimatedItem(
                name: 'Cake',
                kcal: 2500,
                confidence: EstimateConfidence.high,
              ),
            ],
          ),
        );
        await pump(tester);
        await describe(tester, 'party');
        await estimate(tester);
        expect(
          find.byKey(const Key('foodLogSaveFoodUnavailable')),
          findsOneWidget,
        );
        await tapKey(tester, 'foodLogSaveFood');
        expect(find.byKey(const Key('foodLogSaveFoodName')), findsNothing);
      });

      testWidgets('an amount too long for a saved food: the switch says '
          'so, and the meal still logs', (tester) async {
        fakes.estimator.fallback = Ok(
          FoodEstimate(
            items: [
              EstimatedItem(
                name: 'Stew',
                amount: 'a' * 61,
                kcal: 400,
                confidence: EstimateConfidence.high,
              ),
            ],
          ),
        );
        await pump(tester);
        await describe(tester, 'stew');
        await estimate(tester);
        expect(find.text(FoodLogCopy.amountTooLongToSave), findsOneWidget);
        await tapKey(tester, 'foodLogSaveFood');
        expect(find.byKey(const Key('foodLogSaveFoodName')), findsNothing);
        await tapKey(tester, 'foodLogSave');
        await tester.pumpAndSettle();
        expect(fakes.log.entries, hasLength(1));
        expect(fakes.saved.foods, isEmpty);
      });

      testWidgets('switched on, then every item removed and one added back: '
          'the switch is off again and nothing is kept', (tester) async {
        await pump(tester);
        await describe(tester, 'meal');
        await estimate(tester);
        await tapKey(tester, 'foodLogSaveFood');
        expect(find.byKey(const Key('foodLogSaveFoodName')), findsOneWidget);
        for (var i = 0; i < 2; i++) {
          await tester.drag(
            find.byKey(const Key('foodLogItem0')),
            const Offset(-500, 0),
          );
          await tester.pumpAndSettle();
        }
        expect(find.byKey(const Key('foodLogSaveFood')), findsNothing);
        await tapKey(tester, 'foodLogAddItem');
        await tester.enterText(find.byKey(const Key('foodItemName')), 'Toast');
        await tester.enterText(find.byKey(const Key('foodItemKcal')), '120');
        await tester.pump();
        await tapKey(tester, 'foodLogItemDone');
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('foodLogSaveFoodName')), findsNothing);
        await tapKey(tester, 'foodLogSave');
        await tester.pumpAndSettle();
        expect(fakes.log.entries.values.map((e) => e.name), contains('Toast'));
        expect(fakes.saved.foods, isEmpty);
      });

      testWidgets('a saved food that cannot be kept still logs the meal', (
        tester,
      ) async {
        fakes.saved.failure = const SavedFoodStorageFailure('disk full');
        final reported = <FlutterErrorDetails>[];
        final previous = FlutterError.onError;
        FlutterError.onError = reported.add;
        addTearDown(() => FlutterError.onError = previous);
        await pump(tester);
        await describe(tester, 'meal');
        await estimate(tester);
        await tapKey(tester, 'foodLogSaveFood');
        await tapKey(tester, 'foodLogSave');
        await tester.pumpAndSettle();
        expect(fakes.log.entries, hasLength(2));
        expect(saved, 1);
        expect(reported.single.exception, isA<SavedFoodStorageFailure>());
      });
    });
  });

  group('when it does not work', () {
    Future<void> failWith(
      WidgetTester tester,
      Result<FoodEstimate> answer,
    ) async {
      fakes.estimator.results.add(answer);
      await pump(tester);
      await describe(tester, 'meal');
      await estimate(tester);
    }

    testWidgets('not food: Edit and Add by hand', (tester) async {
      await failWith(tester, const Ok(FoodEstimate.nothingToLog));
      expect(find.textContaining('doesn’t read like a meal'), findsOneWidget);
      expect(find.byKey(const Key('foodLogProblemEdit')), findsOneWidget);
      expect(find.byKey(const Key('foodLogProblemByHand')), findsOneWidget);
    });

    testWidgets('a refusal shows the not-food card', (tester) async {
      await failWith(tester, const Err(FoodEstimateRefusalFailure()));
      expect(find.textContaining('doesn’t read like a meal'), findsOneWidget);
    });

    testWidgets('offline: Try again sends the same meal', (tester) async {
      await failWith(tester, const Err(FoodEstimateOfflineFailure()));
      expect(find.textContaining('Couldn’t reach Steady'), findsOneWidget);
      await tapKey(tester, 'foodLogProblemRetry');
      await tester.pumpAndSettle();
      expect(fakes.estimator.sent, hasLength(2));
      expect(
        fakes.estimator.sent[0].requestId,
        fakes.estimator.sent[1].requestId,
      );
      expect(find.text('Review'), findsOneWidget);
    });

    testWidgets('limit reached: the decided copy, and Add by hand', (
      tester,
    ) async {
      await failWith(
        tester,
        Err(
          FoodEstimateRateLimitedFailure(
            limit: FoodEstimateLimit.described,
            resetsAt: DateTime(2026, 12, 9, 19),
          ),
        ),
      );
      expect(
        find.text(
          "You've used today's 15 described meals. You can describe one "
          'again after 7:00 PM. Adding by hand still works.',
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('foodLogProblemRetry')), findsNothing);
      await tapKey(tester, 'foodLogProblemByHand');
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('foodLogByHand')), findsOneWidget);
    });

    testWidgets('not subscribed: See plans, then the estimate runs again', (
      tester,
    ) async {
      await failWith(tester, const Err(FoodEstimateNotSubscribedFailure()));
      expect(find.textContaining('part of Steady’s subscription'), findsOne);
      await tapKey(tester, 'foodLogProblemSeePlans');
      await tester.pumpAndSettle();
      expect(subscribes, 1);
      expect(find.text('Review'), findsOneWidget);
    });
  });

  group('add by hand', () {
    testWidgets('opened at Add by hand: calories are needed, the rest '
        'optional; Save writes it, free', (tester) async {
      await pump(tester, start: FoodLogStart.byHand);
      await tester.pumpAndSettle();
      expect(find.text('Add by hand'), findsOneWidget);
      expect(find.text('What was it? (optional)'), findsOneWidget);
      expect(isEnabled(tester, 'foodLogSave'), isFalse);

      await tester.enterText(find.byKey(const Key('foodItemKcal')), '190');
      await tester.pump();
      expect(isEnabled(tester, 'foodLogSave'), isTrue);
      await tester.enterText(
        find.byKey(const Key('foodItemName')),
        'Granola bar',
      );
      await tester.pump();
      await tapKey(tester, 'foodLogSave');
      await tester.pumpAndSettle();
      final entry = fakes.log.entries.values.single;
      expect(entry.name, 'Granola bar');
      expect(entry.kcal, 190);
      expect(entry.estimated, isFalse);
      expect(fakes.estimator.sent, isEmpty);
      expect(unlocks, 0);
      expect(saved, 1);
    });

    testWidgets('the Save switch keeps it, named as typed', (tester) async {
      await pump(tester, start: FoodLogStart.byHand);
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('foodItemKcal')), '190');
      await tester.enterText(find.byKey(const Key('foodItemName')), 'Bar');
      await tester.pump();
      await tapKey(tester, 'foodLogSaveFood');
      await tester.pumpAndSettle();
      // The name follows the form until one is typed here.
      await tester.enterText(
        find.byKey(const Key('foodItemName')),
        'Granola bar',
      );
      await tester.pump();
      await tester.pump();
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('foodLogSaveFoodName')))
            .controller
            ?.text,
        'Granola bar',
      );
      await tapKey(tester, 'foodLogSave');
      await tester.pumpAndSettle();
      final food = fakes.saved.foods.values.single;
      expect(
        (food.name, food.kcal, food.estimated),
        ('Granola bar', 190, false),
      );
      expect(saved, 1);
    });

    testWidgets('a long name is suggested cut to 60 characters, and kept', (
      tester,
    ) async {
      await pump(tester, start: FoodLogStart.byHand);
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('foodItemKcal')), '190');
      await tester.enterText(find.byKey(const Key('foodItemName')), 'b' * 70);
      await tester.pump();
      await tapKey(tester, 'foodLogSaveFood');
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('foodLogSaveFoodName')))
            .controller
            ?.text,
        'b' * 60,
      );
      await tapKey(tester, 'foodLogSave');
      await tester.pumpAndSettle();
      expect(fakes.saved.foods.values.single.name, 'b' * 60);
      expect(fakes.log.entries.values.single.name, 'b' * 70);
    });

    testWidgets('the name field takes 60 code points, emoji counted as one '
        'each', (tester) async {
      await pump(tester, start: FoodLogStart.byHand);
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('foodItemKcal')), '190');
      await tester.pump();
      await tapKey(tester, 'foodLogSaveFood');
      final name = find.byKey(const Key('foodLogSaveFoodName'));
      await tester.enterText(name, '🍓' * 60);
      await tester.pump();
      await tester.enterText(name, '🍓' * 61);
      await tester.pump();
      expect(tester.widget<TextField>(name).controller?.text, '🍓' * 60);
      await tapKey(tester, 'foodLogSave');
      await tester.pumpAndSettle();
      expect(fakes.saved.foods.values.single.name, '🍓' * 60);
    });

    testWidgets('0 calories is not taken', (tester) async {
      await pump(tester, start: FoodLogStart.byHand);
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('foodItemKcal')), '0');
      await tester.pump();
      expect(
        find.text('Calories are a whole number from 1 to 5,000.'),
        findsOneWidget,
      );
      expect(isEnabled(tester, 'foodLogSave'), isFalse);
    });

    testWidgets('✕ closes when it opened here', (tester) async {
      await pump(tester, start: FoodLogStart.byHand);
      await tester.pumpAndSettle();
      await tapKey(tester, 'foodLogClose');
      expect(closed, 1);
    });
  });
}

/// Holds every estimate until [answer] completes.
class _HeldEstimator implements FoodEstimator {
  _HeldEstimator(this.answer, this.inner);

  final Future<Result<FoodEstimate>> answer;
  final FoodEstimator inner;

  @override
  ResultFuture<Unit> checkAvailability() => inner.checkAvailability();

  @override
  ResultFuture<FoodEstimate> estimate(FoodEstimateRequest request) => answer;
}
