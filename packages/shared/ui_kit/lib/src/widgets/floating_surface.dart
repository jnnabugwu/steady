import 'package:shadcn_flutter/shadcn_flutter.dart';

import 'package:ui_kit/src/steady_palette.dart';

/// What the boxes that float over a screen share (an announcement, the undo
/// banners, a sheet), with [SteadyPalette.floatingFill].
abstract final class FloatingSurface {
  /// The backdrop blur's sigma (CSS `blur(28px)`; CSS blur takes the
  /// Gaussian's standard deviation, as `ImageFilter.blur` does).
  static const double blurSigma = 28;

  /// The box's drop shadow.
  static BoxShadow shadow(BuildContext context) => BoxShadow(
    color: context.steadyColors.shadow,
    offset: const Offset(0, 12),
    blurRadius: 32,
  );
}
