import 'package:shadcn_flutter/shadcn_flutter.dart';

import 'package:ui_kit/src/design_tokens.dart';
import 'package:ui_kit/src/steady_palette.dart';

/// Which of §10's three metric accent colors a metric widget uses (e.g.
/// [MetricAccentChip], `MetricTile`).
enum MetricAccent { caloriesEaten, caloriesBurned, steps }

/// The one place a [MetricAccent] maps to its §10 colours, so every metric
/// widget agrees on them.
extension MetricAccentColors on MetricAccent {
  /// The accent's full color in [colors], e.g. [SteadyColors.caloriesEaten].
  Color colorIn(SteadyPalette colors) => switch (this) {
    MetricAccent.caloriesEaten => colors.caloriesEaten,
    MetricAccent.caloriesBurned => colors.caloriesBurned,
    MetricAccent.steps => colors.steps,
  };

  /// The accent's ~35%-alpha variant for future or unlogged days, e.g.
  /// [SteadyColors.caloriesEatenDimmed].
  Color dimmedColorIn(SteadyPalette colors) => switch (this) {
    MetricAccent.caloriesEaten => colors.caloriesEatenDimmed,
    MetricAccent.caloriesBurned => colors.caloriesBurnedDimmed,
    MetricAccent.steps => colors.stepsDimmed,
  };
}

/// A small metric-accent chip (e.g. calories eaten/burned, steps), per §10's
/// bg.chip fill + per-metric accent color. [dimmed] renders the ~35%-alpha
/// variant §10 specifies for future/unlogged days.
///
/// **Tappable** with [onPressed] (#351): a chevron ends the chip, and the
/// tap target is 44 px tall (the chip itself stays as it was) and reads as a
/// button, named by [semanticLabel] or else [label].
///
/// [MetricAccentChip.neutral] is the same chip with no accent: a scale icon
/// in place of the dot, for weight, which has no colour (it isn't one of
/// §10's three metrics).
class MetricAccentChip extends StatelessWidget {
  const MetricAccentChip({
    required MetricAccent this.accent,
    required this.label,
    this.dimmed = false,
    this.onPressed,
    this.semanticLabel,
    super.key,
  });

  /// An uncoloured chip with a scale icon, for weight.
  const MetricAccentChip.neutral({
    required this.label,
    this.onPressed,
    this.semanticLabel,
    super.key,
  }) : accent = null,
       dimmed = false;

  /// The metric's colour, or `null` for the neutral chip.
  final MetricAccent? accent;
  final String label;
  final bool dimmed;

  /// Called when the chip is tapped, or `null` for a chip that isn't a
  /// button.
  final VoidCallback? onPressed;

  /// What a screen reader says for a tappable chip, e.g. "2,060 kcal eaten
  /// on Wed, Dec 9. Opens Eaten for that week." Defaults to [label].
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final tap = onPressed;
    final accent = this.accent;
    final color = accent == null
        ? null
        : (dimmed
              ? accent.dimmedColorIn(context.steadyColors)
              : accent.colorIn(context.steadyColors));
    final chip = DecoratedBox(
      decoration: BoxDecoration(
        color: context.steadyColors.bgChip,
        borderRadius: BorderRadius.circular(SteadyRadii.pill),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(10, 6, tap == null ? 10 : 6, 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (color != null)
              DecoratedBox(
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                child: const SizedBox(
                  width: steadyDotSize,
                  height: steadyDotSize,
                ),
              )
            else
              Icon(
                LucideIcons.scale,
                size: 14,
                color: context.steadyColors.textSecondary,
              ),
            const SizedBox(width: 6),
            Text(label, style: context.steadyType.eyebrow),
            if (tap != null) ...[
              const SizedBox(width: 2),
              Icon(
                LucideIcons.chevronRight,
                size: 14,
                color: context.steadyColors.textTertiary,
              ),
            ],
          ],
        ),
      ),
    );
    if (tap == null) return chip;
    return Semantics(
      button: true,
      label: semanticLabel ?? label,
      onTap: tap,
      child: ExcludeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: tap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Center(widthFactor: 1, child: chip),
          ),
        ),
      ),
    );
  }
}
