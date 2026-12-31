import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

void main() {
  Widget host(Widget child, {bool reducedMotion = false}) => ShadcnApp(
    theme: steadyTheme,
    home: Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reducedMotion),
        child: Center(child: child),
      ),
    ),
  );

  TortoisePose pose(WidgetTester tester) =>
      tester.widget<PosedTortoise>(find.byType(PosedTortoise)).pose;
  bool visible(WidgetTester tester) =>
      tester.widget<Visibility>(find.byType(Visibility)).visible;

  group('ThinkingCharles', () {
    testWidgets('shows nothing for 300 ms, holding his place, then thinks', (
      tester,
    ) async {
      await tester.pumpWidget(host(const ThinkingCharles(thinking: true)));
      final place = tester.getRect(find.byType(ThinkingCharles));
      await tester.pump(const Duration(milliseconds: 299));
      expect(visible(tester), isFalse);
      await tester.pump(const Duration(milliseconds: 1));
      expect(visible(tester), isTrue);
      await tester.pump();
      await tester.pump(tortoiseThoughtIn);
      await tester.pump(const Duration(milliseconds: 100));
      expect(pose(tester).thought!.shown, 1);
      expect(pose(tester).headNod, lessThan(0));
      expect(tester.getRect(find.byType(ThinkingCharles)), place);
    });

    testWidgets('over, the bubble goes and he is calm: not happy, no blush', (
      tester,
    ) async {
      await tester.pumpWidget(host(const ThinkingCharles(thinking: true)));
      await tester.pump(SteadyLoading.delay);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpWidget(host(const ThinkingCharles(thinking: false)));
      while (tester.hasRunningAnimations) {
        expect(pose(tester).happy, isFalse);
        expect(pose(tester).cheeks, 0);
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(pose(tester), TortoisePose.rest);
      expect(visible(tester), isTrue);
    });

    testWidgets('work already over: calm at once', (tester) async {
      await tester.pumpWidget(host(const ThinkingCharles(thinking: false)));
      expect(visible(tester), isTrue);
      expect(pose(tester), TortoisePose.rest);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('with reduced motion he and the bubble are still', (
      tester,
    ) async {
      await tester.pumpWidget(
        host(const ThinkingCharles(thinking: true), reducedMotion: true),
      );
      await tester.pump(SteadyLoading.delay);
      await tester.pump();
      expect(pose(tester), tortoiseThinkingStill);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('screen readers skip him', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(host(const ThinkingCharles(thinking: false)));
      expect(find.bySemanticsLabel(RegExp('tortoise')), findsNothing);
      semantics.dispose();
    });
  });

  test('the dots light up in turn, three rounds to one of his', () {
    List<double> dots(double t) {
      final thought = tortoiseThinkingAt(t).thought!;
      return [thought.one, thought.two, thought.three];
    }

    for (var round = 0; round < 3; round++) {
      final start = 1.6 * round;
      expect(dots(start + .27).first, closeTo(1, 1e-9));
      expect(dots(start + .27)[2], closeTo(.25, 1e-9));
      expect(dots(start + .87)[2], closeTo(1, 1e-9));
    }
    for (var t = 0.0; t < 4.8; t += .05) {
      for (final dot in dots(t)) {
        expect(dot, inInclusiveRange(.25, 1));
      }
    }
  });

  group('ThinkingCharlesFace', () {
    CharlesFace face(WidgetTester tester) =>
        tester.widget<CharlesFace>(find.byType(CharlesFace));

    testWidgets('looks up and blinks slowly, after 300 ms', (tester) async {
      await tester.pumpWidget(host(const ThinkingCharlesFace()));
      await tester.pump(const Duration(milliseconds: 299));
      expect(face(tester).lookUp, 0);
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(face(tester).lookUp, greaterThan(7));
      expect(face(tester).eyeOpen, 1);
      await tester.pump(const Duration(seconds: 2));
      expect(face(tester).eyeOpen, lessThan(.1));
      expect(tester.takeException(), isNull);
    });

    testWidgets('with reduced motion he looks up and stays there', (
      tester,
    ) async {
      await tester.pumpWidget(
        host(const ThinkingCharlesFace(), reducedMotion: true),
      );
      await tester.pump(SteadyLoading.delay);
      await tester.pump();
      expect(face(tester).lookUp, greaterThan(0));
      expect(tester.hasRunningAnimations, isFalse);
    });
  });
}
