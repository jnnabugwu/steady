import 'package:flutter_test/flutter_test.dart';
import 'package:food_log_presentation/food_log_presentation.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

import 'helpers.dart';

void main() {
  late List<String> picked;

  setUp(() => picked = []);

  Future<void> pump(
    WidgetTester tester, {
    bool needsSubscription = false,
    bool photo = false,
    bool craving = true,
  }) async {
    await pumpFood(
      tester,
      FoodFakes(),
      Scaffold(
        child: Align(
          alignment: Alignment.bottomCenter,
          child: AddSheet(
            needsSubscription: needsSubscription,
            onPhotoRequested: photo ? () => picked.add('photo') : null,
            onDescribeRequested: () => picked.add('describe'),
            onAddByHandRequested: () => picked.add('byHand'),
            onCravingRequested: craving ? () => picked.add('craving') : null,
            onImportRequested: () => picked.add('import'),
            onClosed: () => picked.add('closed'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('subscribed: no badges; the rows in order', (tester) async {
    await pump(tester);
    expect(find.byType(PaidBadge), findsNothing);
    final rows = [
      'addSheetDescribe',
      'addSheetByHand',
      'addSheetCraving',
      'addSheetImport',
    ];
    final tops = [
      for (final key in rows) tester.getTopLeft(find.byKey(Key(key))).dy,
    ];
    expect(tops, orderedEquals([...tops]..sort()));
  });

  testWidgets('not subscribed: the paid rows carry the badge, by hand does '
      'not', (tester) async {
    await pump(tester, needsSubscription: true, photo: true);
    expect(find.byType(PaidBadge), findsNWidgets(2));
    for (final key in ['addSheetPhoto', 'addSheetDescribe']) {
      expect(
        find.descendant(
          of: find.byKey(Key(key)),
          matching: find.byType(PaidBadge),
        ),
        findsOneWidget,
      );
    }
    expect(
      find.descendant(
        of: find.byKey(const Key('addSheetByHand')),
        matching: find.byType(PaidBadge),
      ),
      findsNothing,
    );
  });

  testWidgets('no Snap a photo until it exists; no craving row where it '
      'is not bound', (tester) async {
    await pump(tester, craving: false);
    expect(find.byKey(const Key('addSheetPhoto')), findsNothing);
    expect(find.byKey(const Key('addSheetCraving')), findsNothing);
    expect(find.text('Snap a photo'), findsNothing);
  });

  testWidgets('each row calls its callback', (tester) async {
    await pump(tester);
    for (final key in [
      'addSheetDescribe',
      'addSheetByHand',
      'addSheetCraving',
      'addSheetImport',
      'addSheetClose',
    ]) {
      await tapKey(tester, key);
    }
    expect(picked, ['describe', 'byHand', 'craving', 'import', 'closed']);
  });

  testWidgets('showAddSheet completes with the choice, or null when the '
      'barrier is tapped', (tester) async {
    await pumpFood(tester, FoodFakes(), const Scaffold(child: SizedBox()));
    final context = tester.element(find.byType(SizedBox).first);
    Future<AddSheetChoice?> open() => showAddSheet(
      context,
      builder: (context, choose) => AddSheet(
        onDescribeRequested: () => choose(AddSheetChoice.describe),
        onAddByHandRequested: () => choose(AddSheetChoice.byHand),
        onImportRequested: () => choose(AddSheetChoice.importPdf),
        onClosed: () => choose(null),
      ),
    );

    var choice = open();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('addSheetByHand')));
    await tester.pumpAndSettle();
    expect(await choice, AddSheetChoice.byHand);

    choice = open();
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(195, 40));
    await tester.pumpAndSettle();
    expect(await choice, isNull);
    expect(find.byKey(const Key('addSheet')), findsNothing);
  });

  testWidgets('saved and recent foods sit after Add by hand, before the '
      'craving and import rows (#237)', (tester) async {
    await pumpFood(
      tester,
      FoodFakes(),
      Scaffold(
        child: Align(
          alignment: Alignment.bottomCenter,
          child: AddSheet(
            onDescribeRequested: () {},
            onAddByHandRequested: () {},
            onCravingRequested: () {},
            onImportRequested: () {},
            onClosed: () {},
            savedFoods: const SizedBox(key: Key('savedFoodsSlot'), height: 40),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    double top(String key) => tester.getTopLeft(find.byKey(Key(key))).dy;
    expect(top('addSheetByHand'), lessThan(top('savedFoodsSlot')));
    expect(top('savedFoodsSlot'), lessThan(top('addSheetCraving')));
  });
}
