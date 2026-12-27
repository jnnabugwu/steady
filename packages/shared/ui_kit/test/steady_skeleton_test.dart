import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

import 'helpers/harness.dart';

Widget _host(Widget child, {bool disableAnimations = false}) => ShadcnApp(
  theme: steadyTheme,
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: disableAnimations),
    child: ColoredBox(
      color: SteadyColors.bgScreen,
      child: Center(child: SizedBox(width: 300, child: child)),
    ),
  ),
);

void main() {
  group('SteadySkeleton', () {
    testWidgets('box, line and circle take their sizes', (tester) async {
      await tester.pumpWidget(
        _host(
          const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SteadySkeleton.box(height: 40, key: Key('box')),
              SteadySkeleton.line(widthFactor: 0.5, key: Key('line')),
              SteadySkeleton.line(width: 120, height: 16, key: Key('fixed')),
              SteadySkeleton.circle(diameter: 24, key: Key('circle')),
            ],
          ),
        ),
      );
      expect(tester.getSize(find.byKey(const Key('box'))), const Size(300, 40));
      // Half the 300px width, one text line tall.
      expect(
        tester.getSize(find.byKey(const Key('line'))),
        const Size(150, SteadySkeleton.lineHeight),
      );
      expect(
        tester.getSize(find.byKey(const Key('fixed'))),
        const Size(120, 16),
      );
      expect(
        tester.getSize(find.byKey(const Key('circle'))),
        const Size(24, 24),
      );
    });

    testWidgets('the card form is a GlassCard with a title and its lines', (
      tester,
    ) async {
      await tester.pumpWidget(_host(const SteadySkeleton.card(lines: 3)));
      expect(find.byType(GlassCard), findsOneWidget);
      // The card itself, plus a title line and three text lines.
      expect(
        find.descendant(
          of: find.byType(GlassCard),
          matching: find.byType(SteadySkeleton),
        ),
        findsNWidgets(4),
      );
    });

    testWidgets('the card form holds a given child instead', (tester) async {
      await tester.pumpWidget(
        _host(
          const SteadySkeleton.card(
            child: Row(
              children: [
                SteadySkeleton.circle(diameter: 32),
                SizedBox(width: 12),
                Expanded(child: SteadySkeleton.line()),
              ],
            ),
          ),
        ),
      );
      expect(
        find.descendant(
          of: find.byType(GlassCard),
          matching: find.byType(SteadySkeleton),
        ),
        findsNWidgets(2),
      );
    });

    testWidgets('is hidden from screen readers, card content included', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        _host(
          const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Your week'),
              // A card skeleton whose child would otherwise be read.
              SteadySkeleton.card(child: Text('Placeholder')),
              SteadySkeleton.line(),
            ],
          ),
        ),
      );
      expect(find.bySemanticsLabel('Your week'), findsOneWidget);
      expect(find.bySemanticsLabel('Placeholder'), findsNothing);
      semantics.dispose();
    });

    testWidgets('shimmers: keeps asking for frames', (tester) async {
      await tester.pumpWidget(_host(const SteadySkeleton.card()));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.binding.hasScheduledFrame, isTrue);
      // A full sweep later it's still going.
      await tester.pump(SteadyShimmer.period);
      expect(tester.binding.hasScheduledFrame, isTrue);
    });

    testWidgets('is static with Reduce Motion on', (tester) async {
      await tester.pumpWidget(
        _host(const SteadySkeleton.card(), disableAnimations: true),
      );
      await tester.pump();
      expect(tester.binding.hasScheduledFrame, isFalse);
      // Turning Reduce Motion off starts the sweep.
      await tester.pumpWidget(_host(const SteadySkeleton.card()));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.binding.hasScheduledFrame, isTrue);
      // And on again stops it.
      await tester.pumpWidget(
        _host(const SteadySkeleton.card(), disableAnimations: true),
      );
      await tester.pump();
      expect(tester.binding.hasScheduledFrame, isFalse);
    });

    testWidgets('blocks under one SteadyShimmer share its sweep', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(
          const SteadyShimmer(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [SteadySkeleton.card(), SteadySkeleton.line()],
            ),
          ),
        ),
      );
      // One shimmer above everything: the card and the line don't bring
      // their own.
      expect(find.byType(SteadyShimmer), findsOneWidget);

      // On their own, each brings one.
      await tester.pumpWidget(
        _host(
          const Column(
            mainAxisSize: MainAxisSize.min,
            children: [SteadySkeleton.card(), SteadySkeleton.line()],
          ),
        ),
      );
      expect(find.byType(SteadyShimmer), findsNWidgets(2));
    });
  });

  group('SteadySkeleton goldens', skip: goldenSkip, () {
    Future<void> golden(
      WidgetTester tester,
      String name,
      Widget child, {
      Size size = const Size(320, 120),
      Duration at = Duration.zero,
    }) async {
      await loadGoldenFonts();
      await tester.pumpWidget(goldenFrame(size: size, child: child));
      await tester.pump(at);
      await expectLater(
        find.byKey(goldenKey),
        matchesGoldenFile(goldenPath('steady_skeleton_$name')),
      );
    }

    testWidgets('box', (tester) async {
      await golden(
        tester,
        'box',
        const Row(
          children: [
            Expanded(child: SteadySkeleton.box(height: 88)),
            SizedBox(width: 12),
            Expanded(child: SteadySkeleton.box(height: 88)),
          ],
        ),
      );
    }, variant: goldenLooks);

    testWidgets('line', (tester) async {
      await golden(
        tester,
        'line',
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SteadySkeleton.line(widthFactor: 0.4, height: 14),
            SizedBox(height: 14),
            SteadySkeleton.line(widthFactor: 0.92),
            SizedBox(height: 10),
            SteadySkeleton.line(widthFactor: 0.74),
            SizedBox(height: 10),
            SteadySkeleton.line(widthFactor: 0.84),
          ],
        ),
      );
    }, variant: goldenLooks);

    testWidgets('circle', (tester) async {
      await golden(
        tester,
        'circle',
        const Row(
          children: [
            SteadySkeleton.circle(diameter: 40),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SteadySkeleton.line(widthFactor: 0.5, height: 14),
                  SizedBox(height: 8),
                  SteadySkeleton.line(widthFactor: 0.8),
                ],
              ),
            ),
          ],
        ),
        size: const Size(320, 80),
      );
    }, variant: goldenLooks);

    testWidgets('card', (tester) async {
      await golden(
        tester,
        'card',
        const SteadySkeleton.card(lines: 3),
        size: const Size(320, 150),
      );
    }, variant: goldenLooks);

    testWidgets('mid-sweep', (tester) async {
      await golden(
        tester,
        'shimmer',
        const SteadySkeleton.card(lines: 3),
        size: const Size(320, 150),
        at: SteadyShimmer.period ~/ 2,
      );
    }, variant: goldenLooks);
  });
}
