import 'dart:ui' show ImageFilter;

import 'package:shadcn_flutter/shadcn_flutter.dart';

import 'package:ui_kit/src/design_tokens.dart';
import 'package:ui_kit/src/steady_palette.dart';
import 'package:ui_kit/src/widgets/glass_paint.dart';

/// One destination in a [GlassTabBar].
@immutable
class GlassTabItem {
  /// Creates a tab with an [icon] and a [label].
  const GlassTabItem({required this.icon, required this.label});

  /// The tab's glyph, drawn at 22px.
  final IconData icon;

  /// The tab's name, shown at 10px under the icon and announced to screen
  /// readers.
  final String label;
}

/// The Pass 02 floating pill navigation bar (§10): 64px tall, a full pill
/// ([SteadyRadii.tabBar]), [SteadyColors.tabBarFill] over a 28px backdrop
/// blur, a 1px [SteadyColors.glassControlBorder] border, a 1px inner top
/// highlight and a `0 12 32` black shadow at 0.45.
///
/// This is the only Native Glass widget with a live `BackdropFilter`: one
/// small, fixed blur region is cheap, where blurring every card in a
/// scrolling list is not (issue #64). Cards fake the glass with fills.
///
/// The items share the width equally with 4px gaps inside 6px of padding;
/// the selected one sits in a teal tint pill (0.18) with its icon and
/// label in [SteadyColors.accentTealHover]. Every item is at least 44pt
/// tall (50pt at the 64px bar height), Apple's minimum touch target.
///
/// The bar is self-contained and has no idea where it sits: [margin]
/// (default 18 left, right and bottom, as on the artboard) insets it from
/// whatever the caller places it in, typically the bottom of a `Stack`
/// over the scrolling content. Tapping any tab, the selected one included,
/// calls [onSelected], so the app layer can treat a re-tap as "scroll to
/// top" or ignore it.
///
/// Screen readers get each tab as a button with its label and selected
/// state, inside a container labelled [semanticLabel].
///
/// **The + beside the bar** ([onAdd], #229): a round teal button the bar's
/// height, [addGap] to its right; the bar narrows to make room. `null` for
/// none (the Mac), and the bar takes the full width.
///
/// [selectedIndex] is `null` when the current place has no tab (Settings,
/// reached from the header gears): then no tab is highlighted.
class GlassTabBar extends StatelessWidget {
  /// Creates a tab bar for [items] with [selectedIndex] selected.
  const GlassTabBar({
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
    this.margin = const EdgeInsets.fromLTRB(18, 0, 18, 18),
    this.semanticLabel = 'Main',
    this.onAdd,
    this.addSemanticLabel = 'Add',
    super.key,
  });

  /// The space between the bar and the + beside it.
  static const double addGap = 10;

  /// The bar's height on the artboard.
  static const double height = 64;

  /// The backdrop blur's sigma (CSS `blur(28px)`; CSS blur takes the
  /// Gaussian's standard deviation, as `ImageFilter.blur` does).
  static const double blurSigma = 28;

  /// The bar's drop shadow, painted outside the pill only.
  static BoxShadow shadow(BuildContext context) => BoxShadow(
    color: context.steadyColors.shadow,
    offset: const Offset(0, 12),
    blurRadius: 32,
  );

  /// The destinations, in order.
  final List<GlassTabItem> items;

  /// The index of the current destination in [items], or `null` when it
  /// isn't one of them.
  final int? selectedIndex;

  /// Called with a tab's index when it's tapped.
  final ValueChanged<int> onSelected;

  /// Space around the bar. Defaults to the artboard's 18px inset from the
  /// screen's sides and bottom.
  final EdgeInsetsGeometry margin;

  /// The navigation region's screen-reader label.
  final String semanticLabel;

  /// Called when the + beside the bar is tapped, or `null` for no +.
  final VoidCallback? onAdd;

  /// What screen readers call the +.
  final String addSemanticLabel;

