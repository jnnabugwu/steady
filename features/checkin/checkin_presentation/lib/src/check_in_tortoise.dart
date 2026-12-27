import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// The tortoise standing on top of the check-in card, or beside the cairn on
/// Today. It dances once each time [dances] goes up, then stands still again.
///
/// The dance is the same whatever was answered, so it never rewards one
/// status over another. With reduced motion on it stays still.
class CheckInTortoise extends StatefulWidget {
  /// Creates the tortoise; raise [dances] to make it dance.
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

  /// One dance, the length of the Story card's loop.
  static const duration = Duration(seconds: 3);

  /// The space the drawing leaves under its feet (3.6 of its 64 units), so
  /// it can be moved down to stand on the card's edge.
  static const double feetInset = size * 3.6 / 64;

  @override
  State<CheckInTortoise> createState() => _CheckInTortoiseState();
}

class _CheckInTortoiseState extends State<CheckInTortoise>
    with SingleTickerProviderStateMixin {
  late final AnimationController _dance = AnimationController(
    vsync: this,
    duration: CheckInTortoise.duration,
  );

  @override
  void didUpdateWidget(CheckInTortoise oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.dances <= oldWidget.dances) return;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return;
    _dance.forward(from: 0);
  }

  @override
  void dispose() {
    _dance.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _dance,
      builder: (_, _) => _dance.isAnimating
          ? PosedTortoise(
              pose: tortoiseDanceAt(TortoiseDance.shimmy, _dance.value),
              size: widget.height,
              stones: widget.stones,
            )
          : SteadyTortoise(size: widget.height, stones: widget.stones),
    );
  }
}
