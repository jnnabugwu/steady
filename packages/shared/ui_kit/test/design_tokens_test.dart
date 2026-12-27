import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// WCAG 2.x relative luminance of an opaque colour.
double _luminance(Color c) {
  double channel(double v) =>
      v <= 0.04045 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b);
}

double _contrast(Color a, Color b) {
  final la = _luminance(a);
  final lb = _luminance(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  group('SteadyColors', () {
    // A glass card as it actually renders: the translucent fill over the
    // screen background.
    final glassOnScreen = Color.alphaBlend(
      SteadyColors.glassFill,
      SteadyColors.bgScreen,
    );

    test('textMuted meets WCAG AA (4.5:1) on the screen and on cards', () {
      expect(
        _contrast(SteadyColors.textMuted, SteadyColors.bgScreen),
        closeTo(5.37, 0.01),
      );
      expect(
        _contrast(SteadyColors.textMuted, glassOnScreen),
        closeTo(4.93, 0.01),
      );
      expect(
        _contrast(SteadyColors.textMuted, SteadyColors.bgCard),
        closeTo(4.91, 0.01),
      );
    });

    test('the macro swatches are clay, sage and butter (#232)', () {
      expect(SteadyColors.protein, const Color(0xFFD18F7E));
      expect(SteadyColors.carbs, const Color(0xFFA9B59A));
      expect(SteadyColors.fat, const Color(0xFFE3CB8C));
    });

    test('the coach card tokens are the teal tint at 0.10 and 0.28', () {
      expect(SteadyColors.coachCardFill, SteadyColors.accentTealTint(0.10));
      expect(SteadyColors.coachCardBorder, SteadyColors.accentTealTint(0.28));
    });
  });

  test('metricValue uses tabular figures', () {
    expect(
      SteadyType.metricValue.fontFeatures,
      contains(const FontFeature.tabularFigures()),
    );
  });

  test('corners are 4, 8, 16 or 32 (#490)', () {
    expect(
      [SteadyRadii.xs, SteadyRadii.sm, SteadyRadii.md, SteadyRadii.lg],
      [4, 8, 16, 32],
    );
  });

  testWidgets("on an iPhone shadcn's own corners land on the scale, and a "
      '44px button is a pill', (tester) async {
    late ThemeData theme;
    await tester.pumpWidget(
      ShadcnApp(
        theme: steadyTheme,
        home: Builder(
          builder: (context) {
            theme = Theme.of(context);
            return const SizedBox();
          },
        ),
      ),
    );
    expect(theme.radiusXs, closeTo(SteadyRadii.sm, 1e-9));
    expect(theme.radiusSm, closeTo(SteadyRadii.md, 1e-9));
    expect(theme.radiusLg, closeTo(SteadyRadii.lg, 1e-9));
    expect(theme.radiusMd, greaterThanOrEqualTo(44 / 2));
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('a dialog has card corners, and its buttons keep the '
      "app's", (tester) async {
    late double outside;
    late double inTitle;
    late double inAction;
    late double inFlexible;
    Widget probe(void Function(double) read) => Builder(
      builder: (context) {
        read(Theme.of(context).radius);
        return const SizedBox(width: 20, height: 20);
      },
    );
    await tester.pumpWidget(
      ShadcnApp(
        theme: steadyTheme,
        home: Column(
          children: [
            probe((r) => outside = r),
            SteadyAlertDialog(
              title: probe((r) => inTitle = r),
              actions: [
                probe((r) => inAction = r),
                Flexible(child: probe((r) => inFlexible = r)),
              ],
            ),
          ],
        ),
      ),
    );
    final surface = tester.widget<ModalContainer>(find.byType(ModalContainer));
    expect(surface.borderRadius, BorderRadius.circular(SteadyRadii.card));
    expect([inTitle, inAction, inFlexible], everyElement(outside));
  });

  testWidgets('SteadyCard renders its child', (tester) async {
    await tester.pumpWidget(
      const ShadcnApp(
        theme: steadyTheme,
        home: Center(child: SteadyCard(child: Text('Tonight'))),
      ),
    );
    expect(find.text('Tonight'), findsOneWidget);
  });

  test('Pass 02 is set in SF Pro: Display for the screen title, Text '
      'elsewhere, and the theme default is SF Pro Text', () {
    expect(SteadyType.headline.fontFamily, 'CupertinoSystemDisplay');
    for (final style in [
      SteadyType.cardTitle,
      SteadyType.metricValue,
      SteadyType.body,
      SteadyType.eyebrow,
    ]) {
      expect(style.fontFamily, 'CupertinoSystemText');
    }
    expect(steadyTheme.typography.sans.fontFamily, 'CupertinoSystemText');
  });
}