  @override
  Widget build(BuildContext context) {
    // Checked here, not in the constructor: a const constructor can't read
    // a list's length.
    assert(
      selectedIndex == null ||
          (selectedIndex! >= 0 && selectedIndex! < items.length),
      'selectedIndex must index into items, or be null.',
    );
    final borderRadius = BorderRadius.circular(SteadyRadii.tabBar);
    final tabs = <Widget>[];
    for (var i = 0; i < items.length; i++) {
      if (i > 0) tabs.add(const SizedBox(width: 4));
      tabs.add(
        Expanded(
          child: _GlassTab(
            item: items[i],
            selected: i == selectedIndex,
            onPressed: () => onSelected(i),
          ),
        ),
      );
    }
    final bar = Semantics(
      container: true,
      explicitChildNodes: true,
      label: semanticLabel,
      child: CustomPaint(
        painter: OuterShadowPainter(
          radius: SteadyRadii.tabBar,
          shadow: shadow(context),
        ),
        foregroundPainter: GlassHighlightPainter(
          radius: SteadyRadii.tabBar,
          // rgba(255,255,255,0.08) on the artboard: glassBorder's value.
          color: context.steadyColors.glassBorder,
        ),
        child: ClipRRect(
          borderRadius: borderRadius,
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: context.steadyColors.tabBarFill,
                borderRadius: borderRadius,
                border: Border.all(
                  color: context.steadyColors.glassControlBorder,
                ),
              ),
              child: SizedBox(
                height: height,
                child: Padding(
                  // 6px inside the 1px border.
                  padding: const EdgeInsets.all(7),
                  child: Row(children: tabs),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    final add = onAdd;
    return Padding(
      padding: margin,
      child: add == null
          ? bar
          : Row(
              children: [
                Expanded(child: bar),
                const SizedBox(width: addGap),
                _GlassAddButton(onPressed: add, label: addSemanticLabel),
              ],
            ),
    );
  }
}

/// The round teal + beside the bar: [GlassTabBar.height] across, with the
/// bar's drop shadow.
class _GlassAddButton extends StatelessWidget {
  const _GlassAddButton({required this.onPressed, required this.label});

  final VoidCallback onPressed;
  final String label;

  @override
  Widget build(BuildContext context) {
    const size = GlassTabBar.height;
    return Semantics(
      button: true,
      label: label,
      // The child's tap action is excluded with its semantics, so a screen
      // reader activates the + through this node's.
      onTap: onPressed,
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: OuterShadowPainter(
            radius: size / 2,
            shadow: GlassTabBar.shadow(context),
          ),
          child: Clickable(
            key: const Key('glassTabBarAdd'),
            onPressed: onPressed,
            mouseCursor: const WidgetStatePropertyAll(SystemMouseCursors.click),
            decoration: WidgetStatePropertyAll(
              BoxDecoration(
                color: context.steadyColors.accentTeal,
                shape: BoxShape.circle,
              ),
            ),
            child: Center(
              child: Icon(
                LucideIcons.plus,
                size: 28,
                color: context.steadyColors.onAccent,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GlassTab extends StatelessWidget {
  const _GlassTab({
    required this.item,
    required this.selected,
    required this.onPressed,
  });

  final GlassTabItem item;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final color = selected
        ? context.steadyColors.accentTealHover
        : context.steadyColors.textSecondary;
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: item.label,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
        child: Clickable(
          onPressed: onPressed,
          mouseCursor: const WidgetStatePropertyAll(SystemMouseCursors.click),
          decoration: WidgetStatePropertyAll(
            BoxDecoration(
              color: selected
                  ? context.steadyColors.accentTealTint(0.18)
                  : const Color(0x00000000),
              borderRadius: BorderRadius.circular(SteadyRadii.pill),
            ),
          ),
          child: ExcludeSemantics(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(item.icon, size: 22, color: color),
                const SizedBox(height: 2),
                Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamilyFallback: SteadyType.fontFamilyFallback,
                    fontSize: 10,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    color: color,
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
