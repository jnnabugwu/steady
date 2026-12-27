/// Swiping sideways between the tabs (#502). The shell (`app_shell.dart`)
/// says which tab is next; this file only follows the finger.
library;

import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// Lets a sideways swipe on [child] move to the tab beside it: left for the
/// next one, right for the one before, as the tabs stand in the bar.
///
/// The page follows the finger, and the new one comes in from the side it
/// was pulled from. At the first and last tab it gives a little and comes
/// back. With Reduce Motion on nothing slides, and the swipe still works.
///
/// Anything on the page that takes a sideways drag itself (a row of chips, a
/// slider) keeps it, since the innermost one wins.
class TabSwipe extends StatefulWidget {
  /// Creates the swipe around [child].
  const TabSwipe({
    required this.canSwipe,
    required this.hasTab,
    required this.onSwiped,
    required this.child,
    super.key,
  });

  /// Whether a swipe that starts now may change tab.
  final bool Function() canSwipe;

  /// Whether there's a tab that many places along: 1 is the next, -1 the
  /// one before.
  final bool Function(int step) hasTab;

  /// Goes to the tab that many places along.
  final ValueChanged<int> onSwiped;

  /// The page.
  final Widget child;

  @override
  State<TabSwipe> createState() => _TabSwipeState();
}

class _TabSwipeState extends State<TabSwipe>
    with SingleTickerProviderStateMixin {
  /// A drag this much of the width changes tab, however slow.
  static const _far = .3;

  /// So does a flick this fast, in pixels a second.
  static const _fast = 500.0;

  /// How far off the new page starts, in widths.
  static const _enterFrom = .3;

  /// How much of a drag shows at the first and last tab.
  static const _give = .15;

  /// The page's place, in widths: -1 is a whole screen to the left.
  late final AnimationController _place = AnimationController.unbounded(
    vsync: this,
  );

  bool _swiping = false;
  double _dragged = 0;

  @override
  void dispose() {
    _place.dispose();
    super.dispose();
  }

  bool get _still => MediaQuery.disableAnimationsOf(context);

  double get _width => context.size!.width;

  /// The tab a drag this way leads to: pulling left brings the next one.
  static int _stepOf(double dragged) => dragged < 0 ? 1 : -1;

  void _start(DragStartDetails _) {
    _swiping = widget.canSwipe();
    _dragged = 0;
  }

  void _update(DragUpdateDetails details) {
    if (!_swiping) return;
    _dragged += details.primaryDelta! / _width;
    if (_still) return;
    _place.value = widget.hasTab(_stepOf(_dragged))
        ? _dragged
        : _dragged * _give;
  }

  void _end(DragEndDetails details) {
    if (!_swiping) return;
    _swiping = false;
    final speed = details.primaryVelocity ?? 0;
    final step = _stepOf(_dragged);
    // A flick back the other way is a change of mind.
    final flicked = speed.abs() >= _fast;
    final goes = flicked ? _stepOf(speed) == step : _dragged.abs() >= _far;
    if (goes && widget.hasTab(step)) {
      widget.onSwiped(step);
      if (_still) return;
      _place.value = step * _enterFrom;
    }
    _settle();
  }

  void _cancel() {
    if (!_swiping) return;
    _swiping = false;
    _settle();
  }

  void _settle() {
    if (_place.value == 0) return;
    _place.animateTo(
      0,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.translucent,
    // The tabs are buttons: a screen reader uses those.
    excludeFromSemantics: true,
    onHorizontalDragStart: _start,
    onHorizontalDragUpdate: _update,
    onHorizontalDragEnd: _end,
    onHorizontalDragCancel: _cancel,
    // What shows beside a page that's been pulled aside.
    child: ColoredBox(
      color: context.steadyColors.bgScreen,
      child: AnimatedBuilder(
        animation: _place,
        builder: (context, child) => FractionalTranslation(
          translation: Offset(_place.value, 0),
          child: child,
        ),
        child: widget.child,
      ),
    ),
  );
}
