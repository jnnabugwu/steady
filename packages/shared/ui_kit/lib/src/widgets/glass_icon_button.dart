import 'package:shadcn_flutter/shadcn_flutter.dart';

import 'package:ui_kit/src/design_tokens.dart';
import 'package:ui_kit/src/steady_palette.dart';
import 'package:ui_kit/src/widgets/glass_paint.dart';

/// A 44×44 round glass icon button (§10, Pass 02): the screen header's
/// import button. Fill [SteadyColors.glassControlFill], a 1px
/// [SteadyColors.glassControlBorder] border, a 1px inner top highlight and
/// a 20px [SteadyColors.textPrimary] icon.
///
/// Built on shadcn_flutter's [Clickable], which supplies the tap handling,
/// keyboard focus and focus outline. An icon alone says nothing to a
/// screen reader, so [semanticLabel] is required; it's announced as a
/// button with that label.
class GlassIconButton extends StatelessWidget {
  /// Creates a round glass button showing [icon]. A null [onPressed]
  /// disables it.
  const GlassIconButton({
    required this.icon,
    required this.semanticLabel,
    required this.onPressed,
    this.marked = false,
    super.key,
  });

  /// The diameter, and the touch target: 44pt, Apple's minimum.
  static const double size = 44;

  /// The glyph, drawn at 20px.
  final IconData icon;

  /// What the button does, for screen readers (e.g. "Import Cal AI PDF").
  final String semanticLabel;

  /// Called on tap. Null disables the button.
  final VoidCallback? onPressed;

  /// Whether a small tan stone sits on the icon: there's something new
  /// behind it (the notification center's bell, #480). Never a number and
  /// never red, so it isn't taken for iOS's own badge. Colour says nothing to
  /// a screen reader: say it in [semanticLabel] too.
  final bool marked;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return Semantics(
      container: true,
      button: true,
      enabled: enabled,
      label: semanticLabel,
      child: SizedBox.square(
        dimension: size,
        child: Clickable(
          enabled: enabled,
          onPressed: onPressed,
          mouseCursor: WidgetStatePropertyAll(
            enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
          ),
          decoration: WidgetStatePropertyAll(
            BoxDecoration(
              color: context.steadyColors.glassControlFill,
              shape: BoxShape.circle,
              border: Border.fromBorderSide(
                BorderSide(color: context.steadyColors.glassControlBorder),
              ),
            ),
          ),
          child: CustomPaint(
            // The artboard's highlight here is rgba(255,255,255,0.08), the
            // same value as glassBorder (cards use glassHighlight, 0.06).
            foregroundPainter: GlassHighlightPainter(
              radius: size / 2,
              color: context.steadyColors.glassBorder,
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: enabled
                      ? context.steadyColors.textPrimary
                      : context.steadyColors.textDisabled,
                ),
                if (marked)
                  Positioned(
                    top: 8,
                    right: 6,
                    child: Transform.rotate(
                      angle: -0.14,
                      child: SizedBox(
                        key: const Key('glassIconButtonMark'),
                        width: 16,
                        height: 11,
                        child: DecoratedBox(
                          decoration: ShapeDecoration(
                            color: context.steadyColors.caloriesEaten,
                            shape: OvalBorder(
                              side: BorderSide(
                                color: context.steadyColors.bgCard,
                                width: 2,
                                strokeAlign: BorderSide.strokeAlignOutside,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
