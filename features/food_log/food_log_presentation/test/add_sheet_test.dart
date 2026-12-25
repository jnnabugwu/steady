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
    bool search = false,
    bool barcode = false,
    bool label = false,
    bool craving = true,
    bool coach = false,
    bool workout = false,
    bool meal = false,
    Widget? savedFoods,
  }) async {
    await pumpFood(
      tester,
      FoodFakes(),
      Scaffold(
        child: Align(
          alignment: Alignment.bottomCenter,
          child: AddSheet(
            needsSubscription: needsSubscription,
            savedFoods: savedFoods,
            onPhotoRequested: photo ? () => picked.add('photo') : null,
            onDescribeRequested: () => picked.add('describe'),
            onSearchRequested: search ? () => picked.add('search') : null,
            onBarcodeRequested: barcode ? () => picked.add('barcode') : null,
            onLabelRequested: label ? () => picked.add('label') : null,
            onAddByHandRequested: () => picked.add('byHand'),
            onCravingRequested: craving ? () => picked.add('craving') : null,
            onCoachRequested: coach ? () => picked.add('coach') : null,
            onCreateMealRequested: meal ? () => picked.add('meal') : null,
            onWorkoutRequested: workout ? () => picked.add('workout') : null,
            onClosed: () => picked.add('closed'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  bool shown(String key) => find.byKey(Key(key)).evaluate().isNotEmpty;

  testWidgets('"Log a workout" shows only where it is bound, and taps once', (
    tester,
  ) async {
    await pump(tester);
    expect(shown('addSheetWorkout'), isFalse);
    await pump(tester, workout: true);
    expect(shown('addSheetWorkout'), isTrue);
    await tester.tap(find.byKey(const Key('addSheetWorkout')));
    expect(picked, ['workout']);
  });

  testWidgets('"Create a meal" shows only where it is bound, and taps once', (
    tester,
  ) async {
    await pump(tester);
    expect(shown('addSheetCreateMeal'), isFalse);
    await pump(tester, meal: true);
    expect(shown('addSheetCreateMeal'), isTrue);
    await tester.tap(find.byKey(const Key('addSheetCreateMeal')));
    expect(picked, ['meal']);
  });

  testWidgets(
    'closed: three tiles and the craving square; the lists are not built',
    (tester) async {
      await pump(tester, photo: true, search: true, barcode: true, label: true);
      for (final key in [
        'addSheetPhotoGroup',
        'addSheetDescribe',
        'addSheetSearchGroup',
        'addSheetCraving',
      ]) {
        expect(shown(key), isTrue, reason: key);
      }
      for (final key in [
        'addSheetPhoto',
        'addSheetBarcode',
        'addSheetLabel',
        'addSheetSearch',
        'addSheetByHand',
      ]) {
        expect(shown(key), isFalse, reason: key);
      }
      final tops = [
        for (final key in ['addSheetPhotoGroup', 'addSheetCraving'])
          tester.getTopLeft(find.byKey(Key(key))).dy,
      ];
      expect(tops, orderedEquals([...tops]..sort()));
      expect(find.byType(PaidBadge), findsNothing);
    },
  );

  testWidgets('Photo opens its three options, and a second tap closes them', (
    tester,
  ) async {
    await pump(tester, photo: true, barcode: true, label: true);
    await tapKey(tester, 'addSheetPhotoGroup');
    for (final key in ['addSheetPhoto', 'addSheetBarcode', 'addSheetLabel']) {
      expect(shown(key), isTrue, reason: key);
    }
    await tapKey(tester, 'addSheetBarcode');
    await tapKey(tester, 'addSheetLabel');
    await tapKey(tester, 'addSheetPhoto');
    expect(picked, ['barcode', 'label', 'photo']);
    await tapKey(tester, 'addSheetPhotoGroup');
    expect(shown('addSheetPhoto'), isFalse);
  });

  testWidgets('Search opens the search row and Add by hand; opening it '
      'closes Photo', (tester) async {
    await pump(tester, photo: true, search: true);
    await tapKey(tester, 'addSheetPhotoGroup');
    await tapKey(tester, 'addSheetSearchGroup');
    expect(shown('addSheetPhoto'), isFalse);
    expect(shown('addSheetSearch'), isTrue);
    await tapKey(tester, 'addSheetSearch');
    await tapKey(tester, 'addSheetByHand');
    expect(picked, ['search', 'byHand']);
  });

  testWidgets('Describe goes straight in, with no list', (tester) async {
    await pump(tester, photo: true);
    await tapKey(tester, 'addSheetDescribe');
    expect(picked, ['describe']);
    expect(shown('addSheetPhoto'), isFalse);
  });

  testWidgets('without Snap a photo, a barcode or a label there is no Photo '
      'tile; with only a barcode, only that option', (tester) async {
    await pump(tester);
    expect(shown('addSheetPhotoGroup'), isFalse);
    expect(find.text('Photo'), findsNothing);
    await pump(tester, barcode: true);
    await tapKey(tester, 'addSheetPhotoGroup');
    expect(shown('addSheetBarcode'), isTrue);
    expect(shown('addSheetPhoto'), isFalse);
    expect(shown('addSheetLabel'), isFalse);
  });

  testWidgets('not subscribed: Describe and Snap a photo carry the badge, '
      'the free options do not', (tester) async {
    await pump(
      tester,
      needsSubscription: true,
      photo: true,
      barcode: true,
      search: true,
    );
    expect(find.byType(PaidBadge), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('addSheetDescribe')),
        matching: find.byType(PaidBadge),
      ),
      findsOneWidget,
    );
    await tapKey(tester, 'addSheetPhotoGroup');
    expect(find.byType(PaidBadge), findsNWidgets(2));
    expect(
      find.descendant(
        of: find.byKey(const Key('addSheetPhoto')),
        matching: find.byType(PaidBadge),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('addSheetBarcode')),
        matching: find.byType(PaidBadge),
      ),
      findsNothing,
    );
  });

  // Every combination of missing squares: none is ever an empty space.
  const squares = [
    ('addSheetWorkout', 'Log a workout', 'workout'),
    ('addSheetCreateMeal', 'Create a meal', 'meal'),
    ('addSheetCoach', 'Talk to Charles', 'coach'),
    ('addSheetCraving', 'Having a craving?', 'craving'),
  ];
  for (var mask = 0; mask < 16; mask++) {
    final bound = [
      for (final (i, square) in squares.indexed)
        if (mask & (1 << i) != 0) square,
    ];
    final names = bound.isEmpty
        ? 'none'
        : bound.map((square) => square.$3).join(', ');
    testWidgets('squares bound: $names', (tester) async {
      await pump(
        tester,
        workout: mask & 1 != 0,
        meal: mask & 2 != 0,
        coach: mask & 4 != 0,
        craving: mask & 8 != 0,
      );
      for (final square in squares) {
        expect(shown(square.$1), bound.contains(square), reason: square.$1);
      }
      // No squares, no divider for them either.
      expect(
        find.byType(Divider),
        bound.isEmpty ? findsNothing : findsOneWidget,
      );
      if (bound.isEmpty) return;

      final rects = [
        for (final square in bound) tester.getRect(find.byKey(Key(square.$1))),
      ];
      final left = rects.first.left;
      final right = rects.length > 1 ? rects[1].right : rects.first.right;
      for (final (i, rect) in rects.indexed) {
        final alone = i.isEven && i == rects.length - 1;
        if (i.isEven) expect(rect.left, left, reason: 'square $i');
        if (i.isOdd || alone) expect(rect.right, right, reason: 'square $i');
        if (i.isOdd) {
          expect(rect.top, rects[i - 1].top);
          expect(rect.height, rects[i - 1].height);
          expect(rect.left - rects[i - 1].right, 8);
        }
        if (i >= 2) expect(rect.top - rects[i - 2].bottom, 8);
      }

      for (final square in bound) {
        await tapKey(tester, square.$1);
      }
      expect(picked, [for (final square in bound) square.$3]);
    });
  }

  testWidgets('each square reads as its title, and Talk to Charles says when '
      'it needs a subscription', (tester) async {
    final semantics = tester.ensureSemantics();
    await pump(tester, workout: true, meal: true, coach: true);
    for (final (key, title, _) in squares) {
      expect(tester.getSemantics(find.byKey(Key(key))).label, title);
    }
    await pump(
      tester,
      workout: true,
      meal: true,
      coach: true,
      needsSubscription: true,
    );
    expect(
      tester.getSemantics(find.byKey(const Key('addSheetCoach'))).label,
      'Talk to Charles, Subscription',
    );
    for (final key in ['addSheetWorkout', 'addSheetCreateMeal']) {
      expect(
        find.descendant(
          of: find.byKey(Key(key)),
          matching: find.byType(PaidBadge),
        ),
        findsNothing,
      );
    }
    semantics.dispose();
  });

  testWidgets('on a small iPhone at large text the sheet scrolls to the last '
      'square', (tester) async {
    await pump(
      tester,
      photo: true,
      workout: true,
      meal: true,
      coach: true,
      needsSubscription: true,
    );
    tester.view.physicalSize = const Size(320, 568) * 3;
    tester.view.devicePixelRatio = 3;
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.byKey(const Key('addSheetCraving')));
    await tapKey(tester, 'addSheetCraving');
    expect(picked, ['craving']);
  });

  testWidgets('no craving square where it is not bound', (tester) async {
    await pump(tester, craving: false);
    expect(shown('addSheetCraving'), isFalse);
  });

  testWidgets('the squares and close call their callbacks', (tester) async {
    await pump(tester);
    for (final key in ['addSheetCraving', 'addSheetClose']) {
      await tapKey(tester, key);
    }
    expect(picked, ['craving', 'closed']);
    // The Cal AI import isn't on the sheet any more (#370): it's in Settings.
    expect(shown('addSheetImport'), isFalse);
  });

  testWidgets('saved and recent foods show closed, hide while a group is '
      'open, and sit above the squares (#237, #310)', (tester) async {
    await pump(
      tester,
      search: true,
      savedFoods: const SizedBox(key: Key('savedFoodsSlot'), height: 40),
    );
    double top(String key) => tester.getTopLeft(find.byKey(Key(key))).dy;
    expect(top('addSheetDescribe'), lessThan(top('savedFoodsSlot')));
    expect(top('savedFoodsSlot'), lessThan(top('addSheetCraving')));
    await tapKey(tester, 'addSheetSearchGroup');
    expect(shown('savedFoodsSlot'), isFalse);
    await tapKey(tester, 'addSheetSearchGroup');
    expect(shown('savedFoodsSlot'), isTrue);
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
        onClosed: () => choose(null),
      ),
    );

    var choice = open();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('addSheetSearchGroup')));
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
}
