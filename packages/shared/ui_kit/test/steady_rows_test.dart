// The pieces of a screen with no cards (#492): rows, links, section titles,
// flat sections and the landscape.
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

import 'helpers/harness.dart';

void main() {
  Future<void> pump(WidgetTester tester, Widget child, {double text = 1}) =>
      tester.pumpWidget(
        harness(
          Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(text)),
              child: SizedBox(width: 340, child: child),
            ),
          ),
        ),
      );

  group('SteadyRow', () {
    testWidgets('is a button with a chevron only when it does something', (
      tester,
    ) async {
      var taps = 0;
      await pump(
        tester,
        SteadyRow(label: 'Eaten', value: '1,240 cal', onPressed: () => taps++),
      );
      expect(find.byIcon(LucideIcons.chevronRight), findsOneWidget);
      expect(
        tester.getSemantics(find.byType(SteadyRow)),
        isSemantics(label: 'Eaten\n1,240 cal', isButton: true),
      );
      await tester.tap(find.text('Eaten'));
      expect(taps, 1);

      await pump(tester, const SteadyRow(label: 'Eaten', value: '1,240 cal'));
      expect(find.byIcon(LucideIcons.chevronRight), findsNothing);
    });

    testWidgets('large text puts the value under the label, uncut', (
      tester,
    ) async {
      const row = SteadyRow(
        label: 'Weight trend',
        detail: 'No reading today',
        value: '164.2 lb',
      );
      await pump(tester, row);
      expect(
        tester.getTopLeft(find.text('164.2 lb')).dx,
        greaterThan(tester.getTopRight(find.text('Weight trend')).dx),
      );
      await pump(tester, row, text: 2.5);
      expect(
        tester.getTopLeft(find.text('164.2 lb')).dy,
        greaterThanOrEqualTo(
          tester.getBottomLeft(find.text('No reading today')).dy,
        ),
      );
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('a link is at least 44 px tall and says it is a button', (
    tester,
  ) async {
    var taps = 0;
    await pump(
      tester,
      Align(child: SteadyLink('Edit', onPressed: () => taps++)),
    );
    final size = tester.getSize(find.byType(SteadyLink));
    expect(size.height, greaterThanOrEqualTo(44));
    expect(size.width, greaterThanOrEqualTo(44));
    expect(
      tester.getSemantics(find.byType(SteadyLink)),
      isSemantics(label: 'Edit', isButton: true, isEnabled: true),
    );
    await tester.tap(find.byType(SteadyLink));
    expect(taps, 1);
  });

  testWidgets('a card in flat sections is only its child', (tester) async {
    const child = SizedBox(key: Key('child'), width: 100, height: 40);
    await pump(tester, const Align(child: GlassCard(child: child)));
    expect(find.byType(Card), findsOneWidget);

    await pump(
      tester,
      const SteadyFlatSections(
        child: Align(child: GlassCard(child: child)),
      ),
    );
    expect(find.byType(Card), findsNothing);
    expect(tester.getSize(find.byType(GlassCard)), const Size(100, 40));
  });

  testWidgets('the landscape is as tall as what stands in it, and the '
      'ground', (tester) async {
    await pump(
      tester,
      const Align(child: SteadyLandscape(child: SizedBox(height: 200))),
    );
    expect(
      tester.getSize(find.byType(SteadyLandscape)).height,
      200 + SteadyLandscape.groundDepth,
    );
  });
}
