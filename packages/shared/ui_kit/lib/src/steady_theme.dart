import 'package:shadcn_flutter/shadcn_flutter.dart';

import 'package:ui_kit/src/design_tokens.dart';
import 'package:ui_kit/src/steady_palette.dart';

/// Steady's `shadcn_flutter` [ThemeData] in the dark palette, built from the
/// tokens in [SteadyColors]/[SteadyType]/[SteadyRadii] (design source:
/// `docs/steady_product_overview.md` §10, Pass 02).
final ThemeData steadyTheme = _themeFor(SteadyPalette.dark, Brightness.dark);

/// The same theme in the light palette (#488).
final ThemeData steadyLightTheme = _themeFor(
  SteadyPalette.light,
  Brightness.light,
);
ThemeData _themeFor(SteadyPalette colors, Brightness brightness) => ThemeData(
  colorScheme: ColorScheme(
    brightness: brightness,
    background: colors.bgScreen,
    foreground: colors.textPrimary,
    card: colors.bgCard,
    cardForeground: colors.textPrimary,
    popover: colors.bgCard,
    popoverForeground: colors.textPrimary,
    primary: colors.accentTeal,
    primaryForeground: colors.onAccent,
    secondary: colors.bgInputAlt,
    secondaryForeground: colors.textPrimary,
    muted: colors.bgChip,
    mutedForeground: colors.textMuted,
    accent: colors.bgInputAlt,
    accentForeground: colors.textPrimary,
    destructive: colors.destructive,
    border: colors.borderSubtle,
    input: colors.bgInput,
    ring: colors.accentTeal,
    chart1: colors.caloriesEaten,
    chart2: colors.caloriesBurned,
    chart3: colors.steps,
    chart4: colors.accentTeal,
    chart5: colors.textMuted,
  ),
  // shadcn_flutter's `radius` is a multiplier, not a px value. In 0.0.55:
  // radiusXs = r*4, Sm = r*8, Md = r*12, Lg = r*16, Xl = r*20, Xxl = r*24.
  //
  // On a phone ShadcnApp multiplies it by 1.25 (AdaptiveScaling.mobile), so
  // this is divided by that to end at 2 there. 2 puts Xs, Sm and Lg on the
  // corner scale (8, 16 and 32). Buttons and text fields read Md, 24, which
  // is a full pill up to 48px tall, so a 44px button looks the same as one
  // at SteadyRadii.pill. What would show an off-scale corner sets its own: a
  // text field with several lines passes SteadyRadii.textArea, and a dialog
  // (Xxl) is a SteadyAlertDialog.
  radius: SteadyRadii.lg / 16 / 1.25,
  typography: const Typography.geist(
    sans: TextStyle(
      fontFamily: SteadyType.fontFamily,
      fontFamilyFallback: SteadyType.fontFamilyFallback,
    ),
  ),
);
