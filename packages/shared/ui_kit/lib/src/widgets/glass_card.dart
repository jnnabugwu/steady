import 'package:shadcn_flutter/shadcn_flutter.dart';

import 'package:ui_kit/src/design_tokens.dart';
import 'package:ui_kit/src/steady_palette.dart';
import 'package:ui_kit/src/widgets/glass_paint.dart';

/// The surface colours a [GlassCard] uses.
enum GlassCardTint {
  /// The default frosted card: [SteadyColors.glassFill], a 1px
  /// [SteadyColors.glassBorder] border and the 1px
  /// [SteadyColors.glassHighlight] inner top highlight.
  glass,

  /// The coach card: [SteadyColors.coachCardFill] with a 1px
  /// [SteadyColors.coachCardBorder] border. The Pass 02 artboards draw it
  /// without the inner highlight, so it has none.
  coach,
}

/// The Pass 02 "Native Glass" card (§10): shadcn_flutter's [Card] with a
/// translucent fill, a 1px border, the [SteadyRadii.card] (28px) radius
/// and, for [GlassCardTint.glass], a 1px inner top highlight.
///
/// The glass look comes from fills and borders only. A [GlassCard] never
/// blurs what's behind it (no `BackdropFilter`), so a scrolling list of
/// cards stays cheap; the floating `GlassTabBar` is the one surface that
/// blurs (issue #64's performance note).
///
/// Inside a [SteadyFlatSections] it draws no card at all.
///
/// `SteadyCard` forwards here with its own 16px default padding, so
/// existing callers keep their layout.
class GlassCard extends StatelessWidget {
  /// Creates a glass card around [child]. [padding] defaults to 18 on all
  /// sides, the check-in card's padding on the Pass 02 artboard.
  const GlassCard({
    required this.child,
    this.padding,
    this.tint = GlassCardTint.glass,
    super.key,
  });

  /// The card's content.
  final Widget child;

  /// Space between the border and [child]. Defaults to 18 on all sides.
  final EdgeInsetsGeometry? padding;

  /// Which surface colours to use; [GlassCardTint.glass] by default.
  final GlassCardTint tint;

  @override
  Widget build(BuildContext context) {
    if (SteadyFlatSections.of(context)) return child;
    final (fill, border) = switch (tint) {
      GlassCardTint.glass => (
        context.steadyColors.glassFill,
        context.steadyColors.glassBorder,
      ),
      GlassCardTint.coach => (
        context.steadyColors.coachCardFill,
        context.steadyColors.coachCardBorder,
      ),
    };
    final card = Card(
      theme: CardTheme(
        filled: true,
        fillColor: fill,
        borderColor: border,
        borderWidth: 1,
        borderRadius: BorderRadius.circular(SteadyRadii.card),
        padding: padding ?? const EdgeInsets.all(18),
        // Explicitly no blur: cards render glass with fills, never with a
        // live backdrop blur.
        surfaceBlur: 0,
      ),
      child: child,
    );
    return switch (tint) {
      GlassCardTint.glass => CustomPaint(
        foregroundPainter: GlassHighlightPainter(
          radius: SteadyRadii.card,
          color: context.steadyColors.glassHighlight,
        ),
        child: card,
      ),
      GlassCardTint.coach => card,
    };
  }
}

/// Under this, a [GlassCard] is only its child: no fill, border or padding.
/// Today, Week and Groups have no cards (#492): what a feature draws in a
/// card elsewhere is a plain section there, and the screen spaces them.
class SteadyFlatSections extends InheritedWidget {
  /// Makes every [GlassCard] in [child] flat.
  const SteadyFlatSections({required super.child, super.key});

  /// The space between two sections.
  static const spacing = 32.0;

  /// The space between a section and the screen's edge.
  static const margin = 24.0;

  /// Whether cards in [context] are flat.
  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SteadyFlatSections>() != null;

  @override
  bool updateShouldNotify(SteadyFlatSections oldWidget) => false;
}
