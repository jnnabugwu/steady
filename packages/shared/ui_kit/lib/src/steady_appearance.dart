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
    super.key,
  });

  final Brightness brightness;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final light = brightness == Brightness.light;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      // Named for its text: dark text on light, light text on dark.
      value: light ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light,
      child: SteadyPaletteScope(
        palette: SteadyPalette.forBrightness(brightness),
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
