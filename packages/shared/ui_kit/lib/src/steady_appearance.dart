import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:shadcn_flutter/shadcn_flutter.dart';

import 'package:ui_kit/src/steady_palette.dart';
import 'package:ui_kit/src/steady_theme.dart';

/// Everything that follows light or dark besides shadcn's own theme (#488):
/// the palette screens read, the status bar's text, and the buttons whose
/// shadcn colors only work on dark. The
/// app puts one around its whole surface, above every dialog and sheet
/// (`ShadcnApp`'s `surfaceBuilder`).
class SteadyAppearance extends StatelessWidget {
  const SteadyAppearance({
    required this.brightness,
    required this.child,
    this.palette,
    super.key,
  });

  final Brightness brightness;

  /// The colors to draw in, while [SteadyLook] fades between the two looks.
  /// [brightness]'s own when `null`.
  final SteadyPalette? palette;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final light = brightness == Brightness.light;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      // Named for its text: dark text on light, light text on dark.
      value: light ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light,
      child: SteadyPaletteScope(
        palette: palette ?? SteadyPalette.forBrightness(brightness),
        child: ComponentTheme<PrimaryButtonTheme>(
          data: light ? _lightPrimary : const PrimaryButtonTheme(),
          child: ComponentTheme<DestructiveButtonTheme>(
            data: light ? _lightDelete : const DestructiveButtonTheme(),
            child: child,
          ),
        ),
      ),
    );
  }

  /// shadcn draws a disabled button in the muted text color: quiet on dark,
  /// but on light it's dark enough to look like it can be tapped.
  static final _lightPrimary = PrimaryButtonTheme(
    decoration: (context, states, value) =>
        states.contains(WidgetState.disabled)
        ? _filled(value, SteadyPalette.light.bgInputAlt)
        : value,
    textStyle: (context, states, value) => states.contains(WidgetState.disabled)
        ? value.copyWith(color: SteadyPalette.light.textMuted)
        : value,
    iconTheme: (context, states, value) => states.contains(WidgetState.disabled)
        ? value.copyWith(color: SteadyPalette.light.textMuted)
        : value,
  );

  /// shadcn draws a delete button's white label on half-strength red, which
  /// can't be read over white. In light the red is solid.
  static final _lightDelete = DestructiveButtonTheme(
    decoration: (context, states, value) =>
        states.contains(WidgetState.disabled)
        ? value
        : _filled(value, SteadyPalette.light.destructive),
  );

  static Decoration _filled(Decoration decoration, Color color) =>
      decoration is BoxDecoration
      ? decoration.copyWith(color: color)
      : decoration;
}

/// Builds an app in [brightness], fading from one look to the other over
/// [fade] when it changes (#489). [Duration.zero] changes at once, and so
/// does the first build.
///
/// [builder] gets the theme for the app and what to wrap its surface in
/// (`ShadcnApp`'s `surfaceBuilder`).
class SteadyLook extends StatelessWidget {
  const SteadyLook({
    required this.brightness,
    required this.fade,
    required this.builder,
    super.key,
  });

  /// How long the change at 6 PM takes. Any slower and text is hard to read
  /// halfway through.
  static const fadeDuration = Duration(seconds: 1);

  final Brightness brightness;
  final Duration fade;
  final Widget Function(
    BuildContext context,
    ThemeData theme,
    Widget Function(BuildContext context, Widget child) surface,
  )
  builder;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    // 0 is light, 1 is dark.
    tween: Tween(end: brightness == Brightness.light ? 0 : 1),
    duration: fade,
    curve: Curves.easeInOut,
    builder: (context, dark, _) {
      final theme = dark <= 0
          ? steadyLightTheme
          : dark >= 1
          ? steadyTheme
          : ThemeData.lerp(steadyLightTheme, steadyTheme, dark);
      return builder(
        context,
        theme,
        (context, child) => SteadyAppearance(
          brightness: dark < 0.5 ? Brightness.light : Brightness.dark,
          palette: SteadyPalette.lerp(
            SteadyPalette.light,
            SteadyPalette.dark,
            dark,
          ),
          // ShadcnApp animates its theme by itself, which would leave the
          // page behind its own text. Only the colors: its scaling stays.
          child: Theme(
            data: Theme.of(context)
                .copyWith(colorScheme: () => theme.colorScheme),
            child: child,
          ),
        ),
      );
    },
  );
}

/// Draws [child] in the dark colors whatever the app is showing: the pictures
/// people share (the Story card, the week card, a sticker) and the camera
/// screens, which keep one look.
class SteadyAlwaysDark extends StatelessWidget {
  const SteadyAlwaysDark({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = steadyTheme.colorScheme;
    return SteadyAppearance(
      brightness: Brightness.dark,
      child: Theme(
        // Only the colors: the app's scaling stays.
        data: Theme.of(context).copyWith(colorScheme: () => colors),
        child: DefaultTextStyle.merge(
          style: TextStyle(color: colors.foreground),
          child: IconTheme.merge(
            data: IconThemeData(color: colors.foreground),
            child: child,
          ),
        ),
      ),
    );
  }
}
