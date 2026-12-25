import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

void main() {
  const cartoons = <String, Widget>{
    'MeditatingCharles': MeditatingCharles(size: 40),
    'TalkingCharles': TalkingCharles(size: 40),
    'CartoonDumbbell': CartoonDumbbell(size: 40),
    'CartoonSaladBowl': CartoonSaladBowl(size: 40),
    'CharlesFace': CharlesFace(size: 40),
  };

  for (final MapEntry(key: name, value: cartoon) in cartoons.entries) {
    testWidgets('$name is square, and screen readers skip it', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        ShadcnApp(
          theme: steadyTheme,
          home: Center(
            child: Semantics(
              container: true,
              label: 'beside it',
              child: cartoon,
            ),
          ),
        ),
      );
      expect(tester.getSize(find.byWidget(cartoon)), const Size.square(40));
      // Nothing of its own: the label around it is all there is.
      expect(tester.getSemantics(find.byWidget(cartoon)).label, 'beside it');
      expect(tester.takeException(), isNull);
      semantics.dispose();
    });
  }
}
