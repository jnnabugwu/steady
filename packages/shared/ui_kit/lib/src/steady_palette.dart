import 'package:flutter/foundation.dart' show listEquals;
import 'package:shadcn_flutter/shadcn_flutter.dart';

import 'package:ui_kit/src/design_tokens.dart';

/// The colors a screen is drawn in (#488). Screens read them with
/// `context.steadyColors`, never from [SteadyColors], so they follow the
/// theme. What each one is for is documented on [SteadyColors].
///
/// Drawings keep one look whatever the theme is, so Charles, the cartoons and
/// the stickers still read [SteadyColors].
@immutable
class SteadyPalette {
  const SteadyPalette({
    required this.bgBase,
    required this.bgScreen,
    required this.bgCard,
    required this.bgChip,
    required this.bgInput,
    required this.bgInputAlt,
    required this.borderSubtle,
    required this.borderSubtleStrong,
    required this.glassFill,
    required this.glassBorder,
    required this.glassHighlight,
    required this.glassControlFill,
    required this.glassControlBorder,
    required this.tabBarFill,
    required this.coachCardFill,
    required this.coachCardBorder,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.textMuted,
    required this.textDisabled,
    required this.accentTeal,
    required this.accentTealHover,
    required this.caloriesEaten,
    required this.caloriesEatenDimmed,
    required this.caloriesBurned,
    required this.caloriesBurnedDimmed,
    required this.steps,
    required this.stepsDimmed,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.statusLogged,
    required this.statusPartial,
    required this.statusSkipped,
    required this.workout,
    required this.workoutDimmed,
  });

  /// The dark palette: [SteadyColors]' values.
  static const dark = SteadyPalette(
    bgBase: SteadyColors.bgBase,
    bgScreen: SteadyColors.bgScreen,
    bgCard: SteadyColors.bgCard,
    bgChip: SteadyColors.bgChip,
    bgInput: SteadyColors.bgInput,
    bgInputAlt: SteadyColors.bgInputAlt,
    borderSubtle: SteadyColors.borderSubtle,
    borderSubtleStrong: SteadyColors.borderSubtleStrong,
    glassFill: SteadyColors.glassFill,
    glassBorder: SteadyColors.glassBorder,
    glassHighlight: SteadyColors.glassHighlight,
    glassControlFill: SteadyColors.glassControlFill,
    glassControlBorder: SteadyColors.glassControlBorder,
    tabBarFill: SteadyColors.tabBarFill,
    coachCardFill: SteadyColors.coachCardFill,
    coachCardBorder: SteadyColors.coachCardBorder,
    textPrimary: SteadyColors.textPrimary,
    textSecondary: SteadyColors.textSecondary,
    textTertiary: SteadyColors.textTertiary,
    textMuted: SteadyColors.textMuted,
    textDisabled: SteadyColors.textDisabled,
    accentTeal: SteadyColors.accentTeal,
    accentTealHover: SteadyColors.accentTealHover,
    caloriesEaten: SteadyColors.caloriesEaten,
    caloriesEatenDimmed: SteadyColors.caloriesEatenDimmed,
    caloriesBurned: SteadyColors.caloriesBurned,
    caloriesBurnedDimmed: SteadyColors.caloriesBurnedDimmed,
    steps: SteadyColors.steps,
    stepsDimmed: SteadyColors.stepsDimmed,
    protein: SteadyColors.protein,
    carbs: SteadyColors.carbs,
    fat: SteadyColors.fat,
    statusLogged: SteadyColors.statusLogged,
    statusPartial: SteadyColors.statusPartial,
    statusSkipped: SteadyColors.statusSkipped,
    workout: SteadyColors.workout,
    workoutDimmed: SteadyColors.workoutDimmed,
  );

  /// The palette for [context]: the nearest [SteadyPaletteScope]'s, or
  /// [dark].
  static SteadyPalette of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<SteadyPaletteScope>()
          ?.palette ??
      dark;

  /// [SteadyColors.bgBase].
  final Color bgBase;

  /// [SteadyColors.bgScreen].
  final Color bgScreen;

  /// [SteadyColors.bgCard].
  final Color bgCard;

  /// [SteadyColors.bgChip].
  final Color bgChip;

  /// [SteadyColors.bgInput].
  final Color bgInput;

  /// [SteadyColors.bgInputAlt].
  final Color bgInputAlt;

  /// [SteadyColors.borderSubtle].
  final Color borderSubtle;

  /// [SteadyColors.borderSubtleStrong].
  final Color borderSubtleStrong;

  /// [SteadyColors.glassFill].
  final Color glassFill;

  /// [SteadyColors.glassBorder].
  final Color glassBorder;

