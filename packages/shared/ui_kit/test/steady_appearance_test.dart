import 'dart:math' as math;

import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// WCAG 2.x relative luminance of an opaque color.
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

Widget _app(Brightness look, Widget home) => ShadcnApp(
  theme: look == Brightness.light ? steadyLightTheme : steadyTheme,
  surfaceBuilder: (context, child) =>
      SteadyAppearance(brightness: look, child: child),
  home: home,
);

void main() {
  for (final look in Brightness.values) {
    group('the ${look.name} palette', () {
      final c = SteadyPalette.forBrightness(look);
      Color on(Color fill, Color under) => Color.alphaBlend(fill, under);
      final glass = on(c.glassFill, c.bgScreen);
      final surfaces = {
        'the screen': c.bgScreen,
        'its canvas': c.bgBase,
        'a dialog': c.bgCard,
        'a chip': c.bgChip,
        'a field': c.bgInput,
        'a card': glass,
        'the coach card': on(c.coachCardFill, c.bgScreen),
      };
      final controls = {
        'a control on the screen': on(c.glassControlFill, c.bgScreen),
        'a control on a card': on(c.glassControlFill, glass),
        'a control on a dialog': on(c.glassControlFill, c.bgCard),
      };
      final text = {
        'textPrimary': c.textPrimary,
        'textSecondary': c.textSecondary,
        'textTertiary': c.textTertiary,
        'accentTeal': c.accentTeal,
        'accentTealHover': c.accentTealHover,
        'caloriesEaten': c.caloriesEaten,
        'caloriesBurned': c.caloriesBurned,
        'steps': c.steps,
        'workout': c.workout,
      };

      void readable(String what, Color ink, String where, Color fill) => expect(
        _contrast(ink, fill),
        greaterThanOrEqualTo(4.5),
        reason: '$what on $where, in ${look.name}',
      );

      test('is ${look.name}', () => expect(c.brightness, look));

      test('text meets 4.5:1 on every surface it sits on', () {
        for (final MapEntry(key: what, value: ink) in text.entries) {
          for (final MapEntry(key: where, value: fill) in {
            ...surfaces,
            ...controls,
          }.entries) {
            readable(what, ink, where, fill);
          }
        }
        // Never drawn on a control's fill.
        for (final MapEntry(key: where, value: fill) in surfaces.entries) {
          readable('textMuted', c.textMuted, where, fill);
          readable('destructive', c.destructive, where, fill);
        }
      });

      test('a label meets 4.5:1 on teal, and a selected tab on its pill', () {
        readable('onAccent', c.onAccent, 'teal', c.accentTeal);
        readable(
          'accentTealHover',
          c.accentTealHover,
          'the tab pill',
          on(c.accentTealTint(0.18), on(c.tabBarFill, c.bgScreen)),
        );
      });

      test('words can be read over the landscape', () {
        for (final (where, fill) in [('sky', c.sky), ('hill', c.hill)]) {
          readable('textPrimary', c.textPrimary, where, fill);
          readable('textSecondary', c.textSecondary, where, fill);
        }
        readable('accentTealHover', c.accentTealHover, 'sky', c.sky);
      });

      test('the check-in ladder steps away from the card, quietest last', () {
        final ladder = [
          for (final stone in [
            c.statusLogged,
            c.statusPartial,
            c.statusSkipped,
          ])
            _contrast(stone, glass),
        ];
        expect(ladder[0], greaterThan(ladder[1]));
        expect(ladder[1], greaterThan(ladder[2]));
        expect(ladder[0], greaterThanOrEqualTo(3));
      });

      test('a boulder stands out from the card, and a number on it', () {
        // 3:1 for a shape that says something (WCAG 1.4.11): its face on
        // dark, its shaded underside on light.
        final light = look == Brightness.light;
        for (final (name, grey) in [
          ('boulder', c.boulder),
          ('boulderTonight', c.boulderTonight),
        ]) {
          final edge = light
              ? Color.from(
                  alpha: 1,
                  red: grey.r * .58,
                  green: grey.g * .58,
                  blue: grey.b * .58,
                )
              : grey;
          expect(_contrast(edge, glass), greaterThanOrEqualTo(3), reason: name);
        }
        readable('onBoulder', c.onBoulder, 'a boulder', c.boulder);
      });

      testWidgets('a delete button can be read', (tester) async {
        await tester.pumpWidget(
          _app(
            look,
            Center(
              child: DestructiveButton(
                onPressed: () {},
                child: const Text('Delete'),
              ),
            ),
          ),
        );
        final button = tester.widget<OverflowDecoratedBox>(
          find.descendant(
            of: find.byType(DestructiveButton),
            matching: find.byType(OverflowDecoratedBox),
          ),
        );
        final fill = (button.decoration as BoxDecoration).color!;
        final label = DefaultTextStyle.of(tester.element(find.text('Delete')))
            .style
            .color!;
        readable('the label', label, 'a delete button', on(fill, c.bgCard));
      });

      testWidgets("the status bar's text follows it", (tester) async {
        await tester.pumpWidget(_app(look, const SizedBox.expand()));
        final region = tester.widget<AnnotatedRegion<SystemUiOverlayStyle>>(
          find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
        );
        // iOS reads statusBarBrightness: what's behind the text.
        expect(region.value.statusBarBrightness, look);
      });

      testWidgets('a dialog gets it too', (tester) async {
        late SteadyPalette seen;
        await tester.pumpWidget(
          _app(
            look,
            Builder(
              builder: (context) => PrimaryButton(
                onPressed: () => showOverlay<void>(
                  context,
                  const DialogConfiguration(),
                  builder: (context) {
                    seen = context.steadyColors;
                    return const SizedBox();
                  },
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();
        expect(seen, c);
      });
    });
  }

  testWidgets('in light a disabled button is pale, and can be read', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        Brightness.light,
        const Center(child: PrimaryButton(child: Text('Estimate'))),
      ),
    );
    final button = tester.widget<OverflowDecoratedBox>(
      find.descendant(
        of: find.byType(PrimaryButton),
        matching: find.byType(OverflowDecoratedBox),
      ),
    );
    final fill = (button.decoration as BoxDecoration).color!;
    final label = DefaultTextStyle.of(tester.element(find.text('Estimate')))
        .style
        .color!;
    expect(_contrast(fill, SteadyPalette.light.bgScreen), lessThan(1.5));
    expect(_contrast(label, fill), greaterThanOrEqualTo(4.5));
  });

  testWidgets('SteadyAlwaysDark stays dark in a light app', (tester) async {
    late SteadyPalette colors;
    late ThemeData theme;
    late ThemeData outside;
    late Color? text;
    await tester.pumpWidget(
      _app(
        Brightness.light,
        Builder(
          builder: (context) {
            outside = Theme.of(context);
            return SteadyAlwaysDark(
              child: Builder(
                builder: (context) {
                  colors = context.steadyColors;
                  theme = Theme.of(context);
                  text = DefaultTextStyle.of(context).style.color;
                  return const SizedBox();
                },
              ),
            );
          },
        ),
      ),
    );
    expect(outside.colorScheme.brightness, Brightness.light);
    expect(colors, SteadyPalette.dark);
    expect(theme.colorScheme, steadyTheme.colorScheme);
    expect(theme.radius, outside.radius);
    expect(text, SteadyPalette.dark.textPrimary);
  });

  test('the fade between the looks starts at one and ends at the other', () {
    const light = SteadyPalette.light;
    const dark = SteadyPalette.dark;
    expect(SteadyPalette.lerp(light, dark, 0), light);
    expect(SteadyPalette.lerp(light, dark, 1), dark);
    final half = SteadyPalette.lerp(light, dark, 0.5);
    expect(half.bgScreen, Color.lerp(light.bgScreen, dark.bgScreen, 0.5));
    expect(half.glow, Color.lerp(light.glow, dark.glow, 0.5));
  });
}
