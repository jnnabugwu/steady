import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// A sheet's small landscape (#493).
void main() {
  testWidgets('there is room for the scene on a tall enough screen, at '
      'ordinary text sizes', (tester) async {
    for (final (height, text, fits) in [
      (844.0, 1.0, true),
      (780.0, 1.2, true),
      (779.0, 1.0, false),
      (667.0, 1.0, false),
      (844.0, 1.3, false),
    ]) {
      late bool answer;
      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(
            size: Size(390, height),
            textScaler: TextScaler.linear(text),
          ),
          child: Builder(
            builder: (context) {
              answer = SteadySheetScene.fits(context);
              return const SizedBox();
            },
          ),
        ),
      );
      expect(answer, fits, reason: '$height at $text');
    }
  });

  testWidgets('the stack and Charles stand on the ground, and close is in '
      'the corner', (tester) async {
    await tester.pumpWidget(
      ShadcnApp(
        theme: steadyTheme,
        home: const Align(
          alignment: Alignment.bottomCenter,
          child: SteadySheet(
            child: SteadySheetScene(
              cairn: SizedBox(key: Key('cairn'), width: 70, height: 100),
              close: SizedBox(key: Key('close'), width: 44, height: 44),
            ),
          ),
        ),
      ),
    );
    final sheet = tester.getRect(find.byType(SteadySheet));
    final cairn = tester.getRect(find.byKey(const Key('cairn')));
    final charles = tester.getRect(find.byType(SteadyTortoise));
    final close = tester.getRect(find.byKey(const Key('close')));
    expect(cairn.bottom, charles.bottom);
    expect(cairn.bottom, sheet.bottom - SteadyLandscape.groundDepth);
    expect(charles.left, greaterThan(cairn.right));
    expect(close.right, sheet.right - 8);
    expect(close.top, sheet.top + 8);
    expect(close.overlaps(charles), isFalse);
  });
}