  /// [SteadyColors.glassHighlight].
  final Color glassHighlight;

  /// [SteadyColors.glassControlFill].
  final Color glassControlFill;

  /// [SteadyColors.glassControlBorder].
  final Color glassControlBorder;

  /// [SteadyColors.tabBarFill].
  final Color tabBarFill;

  /// [SteadyColors.coachCardFill].
  final Color coachCardFill;

  /// [SteadyColors.coachCardBorder].
  final Color coachCardBorder;

  /// [SteadyColors.textPrimary].
  final Color textPrimary;

  /// [SteadyColors.textSecondary].
  final Color textSecondary;

  /// [SteadyColors.textTertiary].
  final Color textTertiary;

  /// [SteadyColors.textMuted].
  final Color textMuted;

  /// [SteadyColors.textDisabled].
  final Color textDisabled;

  /// [SteadyColors.accentTeal].
  final Color accentTeal;

  /// [SteadyColors.accentTealHover].
  final Color accentTealHover;

  /// [SteadyColors.caloriesEaten].
  final Color caloriesEaten;

  /// [SteadyColors.caloriesEatenDimmed].
  final Color caloriesEatenDimmed;

  /// [SteadyColors.caloriesBurned].
  final Color caloriesBurned;

  /// [SteadyColors.caloriesBurnedDimmed].
  final Color caloriesBurnedDimmed;

  /// [SteadyColors.steps].
  final Color steps;

  /// [SteadyColors.stepsDimmed].
  final Color stepsDimmed;

  /// [SteadyColors.protein].
  final Color protein;

  /// [SteadyColors.carbs].
  final Color carbs;

  /// [SteadyColors.fat].
  final Color fat;

  /// [SteadyColors.statusLogged].
  final Color statusLogged;

  /// [SteadyColors.statusPartial].
  final Color statusPartial;

  /// [SteadyColors.statusSkipped].
  final Color statusSkipped;

  /// [SteadyColors.workout].
  final Color workout;

  /// [SteadyColors.workoutDimmed].
  final Color workoutDimmed;

  /// [accentTeal] at the given [alpha].
  Color accentTealTint(double alpha) => accentTeal.withValues(alpha: alpha);

  List<Color> get _all => [
    bgBase,
    bgScreen,
    bgCard,
    bgChip,
    bgInput,
    bgInputAlt,
    borderSubtle,
    borderSubtleStrong,
    glassFill,
    glassBorder,
    glassHighlight,
    glassControlFill,
    glassControlBorder,
    tabBarFill,
    coachCardFill,
    coachCardBorder,
    textPrimary,
    textSecondary,
    textTertiary,
    textMuted,
    textDisabled,
    accentTeal,
    accentTealHover,
    caloriesEaten,
    caloriesEatenDimmed,
    caloriesBurned,
    caloriesBurnedDimmed,
    steps,
    stepsDimmed,
    protein,
    carbs,
    fat,
    statusLogged,
    statusPartial,
    statusSkipped,
    workout,
    workoutDimmed,
  ];

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SteadyPalette && listEquals(_all, other._all);

  @override
  int get hashCode => Object.hashAll(_all);
}

/// Gives everything under it [palette].
class SteadyPaletteScope extends InheritedWidget {
  const SteadyPaletteScope({
    required this.palette,
    required super.child,
    super.key,
  });

  final SteadyPalette palette;

  @override
  bool updateShouldNotify(SteadyPaletteScope oldWidget) =>
      palette != oldWidget.palette;
}

/// [SteadyType]'s text styles, in a palette's colors.
@immutable
class SteadyTextStyles {
  const SteadyTextStyles(this._palette);

  final SteadyPalette _palette;

  /// [SteadyType.headline].
  TextStyle get headline =>
      SteadyType.headline.copyWith(color: _palette.textPrimary);

  /// [SteadyType.cardTitle].
  TextStyle get cardTitle =>
      SteadyType.cardTitle.copyWith(color: _palette.textPrimary);

  /// [SteadyType.metricValue].
  TextStyle get metricValue =>
      SteadyType.metricValue.copyWith(color: _palette.textPrimary);

  /// [SteadyType.body].
  TextStyle get body => SteadyType.body.copyWith(color: _palette.textSecondary);

  /// [SteadyType.eyebrow].
  TextStyle get eyebrow =>
      SteadyType.eyebrow.copyWith(color: _palette.textMuted);
}

/// How a screen reads its colors and text styles.
extension SteadyThemeContext on BuildContext {
  /// The colors to draw in.
  SteadyPalette get steadyColors => SteadyPalette.of(this);

  /// The text styles, in those colors.
  SteadyTextStyles get steadyType => SteadyTextStyles(steadyColors);
}
