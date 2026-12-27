import 'package:shadcn_flutter/shadcn_flutter.dart';

import 'package:ui_kit/src/design_tokens.dart';
import 'package:ui_kit/src/steady_palette.dart';
import 'package:ui_kit/src/widgets/floating_surface.dart';
import 'package:ui_kit/src/widgets/steady_landscape.dart';
import 'package:ui_kit/src/widgets/steady_tortoise.dart';

/// A sheet over the screen (#493): opaque, and the ground's color, so a
/// [SteadySheetScene] at its top stands on it.
class SteadySheet extends StatelessWidget {
  /// Creates the sheet around [child].
  const SteadySheet({required this.child, super.key});

  /// What's on it, from edge to edge.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.steadyColors;
    final radius = BorderRadius.circular(SteadyRadii.card);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.bgScreen,
        borderRadius: radius,
        boxShadow: [FloatingSurface.shadow(context)],
      ),
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(color: colors.glassBorder),
        ),
        child: ClipRRect(borderRadius: radius, child: child),
      ),
    );
  }
}

/// The small landscape at the top of a [SteadySheet]: a stack, Charles, and
/// [close] in the corner.
///
/// Only where [fits]: on a short iPhone, or with large text, what the sheet
/// is for needs the room.
class SteadySheetScene extends StatelessWidget {
  /// Creates the scene around [cairn].
  const SteadySheetScene({required this.cairn, required this.close, super.key});

  /// The stack, standing at the left.
  final Widget cairn;

  /// The button that closes the sheet.
  final Widget close;

  /// Whether there's room for one on this screen.
  static bool fits(BuildContext context) =>
      MediaQuery.sizeOf(context).height >= 780 &&
      MediaQuery.textScalerOf(context).scale(16) <= 16 * 1.2;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      SteadyLandscape(
        hillHeight: 48,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 16, 28, 0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [cairn, const SteadyTortoise(size: 48, stones: 0)],
          ),
        ),
      ),
      Positioned(top: 8, right: 8, child: close),
    ],
  );
}
