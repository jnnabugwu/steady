import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

void main() {
  late FocusNode a;
  late FocusNode b;
  late TextEditingController textA;
  var buttonTaps = 0;

  setUp(() {
    a = FocusNode();
    b = FocusNode();
    textA = TextEditingController();
    buttonTaps = 0;
  });
  tearDown(() {
    a.dispose();
    b.dispose();
    textA.dispose();
  });

  Future<void> pump(WidgetTester tester) => tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: DismissKeyboardOnTap(
        child: Column(
          children: [
            SizedBox(
              height: 40,
              child: EditableText(
                key: const Key('a'),
                controller: textA,
                focusNode: a,
                style: const TextStyle(),
                cursorColor: const Color(0xFF000000),
                backgroundCursorColor: const Color(0xFF000000),
              ),
            ),
            SizedBox(
              height: 40,
              child: EditableText(
                key: const Key('b'),
                controller: TextEditingController(),
                focusNode: b,
                style: const TextStyle(),
                cursorColor: const Color(0xFF000000),
                backgroundCursorColor: const Color(0xFF000000),
              ),
            ),
            GestureDetector(
              key: const Key('button'),
              behavior: HitTestBehavior.opaque,
              onTap: () => buttonTaps++,
              child: const SizedBox(width: 100, height: 40),
            ),
            const Expanded(child: SizedBox.expand(key: Key('empty'))),
          ],
        ),
      ),
    ),
  );

  testWidgets('a tap on empty space closes the keyboard and keeps the text', (
    tester,
  ) async {
    await pump(tester);
    textA.text = '205';
    a.requestFocus();
    await tester.pump();
    expect(a.hasFocus, isTrue);

    await tester.tapAt(const Offset(300, 500));
    await tester.pump();

    expect(a.hasFocus, isFalse);
    expect(textA.text, '205');
  });

  testWidgets('tapping another field moves focus to it', (tester) async {
    await pump(tester);
    a.requestFocus();
    await tester.pump();

    await tester.tap(find.byKey(const Key('b')));
    await tester.pump();

    expect(b.hasFocus, isTrue);
    expect(a.hasFocus, isFalse);
  });

  testWidgets('a button gets its tap the first time, with a field focused', (
    tester,
  ) async {
    await pump(tester);
    a.requestFocus();
    await tester.pump();

    await tester.tap(find.byKey(const Key('button')));
    await tester.pump();

    expect(buttonTaps, 1);
  });
}
