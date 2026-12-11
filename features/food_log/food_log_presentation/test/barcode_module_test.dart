import 'package:failures/failures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_presentation/food_log_presentation.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import 'helpers.dart';

/// Scan a barcode (#238) on Log food's screen, and its + sheet row.
void main() {
  late FoodFakes fakes;
  late int saved;
  late int closed;
  late int settings;
  late int unlocks;

  setUp(() {
    fakes = FoodFakes();
    saved = 0;
    closed = 0;
    settings = 0;
    unlocks = 0;
  });

  Future<void> pump(WidgetTester tester) => pumpFood(
    tester,
    fakes,
    FoodLogModule(
      start: FoodLogStart.barcode,
      onUnlockRequested: () async {
        unlocks++;
        return false;
      },
      onSubscribeRequested: () async => fail('a barcode is free'),
      onHealthWriteRequested: () async {
        await fakes.log.requestWriteAccess();
        return await fakes.log.writeAccess();
      },
      onOpenSettings: () => settings++,
      onSaved: () => saved++,
      onClosed: () => closed++,
    ),
  );

  Finder key(String key) => find.byKey(Key(key));
  String? textOf(WidgetTester tester, String k) =>
      tester.widget<Text>(key(k)).data;

  testWidgets('opens the scanner at once; closing it closes the screen', (
    tester,
  ) async {
    fakes.barcodeScanner.results.add(const Ok(null));
    await pump(tester);
    expect(key('productLookingUp'), findsOneWidget);
    expect(find.text(FoodLogCopy.scanABarcode), findsOneWidget);
    await tester.pumpAndSettle();
    expect(fakes.barcodeScanner.opened, 1);
    expect(closed, 1);
  });

  testWidgets('scan, amount, review, save: free, credited', (tester) async {
    await pump(tester);
    await tester.pumpAndSettle();
    expect(find.text(FoodLogCopy.fromOpenFoodFacts), findsOneWidget);
    expect(find.text(FoodLogCopy.howMuch), findsOneWidget);
    expect(textOf(tester, 'productName'), 'Nutella Hazelnut Spread With Cocoa');
    expect(
      textOf(tester, 'productValues'),
      '200 cal · Protein 2 g · Carbs 22 g · Fat 11 g',
    );
    expect(key('productNotRecorded'), findsNothing);
    expect(textOf(tester, 'productCredit'), FoodLogCopy.productCredit);
    expect(textOf(tester, 'productTotal'), 'That’s 200 cal');

    await tapKey(tester, 'servingsMore');
    expect(textOf(tester, 'productTotal'), 'That’s 300 cal');
    await tapKey(tester, 'productWholePackage');
    expect(textOf(tester, 'productTotal'), 'That’s 2,000 cal');
    await tapKey(tester, 'servingsFewer');
    expect(textOf(tester, 'servingsValue'), '½ servings');

    await tapKey(tester, 'productNext');
    await tester.pumpAndSettle();
    expect(find.text(FoodLogCopy.review), findsOneWidget);
    expect(textOf(tester, 'foodLogTotal'), 'Total 100 cal');
    expect(textOf(tester, 'foodLogReviewNote'), FoodLogCopy.fromProductCheck);
    expect(
      textOf(tester, 'foodLogProductCredit'),
      'Product data: Open Food Facts',
    );

    await tapKey(tester, 'foodLogSave');
    await tester.pumpAndSettle();
    expect(saved, 1);
    expect(unlocks, 0);
    expect(fakes.estimator.sent, isEmpty);
    expect(fakes.analytics.events.single.properties['method'], 'barcode');
  });

  testWidgets('per 100 g only: by weight, and says what isn’t there', (
    tester,
  ) async {
    fakes.barcodeScanner.results.add(const Ok('0044000063382'));
    fakes.productLookup.products['0044000063382'] = const FoodProduct(
      code: '0044000063382',
      name: 'Ritz Crackers',
      brand: 'Ritz',
      per100: ProductNutrients(kcal: 500, carbsGrams: 62.5, fatGrams: 28.1),
    );
    await pump(tester);
    await tester.pumpAndSettle();
    expect(find.text('Per 100 g'), findsOneWidget);
    expect(
      textOf(tester, 'productNotRecorded'),
      FoodLogCopy.productNotRecorded(
        const ProductNutrients(kcal: 500, carbsGrams: 62.5, fatGrams: 28.1),
      ),
    );
    expect(key('servingsMore'), findsNothing);
    expect(key('productWholePackage'), findsNothing);
    expect(isEnabled(tester, 'productNext'), isFalse);

    await tester.enterText(key('productWeight'), '30');
    await tester.pump();
    expect(textOf(tester, 'productTotal'), 'That’s 150 cal');
    await tapKey(tester, 'productNext');
    await tester.pumpAndSettle();
    expect(textOf(tester, 'foodLogItemKcal0'), '150');
  });

  testWidgets('not found: read the label, or describe it', (tester) async {
    fakes.barcodeScanner.results.add(const Ok('0049000550924'));
    await pump(tester);
    await tester.pumpAndSettle();
    expect(textOf(tester, 'productProblemText'), FoodLogCopy.productNotFound);
    expect(key('productTryAgain'), findsNothing);

    await tapKey(tester, 'productReadLabel');
    await tester.pumpAndSettle();
    expect(fakes.labelReader.opened, 1);
    expect(key('labelStep'), findsOneWidget);
  });

  testWidgets('Describe it shows the words', (tester) async {
    fakes.barcodeScanner.results.add(const Ok('0049000550924'));
    await pump(tester);
    await tester.pumpAndSettle();
    await tapKey(tester, 'productDescribe');
    await tester.pumpAndSettle();
    expect(key('foodLogDescribe'), findsOneWidget);
    expect(closed, 0);
  });

  testWidgets('offline: try again finds it', (tester) async {
    fakes.productLookup.failure = const ProductLookupOfflineFailure();
    await pump(tester);
    await tester.pumpAndSettle();
    expect(textOf(tester, 'productProblemText'), FoodLogCopy.productOffline);
    fakes.productLookup.failure = null;
    await tapKey(tester, 'productTryAgain');
    await tester.pumpAndSettle();
    expect(key('productStep'), findsOneWidget);
    expect(fakes.barcodeScanner.opened, 1);
  });

  testWidgets('the camera off: Open Settings, or describe it', (tester) async {
    fakes.barcodeScanner.results.add(const Err(FoodCameraDeniedFailure()));
    await pump(tester);
    await tester.pumpAndSettle();
    expect(textOf(tester, 'productProblemText'), FoodLogCopy.scanCameraOff);
    expect(key('productScanAgain'), findsNothing);
    await tapKey(tester, 'productOpenSettings');
    expect(settings, 1);
  });

  testWidgets('the + sheet offers Scan a barcode before Read a label', (
    tester,
  ) async {
    final picked = <String>[];
    await pumpFood(
      tester,
      fakes,
      Scaffold(
        child: Align(
          alignment: Alignment.bottomCenter,
          child: AddSheet(
            onDescribeRequested: () => picked.add('describe'),
            onBarcodeRequested: () => picked.add('barcode'),
            onLabelRequested: () => picked.add('label'),
            onAddByHandRequested: () => picked.add('byHand'),
            onImportRequested: () => picked.add('import'),
            onClosed: () => picked.add('closed'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    double top(String k) => tester.getTopLeft(key(k)).dy;
    expect(top('addSheetDescribe'), lessThan(top('addSheetBarcode')));
    expect(top('addSheetBarcode'), lessThan(top('addSheetLabel')));
    await tester.tap(key('addSheetBarcode'));
    expect(picked, ['barcode']);
  });
}
