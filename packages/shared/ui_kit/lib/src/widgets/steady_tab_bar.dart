import 'dart:math' as math;

import 'package:shadcn_flutter/shadcn_flutter.dart';

import 'package:ui_kit/src/design_tokens.dart';
import 'package:ui_kit/src/steady_palette.dart';

/// The picture on a tab of the [SteadyTabBar].
enum SteadyTabIcon {
  /// One stack of stones: Today.
  stack,

  /// Three bars: Week.
  bars,

  /// Two stacks side by side: Groups.
  stacks,

  /// A gear: Settings, where it has a tab.
  gear,
}

/// One destination in a [SteadyTabBar].
@immutable
class SteadyTabItem {
  /// Creates a tab with an [icon] and a [label].
  const SteadyTabItem({required this.icon, required this.label});

  /// The tab's picture.
  final SteadyTabIcon icon;

  /// The tab's name, shown under the icon and announced to screen readers.
  final String label;
}

/// The flat bar at the bottom of the screen: edge to edge on the page's own
/// ground, a thin line on top, with the tabs and the + in one row.
///
/// It reaches the screen's bottom edge and keeps its buttons above
/// [bottomInset] (the home indicator). Its whole height is [heightFor].
///
/// Tapping any tab, the selected one included, calls [onSelected], so the
/// app layer can treat a re-tap as "back to the top" or ignore it.
///
/// Screen readers get each tab as a button with its label and selected
/// state, inside a container labelled [semanticLabel].
///
/// [selectedIndex] is `null` when the current place has no tab (Settings,
/// reached from the header gears): then no tab is lit.
class SteadyTabBar extends StatelessWidget {
  /// Creates a tab bar for [items] with [selectedIndex] selected.
  const SteadyTabBar({
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
    this.bottomInset = 0,
    this.semanticLabel = 'Main',
    this.onAdd,
    this.addSemanticLabel = 'Add',
    super.key,
  });

  /// The height of a tab and of the +.
  static const double tabHeight = 48;

  /// From the bar's top edge to its tabs.
  static const double _top = 9;

  /// The bar's whole height where the system's bottom inset is
  /// [bottomInset]. The labels end above their tabs' edge, so the tabs may
  /// reach 5px into the home indicator's space.
  static double heightFor(double bottomInset) =>
      _top + tabHeight + math.max(7, bottomInset - 5);

  /// The most a label grows with the person's text size: three of them and
  /// the + share one row.
  static const double _maxTextScale = 1.3;

  /// The destinations, in order.
  final List<SteadyTabItem> items;

  /// The index of the current destination in [items], or `null` when it
  /// isn't one of them.
  final int? selectedIndex;

  /// Called with a tab's index when it's tapped.
  final ValueChanged<int> onSelected;

  /// The system's bottom inset: the home indicator.
  final double bottomInset;

  /// The navigation region's screen-reader label.
  final String semanticLabel;

  /// Called when the + is tapped, or `null` for no + (the Mac).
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
    final colors = context.steadyColors;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: semanticLabel,
      child: Container(
        height: heightFor(bottomInset),
        padding: const EdgeInsets.fromLTRB(12, _top - 1, 12, 0),
        decoration: BoxDecoration(
          color: colors.bgScreen,
          border: Border(top: BorderSide(color: colors.borderSubtle)),
        ),
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: _maxTextScale,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (i, item) in items.indexed)
                Expanded(
                  child: _Tab(
                    item: item,
                    selected: i == selectedIndex,
                    onPressed: () => onSelected(i),
                  ),
                ),
              if (onAdd case final add?)
                _AddButton(onPressed: add, label: addSemanticLabel),
            ],
          ),
        ),
      ),
    );
  }
}

/// The teal + at the end of the bar.
class _AddButton extends StatelessWidget {
  const _AddButton({required this.onPressed, required this.label});

  final VoidCallback onPressed;
  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    // The child's tap action is excluded with its semantics, so a screen
    // reader activates the + through this node's.
    onTap: onPressed,
    excludeSemantics: true,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: SizedBox(
        width: 76,
        height: SteadyTabBar.tabHeight,
        child: Clickable(
          key: const Key('tabBarAdd'),
          onPressed: onPressed,
          mouseCursor: const WidgetStatePropertyAll(SystemMouseCursors.click),
          decoration: WidgetStatePropertyAll(
            BoxDecoration(
              color: context.steadyColors.accentTeal,
              borderRadius: BorderRadius.circular(SteadyRadii.pill),
            ),
          ),
          child: Center(
            child: Icon(
              LucideIcons.plus,
              size: 24,
              color: context.steadyColors.onAccent,
            ),
          ),
        ),
      ),
    ),
  );
}

class _Tab extends StatelessWidget {
  const _Tab({
    required this.item,
    required this.selected,
    required this.onPressed,
  });

  final SteadyTabItem item;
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
      child: SizedBox(
        height: SteadyTabBar.tabHeight,
        child: Clickable(
          onPressed: onPressed,
          mouseCursor: const WidgetStatePropertyAll(SystemMouseCursors.click),
          child: ExcludeSemantics(
            child: Column(
              children: [
                if (item.icon == SteadyTabIcon.gear)
                  Icon(
                    LucideIcons.settings,
                    size: _TabIconPainter.size,
                    color: color,
                  )
                else
                  CustomPaint(
                    size: const Size.square(_TabIconPainter.size),
                    painter: _TabIconPainter(item.icon, color),
                  ),
                const SizedBox(height: 2),
                Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamilyFallback: SteadyType.fontFamilyFallback,
                    fontSize: 13,
                    height: 1.15,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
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

/// The stones and bars, on a 26px square.
class _TabIconPainter extends CustomPainter {
  const _TabIconPainter(this.icon, this.color);

  static const double size = 26;

  final SteadyTabIcon icon;
  final Color color;

  @override
  void paint(Canvas canvas, Size _) {
    final paint = Paint()..color = color;
    void stone(double x, double y, double rx, double ry) => canvas.drawOval(
      Rect.fromCenter(center: Offset(x, y), width: rx * 2, height: ry * 2),
      paint,
    );
    void bar(double left, double top) => canvas.drawRRect(
      RRect.fromLTRBR(
        left,
        top,
        left + 5,
        23,
        const Radius.circular(SteadyRadii.xs),
      ),
      paint,
    );
    switch (icon) {
      case SteadyTabIcon.stack:
        stone(13, 19, 10, 4);
        stone(13, 12, 7, 3.2);
        stone(13, 6, 4.5, 2.6);
      case SteadyTabIcon.bars:
        bar(3, 12);
        bar(10.5, 4);
        bar(18, 8);
      case SteadyTabIcon.stacks:
        stone(7, 20, 6, 3);
        stone(7, 14.5, 4, 2.5);
        stone(19, 20, 6, 3);
        stone(19, 14.5, 4.5, 2.5);
        stone(19, 9.5, 3, 2.2);
      case SteadyTabIcon.gear:
        break;
    }
  }

  @override
  bool shouldRepaint(_TabIconPainter old) =>
      old.icon != icon || old.color != color;
}
