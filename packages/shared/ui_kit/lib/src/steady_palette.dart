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
    required this.floatingFill,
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
    required this.boulder,
    required this.boulderTonight,
    required this.boulderQuiet,
    required this.onBoulder,
    required this.sky,
    required this.hill,
    required this.workout,
    required this.workoutDimmed,
    required this.onAccent,
    required this.scrim,
    required this.sheetScrim,
    required this.overlay,
    required this.placeholder,
    required this.shimmer,
    required this.shadow,
    required this.destructive,
    required this.glow,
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
    floatingFill: SteadyColors.floatingFill,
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
    boulder: SteadyColors.boulder,
    boulderTonight: SteadyColors.boulderTonight,
    boulderQuiet: SteadyColors.boulderQuiet,
    onBoulder: SteadyColors.onBoulder,
    sky: SteadyColors.sky,
    hill: SteadyColors.hill,
    workout: SteadyColors.workout,
    workoutDimmed: SteadyColors.workoutDimmed,
    onAccent: SteadyColors.bgBase,
    scrim: SteadyColors.scrim,
    sheetScrim: SteadyColors.sheetScrim,
    overlay: SteadyColors.overlay,
    placeholder: SteadyColors.glassFill,
    shimmer: SteadyColors.glassHighlight,
    shadow: SteadyColors.shadow,
    destructive: SteadyColors.destructive,
    glow: SteadyColors.glow,
  );

  /// The light palette (#488), from the "in the light" mockups. Cards are
  /// white on a pale ground, and lines and faint fills are ink instead of
  /// white. The metric colors are deeper than on dark so their numbers pass
  /// 4.5:1, and the check-in ladder runs the other way: the quieter the day,
  /// the paler its stone.
  static const light = SteadyPalette(
    bgBase: Color(0xFFE9EEEA),
    bgScreen: Color(0xFFF6F7F3),
    bgCard: Color(0xFFFFFFFF),
    bgChip: Color(0xFFEDF1ED),
    bgInput: Color(0xFFEAEFEB),
    bgInputAlt: Color(0xFFE1E8E3),
    borderSubtle: Color(0x1A15201E),
    borderSubtleStrong: Color(0x2415201E),
    glassFill: Color(0xBFFFFFFF),
    glassBorder: Color(0x1A15201E),
    glassHighlight: Color(0x00FFFFFF),
    glassControlFill: Color(0x0E15201E),
    glassControlBorder: Color(0x2415201E),
    floatingFill: Color(0xD9FFFFFF),
    coachCardFill: Color(0x1A1D665D),
    coachCardBorder: Color(0x471D665D),
    textPrimary: Color(0xFF15201E),
    textSecondary: Color(0xFF46534F),
    textTertiary: Color(0xFF53605C),
    textMuted: Color(0xFF5A6763),
    textDisabled: Color(0xFF98A39F),
    accentTeal: Color(0xFF1D665D),
    accentTealHover: Color(0xFF1D665D),
    caloriesEaten: Color(0xFF80591F),
    caloriesEatenDimmed: Color(0x5980591F),
    caloriesBurned: Color(0xFF7A5578),
    caloriesBurnedDimmed: Color(0x597A5578),
    steps: Color(0xFF38609A),
    stepsDimmed: Color(0x5938609A),
    protein: Color(0xFFB5654F),
    carbs: Color(0xFF74855E),
    fat: Color(0xFFA8852F),
    statusLogged: Color(0xFF3F857B),
    statusPartial: Color(0xFF96BFB7),
    statusSkipped: Color(0xFFDDE5E1),
    boulder: SteadyColors.boulder,
    boulderTonight: Color(0xFF8FA09C),
    boulderQuiet: Color(0xFFB3BCB9),
    onBoulder: SteadyColors.onBoulder,
    sky: Color(0xFFDCE8E6),
    hill: Color(0xFFC2D2CB),
    workout: Color(0xFF586840),
    workoutDimmed: Color(0x73586840),
    onAccent: Color(0xFFFFFFFF),
    scrim: Color(0x8015201E),
    sheetScrim: Color(0x6615201E),
    overlay: Color(0xFF15201E),
    placeholder: Color(0x1215201E),
    shimmer: Color(0xB3FFFFFF),
    shadow: Color(0x2915201E),
    destructive: Color(0xFFA04444),
    glow: Color(0x4D8FC4BC),
  );

  /// The colors [t] of the way from [a] to [b]: the fade at 6 PM (#489).
  static SteadyPalette lerp(SteadyPalette a, SteadyPalette b, double t) {
    if (t <= 0) return a;
    if (t >= 1) return b;
    Color mix(Color from, Color to) => Color.lerp(from, to, t)!;
    return SteadyPalette(
      bgBase: mix(a.bgBase, b.bgBase),
      bgScreen: mix(a.bgScreen, b.bgScreen),
      bgCard: mix(a.bgCard, b.bgCard),
      bgChip: mix(a.bgChip, b.bgChip),
      bgInput: mix(a.bgInput, b.bgInput),
      bgInputAlt: mix(a.bgInputAlt, b.bgInputAlt),
      borderSubtle: mix(a.borderSubtle, b.borderSubtle),
      borderSubtleStrong: mix(a.borderSubtleStrong, b.borderSubtleStrong),
      glassFill: mix(a.glassFill, b.glassFill),
      glassBorder: mix(a.glassBorder, b.glassBorder),
      glassHighlight: mix(a.glassHighlight, b.glassHighlight),
      glassControlFill: mix(a.glassControlFill, b.glassControlFill),
      glassControlBorder: mix(a.glassControlBorder, b.glassControlBorder),
      floatingFill: mix(a.floatingFill, b.floatingFill),
      coachCardFill: mix(a.coachCardFill, b.coachCardFill),
      coachCardBorder: mix(a.coachCardBorder, b.coachCardBorder),
      textPrimary: mix(a.textPrimary, b.textPrimary),
      textSecondary: mix(a.textSecondary, b.textSecondary),
      textTertiary: mix(a.textTertiary, b.textTertiary),
      textMuted: mix(a.textMuted, b.textMuted),
      textDisabled: mix(a.textDisabled, b.textDisabled),
      accentTeal: mix(a.accentTeal, b.accentTeal),
      accentTealHover: mix(a.accentTealHover, b.accentTealHover),
      caloriesEaten: mix(a.caloriesEaten, b.caloriesEaten),
      caloriesEatenDimmed: mix(a.caloriesEatenDimmed, b.caloriesEatenDimmed),
      caloriesBurned: mix(a.caloriesBurned, b.caloriesBurned),
      caloriesBurnedDimmed: mix(a.caloriesBurnedDimmed, b.caloriesBurnedDimmed),
      steps: mix(a.steps, b.steps),
      stepsDimmed: mix(a.stepsDimmed, b.stepsDimmed),
      protein: mix(a.protein, b.protein),
      carbs: mix(a.carbs, b.carbs),
      fat: mix(a.fat, b.fat),
      statusLogged: mix(a.statusLogged, b.statusLogged),
      statusPartial: mix(a.statusPartial, b.statusPartial),
      statusSkipped: mix(a.statusSkipped, b.statusSkipped),
      boulder: mix(a.boulder, b.boulder),
      boulderTonight: mix(a.boulderTonight, b.boulderTonight),
      boulderQuiet: mix(a.boulderQuiet, b.boulderQuiet),
      onBoulder: mix(a.onBoulder, b.onBoulder),
      sky: mix(a.sky, b.sky),
      hill: mix(a.hill, b.hill),
      workout: mix(a.workout, b.workout),
      workoutDimmed: mix(a.workoutDimmed, b.workoutDimmed),
      onAccent: mix(a.onAccent, b.onAccent),
      scrim: mix(a.scrim, b.scrim),
      sheetScrim: mix(a.sheetScrim, b.sheetScrim),
      overlay: mix(a.overlay, b.overlay),
      placeholder: mix(a.placeholder, b.placeholder),
      shimmer: mix(a.shimmer, b.shimmer),
      shadow: mix(a.shadow, b.shadow),
      destructive: mix(a.destructive, b.destructive),
      glow: mix(a.glow, b.glow),
    );
  }

  /// The palette for [brightness].
  static SteadyPalette forBrightness(Brightness brightness) =>
      brightness == Brightness.light ? light : dark;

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

  /// [SteadyColors.floatingFill].
  final Color floatingFill;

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

  /// [SteadyColors.boulder].
  final Color boulder;

  /// [SteadyColors.boulderTonight].
  final Color boulderTonight;

  /// [SteadyColors.boulderQuiet].
  final Color boulderQuiet;

  /// [SteadyColors.onBoulder].
  final Color onBoulder;

  /// [SteadyColors.sky].
  final Color sky;

  /// [SteadyColors.hill].
  final Color hill;

  /// [SteadyColors.workout].
  final Color workout;

  /// [SteadyColors.workoutDimmed].
  final Color workoutDimmed;

  /// Text and icons on [accentTeal].
  final Color onAccent;

  /// What dims the screen behind a dialog.
  final Color scrim;

  /// What dims the screen behind a sheet from the bottom.
  final Color sheetScrim;

  /// What faint lines and fills are a tint of ([overlayTint]): white on dark,
  /// ink on light.
  final Color overlay;

  /// A loading skeleton's blocks, and the faint place where a stone would be.
  final Color placeholder;

  /// The band that crosses a loading skeleton.
  final Color shimmer;

  /// The shadow under what floats: the tab bar, sheets and banners.
  final Color shadow;

  /// Text and buttons that delete something.
  final Color destructive;

  /// The soft light at the top of Today, fading to nothing.
  final Color glow;

  /// [SteadyColors.boulderTints]: the same in both looks.
  List<Color> get boulderTints => SteadyColors.boulderTints;

  /// [accentTeal] at the given [alpha].
  Color accentTealTint(double alpha) => accentTeal.withValues(alpha: alpha);

  /// [overlay] at the given [alpha].
  Color overlayTint(double alpha) => overlay.withValues(alpha: alpha);

  /// Whether this is the light or the dark palette.
  Brightness get brightness =>
      bgScreen.computeLuminance() > 0.5 ? Brightness.light : Brightness.dark;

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
    floatingFill,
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
    boulder,
    boulderTonight,
    boulderQuiet,
    onBoulder,
    workout,
    workoutDimmed,
    onAccent,
    scrim,
    sheetScrim,
    overlay,
    placeholder,
    shimmer,
    shadow,
    destructive,
    glow,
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
