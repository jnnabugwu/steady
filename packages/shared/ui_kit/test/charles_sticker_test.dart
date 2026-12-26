import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/src/stickers/sticker_pen.dart';
import 'package:ui_kit/ui_kit.dart';

/// [stickers] in a grid, [across] to a row, each [width] wide.
Widget _sheet(
  List<CharlesSticker> stickers, {
  required int across,
  required double width,
}) => ShadcnApp(
  debugShowCheckedModeBanner: false,
  theme: steadyTheme,
  home: Align(
    alignment: Alignment.topLeft,
    child: RepaintBoundary(
      key: const Key('sheet'),
      child: ColoredBox(
        color: SteadyColors.bgCard,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: SizedBox(
            width: across * (width + 8),
            child: Wrap(
              children: [
                for (final sticker in stickers)
                  Padding(
                    padding: const EdgeInsets.all(4),
                    child: CharlesStickerArt(sticker, width: width),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  ),
);

void main() {
  test('there are sixty, each with its own name', () {
    expect(CharlesSticker.values, hasLength(60));
    expect(CharlesSticker.values.map((s) => s.label).toSet(), hasLength(60));
  });

  testWidgets('screen readers say its name', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      _sheet([CharlesSticker.catNap], across: 1, width: 92),
    );
    expect(find.bySemanticsLabel('Cat nap sticker'), findsOneWidget);
    semantics.dispose();
  });

  for (final (name, across, width) in const [
    ('small', 10, 92.0),
    ('large', 6, 200.0),
  ]) {
    testWidgets('the whole set, $name', (tester) async {
      tester.view
        ..physicalSize = const Size(1300, 1900)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        _sheet(CharlesSticker.values, across: across, width: width),
      );
      expect(tester.takeException(), isNull);
      await expectLater(
        find.byKey(const Key('sheet')),
        matchesGoldenFile('goldens/charles_stickers_$name.png'),
      );
    });
  }

  group('stickerPath', () {
    test('relative and absolute say the same', () {
      expect(
        stickerPath('M1 1h4v4h-4z').getBounds(),
        stickerPath('M1 1H5V5H1z').getBounds(),
      );
    });

    test('T carries a curve on, mirrored', () {
      final wave = stickerPath('M0 0q5 -10 10 0t10 0').getBounds();
      expect(wave.right, 20);
      expect(wave.top, lessThan(0));
      expect(wave.bottom, greaterThan(0));
    });

    test('a command it does not know is an error', () {
      expect(() => stickerPath('M0 0S1 1 2 2'), throwsFormatException);
    });
  });
}
