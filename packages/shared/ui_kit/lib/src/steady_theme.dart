import 'package:shadcn_flutter/shadcn_flutter.dart';

import 'package:ui_kit/src/design_tokens.dart';

/// Steady's `shadcn_flutter` [ThemeData], built from the tokens in
/// [SteadyColors]/[SteadyType]/[SteadyRadii] (design source:
/// `docs/steady_product_overview.md` §10, Pass 02). Dark-mode only — the design
/// handoff defines no light variant.
const steadyTheme = ThemeData(
  colorScheme: ColorScheme(
    brightness: Brightness.dark,
    background: SteadyColors.bgScreen,
    foreground: SteadyColors.textPrimary,
    card: SteadyColors.bgCard,
    cardForeground: SteadyColors.textPrimary,
    popover: SteadyColors.bgCard,
    popoverForeground: SteadyColors.textPrimary,
    primary: SteadyColors.accentTeal,
    primaryForeground: SteadyColors.bgBase,
    secondary: SteadyColors.bgInputAlt,
    secondaryForeground: SteadyColors.textPrimary,
    muted: SteadyColors.bgChip,
    mutedForeground: SteadyColors.textMuted,
    accent: SteadyColors.bgInputAlt,
    accentForeground: SteadyColors.textPrimary,
    // Not specified by §10 — the product's logging-status ladder is
    // deliberately single-hue with no red (no "shame" visuals), so there's
    // no design-spec destructive color to draw from. This is a reasonable
    // framework default (e.g. a delete confirmation still needs *some*
    // color) rather than a value transcribed from the design doc.
    destructive: Color(0xFFB05C5C),
    border: SteadyColors.borderSubtle,
    input: SteadyColors.bgInput,
    ring: SteadyColors.accentTeal,
    chart1: SteadyColors.caloriesEaten,
    chart2: SteadyColors.caloriesBurned,
    chart3: SteadyColors.steps,
    chart4: SteadyColors.accentTeal,
    chart5: SteadyColors.textMuted,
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
  typography: Typography.geist(
    sans: TextStyle(
      fontFamily: SteadyType.fontFamily,
      fontFamilyFallback: SteadyType.fontFamilyFallback,
    ),
  ),
);
