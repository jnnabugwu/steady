import 'dart:async';

import 'package:failures/failures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_presentation/food_log_presentation.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import 'helpers.dart';

/// Read a label (#239) on Log food's screen, and its + sheet row.
void main() {
  late FoodFakes fakes;
  late int saved;
  late int closed;
  late int settings;

  setUp(() {
    fakes = FoodFakes();
    saved = 0;
    closed = 0;
    settings = 0;
  });

  Future<void> pump(WidgetTester tester) => pumpFood(
    tester,
    fakes,
    FoodLogModule(
      start: FoodLogStart.label,
      onUnlockRequested: () async => fail('a label is never estimated'),
      onEstimateStarted: (_) => fail('a label is never estimated'),
      onHealthWriteRequested: () async {
        await fakes.log.requestWriteAccess();
        return await fakes.log.writeAccess();
      },
      onOpenSettings: () => settings++,
      onSaved: () => saved++,
      onClosed: () => closed++,
    ),
  );

  Finder text(String key) => find.byKey(Key(key));

  testWidgets('opens the camera at once, and shows the bar while reading', (
    tester,
  ) async {
    final hold = fakes.labelReader.held = Completer();
    await pump(tester);
    await tester.pump();
    expect(fakes.labelReader.opened, 1);
    expect(find.text(FoodLogCopy.readALabel), findsOneWidget);
    expect(text('labelReading'), findsOneWidget);
    hold.complete(const Ok(null));
    await tester.pumpAndSettle();
  });

  testWidgets('closing the camera closes the screen', (tester) async {
    fakes.labelReader.results.add(const Ok(null));
    await pump(tester);
    await tester.pumpAndSettle();
    expect(closed, 1);
  });

  testWidgets('read, servings, review, save: free and checked', (tester) async {
    await pump(tester);
    await tester.pumpAndSettle();
    expect(find.text(FoodLogCopy.fromTheLabel), findsOneWidget);
    expect(
      tester.widget<Text>(text('labelServingSize')).data,
      'Serving size: 1 bar (35g)',
    );
    expect(text('labelUnread'), findsNothing);
    expect(tester.widget<Text>(text('labelTotal')).data, 'That’s 140 cal');

    await tapKey(tester, 'servingsMore');
    expect(tester.widget<Text>(text('servingsValue')).data, '1½ servings');
    expect(tester.widget<Text>(text('labelTotal')).data, 'That’s 210 cal');
    await tapKey(tester, 'labelWholePackage');
    expect(tester.widget<Text>(text('servingsValue')).data, '6 servings');
    await tapKey(tester, 'servingsFewer');
    expect(tester.widget<Text>(text('servingsValue')).data, '5½ servings');

    await tapKey(tester, 'labelNext');
    await tester.pumpAndSettle();
    expect(find.text(FoodLogCopy.review), findsOneWidget);
    expect(tester.widget<Text>(text('foodLogItemKcal0')).data, '770');
    expect(tester.widget<Text>(text('foodLogTotal')).data, 'Total 770 cal');
    expect(
      tester.widget<Text>(text('foodLogReviewNote')).data,
      FoodLogCopy.fromLabelCheck,
    );

    await tapKey(tester, 'foodLogSave');
    await tester.pumpAndSettle();
    expect(saved, 1);
    expect(fakes.estimator.sent, isEmpty);
    expect(fakes.analytics.events.single.properties['method'], 'label');
  });

  testWidgets('more servings than Health takes for one item can’t go on', (
    tester,
  ) async {
    fakes.labelReader.results.add(
      const Ok(NutritionLabel(kcal: 2100, proteinGrams: 10)),
    );
    await pump(tester);
    await tester.pumpAndSettle();
    expect(isEnabled(tester, 'labelNext'), isTrue);
    await tapKey(tester, 'servingsMore');
    await tapKey(tester, 'servingsMore');
    await tapKey(tester, 'servingsMore');
    expect(
      tester.widget<Text>(text('labelTotal')).data,
      FoodLogCopy.tooMuchForOneItem,
    );
    expect(isEnabled(tester, 'labelNext'), isFalse);
  });

  testWidgets('what it couldn’t read starts blank, and says so', (
    tester,
  ) async {
    fakes.labelReader.results.add(
      const Ok(NutritionLabel(proteinGrams: 3, servingSize: '2 tbsp (32g)')),
    );
    await pump(tester);
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(text('labelUnread')).data,
      FoodLogCopy.unreadFields(const [
        NutritionLabelField.calories,
        NutritionLabelField.fat,
        NutritionLabelField.carbs,
      ]),
    );
    expect(
      tester.widget<TextField>(text('foodItemKcal')).controller!.text,
      isEmpty,
    );
    expect(
      tester.widget<TextField>(text('foodItemProtein')).controller!.text,
      '3',
    );
    expect(isEnabled(tester, 'labelNext'), isFalse);
    expect(text('labelWholePackage'), findsNothing);

    await tester.enterText(text('foodItemKcal'), '190');
    await tester.pump();
    expect(isEnabled(tester, 'labelNext'), isTrue);
  });

  testWidgets('back from the review keeps what was typed', (tester) async {
    await pump(tester);
    await tester.pumpAndSettle();
    await tester.enterText(text('foodItemKcal'), '150');
    await tester.pump();
    await tapKey(tester, 'servingsMore');
    await tapKey(tester, 'labelNext');
    await tester.pumpAndSettle();
    await tapKey(tester, 'foodLogBack');
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(text('foodItemKcal')).controller!.text,
      '150',
    );
    expect(tester.widget<Text>(text('servingsValue')).data, '1½ servings');
  });

  testWidgets('no panel found: try again or add by hand', (tester) async {
    fakes.labelReader.results.add(const Ok(NutritionLabel()));
    await pump(tester);
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(text('labelProblemText')).data,
      FoodLogCopy.labelNotFound,
    );
    await tapKey(tester, 'labelTryAgain');
    await tester.pumpAndSettle();
    expect(fakes.labelReader.opened, 2);
    expect(text('labelStep'), findsOneWidget);
  });

  testWidgets('the camera off: Open Settings, or add by hand', (tester) async {
    fakes.labelReader.results.add(const Err(FoodCameraDeniedFailure()));
    await pump(tester);
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(text('labelProblemText')).data,
      FoodLogCopy.cameraOff,
    );
    expect(text('labelTryAgain'), findsNothing);
    await tapKey(tester, 'labelOpenSettings');
    expect(settings, 1);
    await tapKey(tester, 'labelAddByHand');
    await tester.pumpAndSettle();
    expect(text('foodLogByHand'), findsOneWidget);
  });

  testWidgets('the + sheet offers Read a label under Photo', (tester) async {
    final picked = <String>[];
    await pumpFood(
      tester,
      fakes,
      Scaffold(
        child: Align(
          alignment: Alignment.bottomCenter,
          child: AddSheet(
            onDescribeRequested: () => picked.add('describe'),
            onLabelRequested: () => picked.add('label'),
            onAddByHandRequested: () => picked.add('byHand'),
            onImportRequested: () => picked.add('import'),
            onClosed: () => picked.add('closed'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    double top(String key) => tester.getTopLeft(text(key)).dy;
    expect(top('addSheetPhotoGroup'), top('addSheetDescribe')); // one row
    await tester.tap(text('addSheetPhotoGroup'));
    await tester.pumpAndSettle();
    await tester.tap(text('addSheetLabel'));
    expect(picked, ['label']);
  });

  testWidgets('the + sheet has no label row without a reader', (tester) async {
    await pumpFood(
      tester,
      fakes,
      Scaffold(
        child: AddSheet(
          onDescribeRequested: () {},
          onAddByHandRequested: () {},
          onImportRequested: () {},
          onClosed: () {},
        ),
      ),
    );
    expect(text('addSheetLabel'), findsNothing);
  });
}
