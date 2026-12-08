import 'dart:async';

import 'package:shadcn_flutter/shadcn_flutter.dart';

import 'package:ui_kit/src/widgets/steady_progress_bar.dart';
import 'package:ui_kit/src/widgets/steady_skeleton.dart';
import 'package:ui_kit/src/widgets/steady_staged_progress.dart';

/// A wait the person can see (`docs/ux_practices.md`, "Loading: a progress
/// bar and a skeleton"): the [SteadyProgressBar] across the top of this
/// area and, where content is coming, a [skeleton] in its place, with the
/// timing written once here instead of in every screen.
///
/// What it shows, from [loading] and [child]:
///
/// - **Loading, no [child] yet:** the [skeleton] (in a [SteadyShimmer])
///   with the bar over it. With no [skeleton], the bar alone.
/// - **Loading with a [child]:** the [child] stays and the bar runs over
///   it. That's a refresh with content already on screen (Riverpod's
///   `AsyncValue` with `hasValue` and `isLoading`), or an action with
///   nothing new to show (saving, Restore purchases): no skeleton flash.
/// - **Not loading:** the [child] (or nothing).
///
/// Timing:
///
/// - **Nothing for the first [delay] (300 ms).** A load that ends sooner
///   just shows its content. Meanwhile the [skeleton] holds its space,
///   invisibly, so the skeleton doesn't push the layout when it appears.
/// - **Once shown, at least [minimumShown] (500 ms).** Content that
///   arrives sooner waits under the skeleton until then, and replaces it in
///   place.
///
/// The bar is determinate when [value] (0 to 1) or [stages] and [stage]
/// are given, indeterminate otherwise. It sits [barOffset] above this
/// area's top edge: inside a card, wrap the content and pass
/// [barOffsetInPadding] of the card's top padding, so the bar runs in
/// that padding instead of over the first line.
class SteadyLoading extends StatefulWidget {
  /// Creates a loading area read as [label] while [loading].
  const SteadyLoading({
    required this.loading,
    required this.label,
    this.child,
    this.skeleton,
    this.value,
    this.stages,
    this.stage = 0,
    this.barOffset = 0,
    super.key,
  }) : assert(
         value == null || stages == null,
         'Give a value or stages, not both.',
       );

  /// Whether the work is running.
  final bool loading;

  /// What VoiceOver reads for the bar: "Loading" and what's loading.
  final String label;

  /// The content: shown when not loading, and kept under the bar while
  /// loading. `null` while there's nothing to show yet.
  final Widget? child;

  /// Placeholder blocks shaped like [child], shown while loading with no
  /// [child]. `null` for an action with nothing new to show: the bar alone.
  final Widget? skeleton;

  /// A determinate bar's value, 0 to 1; `null` for indeterminate.
  final double? value;

  /// Real stages for the bar to move through, easing inside each; see
  /// [SteadyStagedProgress]. [stage] is the one running.
  final SteadyStagedProgress? stages;

  /// The stage running now, with [stages].
  final int stage;

  /// How far above this area's top edge the bar sits.
  final double barOffset;

  /// The [barOffset] that centres the bar in [topPadding] of space above
  /// the area: a card's top padding, for content inside a card.
  static double barOffsetInPadding(double topPadding) =>
      (topPadding + SteadyProgressBar.height) / 2;

  /// How long a load runs before anything shows.
  static const delay = Duration(milliseconds: 300);

  /// Once shown, the least time the bar (and skeleton) stays.
  static const minimumShown = Duration(milliseconds: 500);

  @override
  State<SteadyLoading> createState() => _SteadyLoadingState();
}

class _SteadyLoadingState extends State<SteadyLoading> {
  Timer? _delay;
  Timer? _hold;

  /// Whether the bar is showing.
  bool _shown = false;

  /// Whether the shown phase has lasted [SteadyLoading.minimumShown].
  bool _held = false;

  /// Whether the shown phase began with no child, so the skeleton shows
  /// until it ends, even after the child arrives.
  bool _skeletonPhase = false;

  @override
  void initState() {
    super.initState();
    if (widget.loading) _startDelay();
  }

  @override
  void didUpdateWidget(SteadyLoading oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.loading == oldWidget.loading) return;
    if (widget.loading) {
      if (!_shown) _startDelay();
    } else {
      _delay?.cancel();
      _delay = null;
      if (_shown && _held) _shown = false;
    }
  }

  void _startDelay() {
    _delay?.cancel();
    _delay = Timer(SteadyLoading.delay, () {
      if (!mounted) return;
      setState(() {
        _delay = null;
        _shown = true;
        _held = false;
        _skeletonPhase = widget.child == null && widget.skeleton != null;
      });
      _hold = Timer(SteadyLoading.minimumShown, () {
        if (!mounted) return;
        setState(() {
          _hold = null;
          _held = true;
          if (!widget.loading) _shown = false;
        });
      });
    });
  }

  @override
  void dispose() {
    _delay?.cancel();
    _hold?.cancel();
    super.dispose();
  }

  Widget _bar() => widget.stages != null
      ? SteadyStagedProgressBar(
          stages: widget.stages!,
          stage: widget.stage,
          label: widget.label,
        )
      : SteadyProgressBar(label: widget.label, value: widget.value);

  @override
  Widget build(BuildContext context) {
    final child = widget.child;
    final skeleton = widget.skeleton;

    // The skeleton stands in for a child that hasn't come yet, and for one
    // that came during the 500 ms hold of a shown phase that began without
    // it. Once the hold ends, a child replaces it even while still loading.
    // Through the first 300 ms it holds its space, invisibly.
    final skeletonUp =
        skeleton != null &&
        (_shown
            ? (_skeletonPhase && !_held) || child == null
            : widget.loading && child == null);
    final Widget body;
    if (skeletonUp) {
      body = Visibility(
        visible: _shown,
        maintainSize: true,
        maintainAnimation: true,
        maintainState: true,
        // Hidden, the shimmer doesn't tick: no frames for nothing on
        // screen.
        child: TickerMode(
          enabled: _shown,
          child: SteadyShimmer(child: skeleton),
        ),
      );
    } else if (child != null) {
      body = child;
    } else {
      // Nothing to show: the bar alone, once it shows, [barOffset] above
      // the area's top edge like the bar over content.
      if (!_shown) return const SizedBox.shrink();
      return Transform.translate(
        offset: Offset(0, -widget.barOffset),
        child: _bar(),
      );
    }

    // Always a Stack with the body first, so the child keeps its element
    // (and its state, such as a scroll position) when the bar comes and
    // goes.
    return Stack(
      // The body lays out as it would without the bar.
      fit: StackFit.passthrough,
      clipBehavior: Clip.none,
      children: [
        body,
        if (_shown)
          Positioned(top: -widget.barOffset, left: 0, right: 0, child: _bar()),
      ],
    );
  }
}
