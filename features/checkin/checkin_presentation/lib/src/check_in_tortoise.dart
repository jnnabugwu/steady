import 'dart:async';

import 'package:flutter/services.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// The tortoise standing on top of the check-in card, or beside the cairn on
/// Today. Each time [dances] goes up he's glad you showed up: he looks up as
/// the boulder lands, with a light haptic, hops and shimmies with a happy
/// face ([tortoiseCheckInAt]), then he's calm again.
///
/// It's never told what was answered, so it can't reward one answer over
/// another. With reduced motion on, only his face changes, for
/// [stillDuration].
class CheckInTortoise extends StatefulWidget {
  /// Creates the tortoise; raise [dances] to make it react.
  const CheckInTortoise({
    required this.dances,
    this.height = size,
    this.stones = SteadyTortoise.maxStones,
    super.key,
  });

  /// How many check-ins have been saved on this card.
  final int dances;

  /// The tortoise's height, with the room for its stones.
  final double height;

  /// How many stones it carries: none beside the cairn, which has the week's.
  final int stones;

  /// The height it has on a card.
  static const double size = 64;

  /// One reaction.
  static const Duration duration = tortoiseCheckInDuration;

  /// How long his happy face lasts with reduced motion on.
  static const stillDuration = Duration(seconds: 2);

  /// The space the drawing leaves under its feet (3.6 of its 64 units), so
  /// it can be moved down to stand on the card's edge.
  static const double feetInset = size * 3.6 / 64;

  @override
  State<CheckInTortoise> createState() => _CheckInTortoiseState();
}

class _CheckInTortoiseState extends State<CheckInTortoise>
    with SingleTickerProviderStateMixin {
  late final AnimationController _reaction = AnimationController(
    vsync: this,
    duration: CheckInTortoise.duration,
  );

  /// The boulder's landing, for the haptic.
  Timer? _landing;

  /// Runs while his face is happy with reduced motion on.
  Timer? _happy;

  @override
  void didUpdateWidget(CheckInTortoise oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.dances <= oldWidget.dances) return;
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    _landing?.cancel();
    _happy?.cancel();
    if (still) {
      // The boulder is just there, so there's nothing to wait for.
      unawaited(HapticFeedback.lightImpact());
      _reaction.reset();
      _happy = Timer(
        CheckInTortoise.stillDuration,
        () => setState(() => _happy = null),
      );
    } else {
      _landing = Timer(
        CairnWeek.dropDuration,
        () => unawaited(HapticFeedback.lightImpact()),
      );
      _happy = null;
      _reaction.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _landing?.cancel();
    _happy?.cancel();
    _reaction.dispose();
    super.dispose();
  }

  Widget _posed(TortoisePose pose) => PosedTortoise(
    pose: pose,
    size: widget.height,
    stones: widget.stones,
    tail: true,
    semanticsLabel: SteadyTortoise.defaultSemanticsLabel(stones: widget.stones),
  );

  @override
  Widget build(BuildContext context) {
    if (_happy != null) return _posed(tortoiseHappyStill);
    return AnimatedBuilder(
      animation: _reaction,
      builder: (_, _) => _reaction.isAnimating
          ? _posed(
              tortoiseCheckInAt(
                _reaction.value *
                    CheckInTortoise.duration.inMilliseconds /
                    Duration.millisecondsPerSecond,
              ),
            )
          : SteadyTortoise(size: widget.height, stones: widget.stones),
    );
  }
}
