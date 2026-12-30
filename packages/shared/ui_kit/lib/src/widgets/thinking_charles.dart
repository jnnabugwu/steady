import 'dart:async';

import 'package:shadcn_flutter/shadcn_flutter.dart';

import 'package:ui_kit/src/widgets/steady_cartoons.dart';
import 'package:ui_kit/src/widgets/steady_loading.dart';
import 'package:ui_kit/src/widgets/steady_tortoise.dart';
import 'package:ui_kit/src/widgets/tortoise_moods.dart';

/// Charles beside work that takes a while (#519): head up, slow blinks and a
/// thought bubble while [thinking], calm once it's over, however it ended.
///
/// - It goes beside the wait's own progress bar, never in place of it, and
///   like the bar shows nothing for [SteadyLoading.delay]
///   (`docs/ux_practices.md`). His place is held meanwhile.
/// - Decorative: screen readers skip him, since the bar has the label.
/// - With reduced motion on, he and the bubble are still.
///
/// The bubble reaches past his box on the right by [bubbleOverhang].
class ThinkingCharles extends StatelessWidget {
  /// Creates him, [size] tall.
  const ThinkingCharles({
    required this.thinking,
    this.size = defaultSize,
    super.key,
  });

  /// His height in a row.
  static const double defaultSize = 56;

  /// Whether the work is still running.
  final bool thinking;

  /// His height, with the room for the bubble.
  final double size;

  /// How far past its own box the bubble of one [size] tall reaches.
  static double bubbleOverhang(double size) => size * 11.1 / 64;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: _Thinking(
      thinking: thinking,
      builder: (context, state) => Visibility(
        visible: state.shown,
        maintainSize: true,
        maintainAnimation: true,
        maintainState: true,
        child: PosedTortoise(
          pose: TortoisePose.lerp(TortoisePose.rest, switch (state.seconds) {
            final seconds? => tortoiseThinkingAt(seconds),
            null => tortoiseThinkingStill,
          }, state.amount),
          size: size,
          stones: 0,
          tail: true,
        ),
      ),
    ),
  );
}

/// [CharlesFace] while a reply of his is on its way (#519): he looks up and
/// blinks slowly. No bubble, since the typing dots beside him already say it.
/// He starts after [SteadyLoading.delay], so a quick reply never moves him.
class ThinkingCharlesFace extends StatelessWidget {
  /// Creates the face, [size] across.
  const ThinkingCharlesFace({this.size = 34, super.key});

  /// Its diameter.
  final double size;

  @override
  Widget build(BuildContext context) => _Thinking(
    thinking: true,
    builder: (context, state) {
      final seconds = state.seconds;
      return CharlesFace(
        size: size,
        lookUp: tortoiseThinkingLookUp(seconds ?? 0) * state.amount,
        eyeOpen: seconds == null ? 1 : tortoiseThinkingEye(seconds),
      );
    },
  );
}

/// Where he is in it: whether anything shows yet, how far into thinking he
/// is (0 calm, 1 thinking), and the seconds into his round, or `null` with
/// reduced motion on.
typedef _ThinkingFrame = ({bool shown, double amount, double? seconds});

class _Thinking extends StatefulWidget {
  const _Thinking({required this.thinking, required this.builder});

  final bool thinking;
  final Widget Function(BuildContext context, _ThinkingFrame frame) builder;

  @override
  State<_Thinking> createState() => _ThinkingWidgetState();
}

class _ThinkingWidgetState extends State<_Thinking>
    with TickerProviderStateMixin {
  late final _round = AnimationController(
    vsync: this,
    duration: tortoiseThinkingCycle,
  );
  late final _amount =
      AnimationController(
        vsync: this,
        duration: tortoiseThoughtIn,
        reverseDuration: tortoiseWake,
      )..addStatusListener((status) {
        if (status == AnimationStatus.dismissed) _round.stop();
      });

  /// The first moments of a wait, when nothing shows.
  Timer? _delay;
  late bool _shown = !widget.thinking;
  bool _still = false;

  @override
  void initState() {
    super.initState();
    if (widget.thinking) _wait();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (still == _still) return;
    _still = still;
    if (widget.thinking && _delay == null) _think();
  }

  @override
  void didUpdateWidget(_Thinking oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.thinking == oldWidget.thinking) return;
    if (widget.thinking) {
      _wait();
    } else {
      _delay?.cancel();
      _delay = null;
      _shown = true;
      _still ? _amount.value = 0 : _amount.reverse();
    }
  }

  void _wait() {
    _delay?.cancel();
    _delay = Timer(SteadyLoading.delay, () {
      setState(() {
        _delay = null;
        _shown = true;
      });
      _think();
    });
  }

  void _think() {
    if (_still) {
      _round.stop();
      _amount.value = 1;
    } else {
      _round.repeat();
      _amount.forward();
    }
  }

  @override
  void dispose() {
    _delay?.cancel();
    _round.dispose();
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: AnimatedBuilder(
      animation: Listenable.merge([_round, _amount]),
      builder: (context, _) => widget.builder(context, (
        shown: _shown,
        amount: Curves.easeInOut.transform(_amount.value),
        seconds: _still
            ? null
            : _round.value *
                  tortoiseThinkingCycle.inMilliseconds /
                  Duration.millisecondsPerSecond,
      )),
    ),
  );
}
