import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// The app wraps every screen in [DismissKeyboardOnTap] (#382); this checks
/// it with shadcn's own field, the one the screens use.
void main() {
  testWidgets('a tap outside a shadcn TextField closes the keyboard', (
    tester,
  ) async {
    final focus = FocusNode();
    final controller = TextEditingController(text: '205');
    addTearDown(focus.dispose);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      ShadcnApp(
        theme: steadyTheme,
        home: DismissKeyboardOnTap(
          child: Scaffold(
            child: Column(
              children: [
                TextField(
                  key: const Key('calories'),
                  controller: controller,
                  focusNode: focus,
                ),
                const Spacer(),
              ],
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('calories')));
    await tester.pump();
    expect(focus.hasFocus, isTrue);

    await tester.tapAt(const Offset(400, 500));
    await tester.pump();

    expect(focus.hasFocus, isFalse);
    expect(controller.text, '205');
  });
}
