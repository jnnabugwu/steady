import 'package:flutter_test/flutter_test.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_presentation/food_log_presentation.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import 'helpers.dart';

/// Search foods (#285) on Log food's screen, and its + sheet row.
void main() {
  late FoodFakes fakes;
  late int saved;
  late int closed;
  late List<QuickLogged> quickLogged;

  final oatmeal = SavedFood(
    id: 'oats',
    name: 'Oatmeal',
    amount: '1 cup',
    kcal: 155,
    savedAt: DateTime.utc(2026, 12),
  );

  setUp(() {
    fakes = FoodFakes();
    saved = 0;
    closed = 0;
    quickLogged = [];
    fakes.saved.foods[oatmeal.id] = oatmeal;
  });

  Future<void> pump(WidgetTester tester) => pumpFood(
    tester,
    fakes,
    FoodLogModule(
      start: FoodLogStart.search,
      onUnlockRequested: () async => fail('a search is never estimated'),
      onEstimateStarted: (_) => fail('a search is never estimated'),
      onHealthWriteRequested: () async {
        await fakes.log.requestWriteAccess();
        return await fakes.log.writeAccess();
      },
      onOpenSettings: () {},
      onSaved: () => saved++,
      onClosed: () => closed++,
      onQuickLogged: quickLogged.add,
    ),
  );

  Finder key(String key) => find.byKey(Key(key));

  Future<void> type(WidgetTester tester, String text) async {
    await tester.enterText(key('foodSearchField'), text);
    await tester.pumpAndSettle();
  }

  testWidgets('typing matches saved foods on the phone; nothing is sent', (
    tester,
  ) async {
    await pump(tester);
    await tester.pumpAndSettle();
    expect(find.text(FoodLogCopy.searchFoods), findsWidgets);
    expect(key('foodSearchHowTo'), findsOneWidget);
    expect(isEnabled(tester, 'foodSearchSubmit'), isFalse);

    await type(tester, 'oat');
    expect(key('savedFood-oats'), findsOneWidget);
    // No Edit while searching.
    expect(key('savedFoodsEdit'), findsNothing);
    await type(tester, 'oat milk');
    expect(key('savedFood-oats'), findsNothing);
    expect(fakes.foodSearch.searched, isEmpty);
  });

  testWidgets('one letter matches on the phone, though Search needs two', (
    tester,
  ) async {
    await pump(tester);
    await type(tester, 'o');
    expect(key('savedFood-oats'), findsOneWidget);
    expect(isEnabled(tester, 'foodSearchSubmit'), isFalse);
  });

  testWidgets('the field stops at the limit in code points, not letters', (
    tester,
  ) async {
    await pump(tester);
    final fits = 'a' * (foodSearchMaxLength - 1);
    await type(tester, fits);
    // One emoji with a skin tone: one letter on screen, two code points.
    await type(tester, '$fits\u{1F44D}\u{1F3FD}');
    final field = tester.widget<EditableText>(
      find.descendant(
        of: key('foodSearchField'),
        matching: find.byType(EditableText),
      ),
    );
    expect(field.controller.text, fits);
    expect(isEnabled(tester, 'foodSearchSubmit'), isTrue);
  });

  testWidgets('a matching saved food logs in one tap', (tester) async {
    await pump(tester);
    await type(tester, 'oatmeal');
    await tapKey(tester, 'savedFood-oats');
    await tester.pumpAndSettle();
    expect(quickLogged.single.name, 'Oatmeal');
    expect(fakes.log.entries.values.single.kcal, 155);
    expect(fakes.analytics.events.single.properties['method'], 'saved');
  });

  testWidgets('search, pick, amount, review, save: credited, free', (
    tester,
  ) async {
    await pump(tester);
    await type(tester, 'nutella');
    await tapKey(tester, 'foodSearchSubmit');
    await tester.pumpAndSettle();
    expect(fakes.foodSearch.searched.single.$1, 'nutella');
    expect(key('foodSearchHits'), findsOneWidget);
    expect(find.text('Hazelnut Spread With Cocoa'), findsOneWidget);
    expect(find.text('Nutella · 200 cal per 2 tbsp (37 g)'), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        'Hazelnut Spread With Cocoa, Nutella · 200 cal per 2 tbsp (37 g)',
      ),
      findsOneWidget,
    );
    expect(find.text('Ferrero · 539 cal per 100 g'), findsOneWidget);
    expect(key('foodSearchCredit'), findsOneWidget);

    await tapKey(tester, 'foodSearchHit-${nutella.code}');
    await tester.pumpAndSettle();
    expect(find.text(FoodLogCopy.fromOpenFoodFacts), findsOneWidget);
    // Found by a search: no Scan again, and Back returns to the results.
    expect(key('productScanAgain'), findsNothing);
    expect(key('foodLogBack'), findsOneWidget);
    await tapKey(tester, 'foodLogBack');
    await tester.pumpAndSettle();
    expect(key('foodSearchHits'), findsOneWidget);
    expect(find.text('nutella'), findsOneWidget);

    await tapKey(tester, 'foodSearchHit-${nutella.code}');
    await tester.pumpAndSettle();
    await tapKey(tester, 'productNext');
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(key('foodLogProductCredit')).data,
      'Product data: Open Food Facts',
    );
    await tapKey(tester, 'foodLogSave');
    await tester.pumpAndSettle();
    expect(saved, 1);
    expect(fakes.estimator.sent, isEmpty);
    expect(fakes.analytics.events.single.properties['method'], 'search');
  });

  testWidgets('nothing found: says so, with Add by hand and Describe it', (
    tester,
  ) async {
    await pump(tester);
    await type(tester, 'qxzvbnm');
    await tapKey(tester, 'foodSearchSubmit');
    await tester.pumpAndSettle();
    expect(find.text(FoodLogCopy.searchNothing('qxzvbnm')), findsOneWidget);
    await tapKey(tester, 'foodSearchPrimary');
    await tester.pumpAndSettle();
    expect(find.text(FoodLogCopy.addByHand), findsWidgets);
    await tapKey(tester, 'foodLogBack');
    await tester.pumpAndSettle();
    expect(key('foodSearchNothing'), findsOneWidget);
  });

  testWidgets('offline: says so; Try again searches again', (tester) async {
    fakes.foodSearch.failure = const ProductLookupOfflineFailure();
    await pump(tester);
    await type(tester, 'nutella');
    await tapKey(tester, 'foodSearchSubmit');
    await tester.pumpAndSettle();
    expect(
      find.text(FoodLogCopy.searchProblem(const ProductLookupOfflineFailure())),
      findsOneWidget,
    );
    fakes.foodSearch.failure = null;
    await tapKey(tester, 'foodSearchPrimary');
    await tester.pumpAndSettle();
    expect(key('foodSearchHits'), findsOneWidget);
    expect(fakes.foodSearch.searched, hasLength(2));
  });

  testWidgets('the + sheet offers Search foods under Search', (tester) async {
    final picked = <String>[];
    await pumpFood(
      tester,
      fakes,
      Scaffold(
        child: Align(
          alignment: Alignment.bottomCenter,
          child: AddSheet(
            onDescribeRequested: () => picked.add('describe'),
            onSearchRequested: () => picked.add('search'),
            onBarcodeRequested: () => picked.add('barcode'),
            onAddByHandRequested: () => picked.add('byHand'),
            onImportRequested: () => picked.add('import'),
            onClosed: () => picked.add('closed'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    double top(String k) => tester.getTopLeft(key(k)).dy;
    expect(top('addSheetDescribe'), top('addSheetSearchGroup')); // one row
    await tester.tap(key('addSheetSearchGroup'));
    await tester.pumpAndSettle();
    expect(top('addSheetSearch'), lessThan(top('addSheetByHand')));
    await tester.tap(key('addSheetSearch'));
    expect(picked, ['search']);
  });

  testWidgets('no search where it is not bound', (tester) async {
    await pumpFood(
      tester,
      fakes,
      AddSheet(
        onDescribeRequested: () {},
        onAddByHandRequested: () {},
        onImportRequested: () {},
        onClosed: () {},
      ),
    );
    expect(key('addSheetSearch'), findsNothing);
  });

  test('a result shows calories per mL for a drink', () {
    expect(
      FoodLogCopy.searchHitDetail(
        const FoodSearchHit(
          code: '0818290015716',
          name: 'Protein Drink',
          brand: 'Chobani',
          kcalPer100: 53.14,
          servingSize: '1 bottle (414 ml)',
        ),
      ),
      'Chobani · 53 cal per 100 mL',
    );
    expect(
      FoodLogCopy.searchHitDetail(
        const FoodSearchHit(
          code: '1',
          name: 'Tesco',
          brand: 'Tesco',
          kcalPer100: 90,
        ),
      ),
      '90 cal per 100 g',
    );
  });
}
