import 'dart:async';

import 'package:flutter/services.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// What Charles does while nothing else is going on.
enum CharlesMood {
  /// Breathing, with a blink now and then.
  calm,

  /// Eyes shut, head low, z's drifting up.
  asleep,

  /// Turned to the empty place on his left, neck out for a look (#520).
  curious,
}

/// The tortoise standing on top of the check-in card, or beside the cairn on
/// Today.
///
/// - Each time [dances] goes up he's glad you showed up: he looks up as the
///   boulder lands, with a light haptic, hops and shimmies with a happy face
///   ([tortoiseCheckInAt]). It wakes him, takes over from anything else he's
///   doing, and then he goes back to his [mood]. He's never told what was
///   answered, so he can't reward one answer over another.
/// - Each time [stretches] goes up he has his morning stretch.
/// - Tapped, he looks at you: that's all, so screen readers aren't told
///   there's anything to tap.
///
/// With reduced motion on he never moves: a check-in only changes his face,
/// for [stillDuration], and there's no stretch and no answer to a tap.
class CheckInTortoise extends StatefulWidget {
  /// Creates the tortoise; raise [dances] to make it react.
  const CheckInTortoise({
    required this.dances,
    this.stretches = 0,
    this.mood = CharlesMood.calm,
    this.idles = false,
    this.height = size,
    this.stones = SteadyTortoise.maxStones,
    super.key,
  });

  /// How many check-ins have been saved on this card.
  final int dances;

  /// How many morning stretches he's had.
  final int stretches;

  /// What he does in between.
  final CharlesMood mood;

  /// Whether he moves by himself (`charlesIdlesProvider`). Without it his
  /// [mood] is a still picture, a new one is there at once, and he has no
  /// stretch.
  final bool idles;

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

/// Something he does once.
enum _Act {
  checkIn(tortoiseCheckInDuration),
  stretch(tortoiseStretchDuration),
  tappedAwake(tortoiseTappedAwakeDuration),
  tappedAsleep(tortoiseTappedAsleepDuration);

  _Act(this.duration);

  final Duration duration;
}

class _CheckInTortoiseState extends State<CheckInTortoise>
    with TickerProviderStateMixin {
  /// One breath of his mood, over and over.
  late final _breath = AnimationController(vsync: this);

  /// How far into [_act] he is.
  late final _doing = AnimationController(vsync: this)
    ..addStatusListener((status) {
      if (status == AnimationStatus.completed) _start(null);
    });

  /// How far he has moved on from [_from].
  late final _blend = AnimationController(vsync: this, value: 1);

  /// Where he was when he began what he's doing now.
  TortoisePose _from = TortoisePose.rest;

  _Act? _act;

  bool _still = false;

  /// The way he faces through a check-in or a stretch: the way he was.
  double _facing = 1;

  /// The boulder's landing, for the haptic.
  Timer? _landing;

  /// Runs while his face is happy with reduced motion on.
  Timer? _happy;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_still) {
      _act = null;
      _doing.stop();
      _blend.value = 1;
    }
    _breathe();
  }

  @override
  void didUpdateWidget(CheckInTortoise oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The first check-in of a week also changes his mood: he reacts from
    // where he was, not from the new one.
    final before = _pose(oldWidget.mood);
    if (widget.mood != oldWidget.mood) {
      _changeMood(oldWidget.mood);
    } else if (widget.idles != oldWidget.idles) {
      _breathe();
    }
    if (widget.dances > oldWidget.dances) {
      _checkedIn(before);
    } else if (widget.stretches > oldWidget.stretches &&
        widget.idles &&
        !_still) {
      // Never over a check-in.
      if (_act != _Act.checkIn) _start(_Act.stretch);
    }
  }

  void _checkedIn(TortoisePose before) {
    _landing?.cancel();
    _happy?.cancel();
    _happy = null;
    if (_still) {
      // The boulder is just there, so there's nothing to wait for.
      unawaited(HapticFeedback.lightImpact());
      _facing = before.facing < 0 ? -1 : 1;
      _happy = Timer(
        CheckInTortoise.stillDuration,
        () => setState(() => _happy = null),
      );
      return;
    }
    _landing = Timer(
      CairnWeek.dropDuration,
      () => unawaited(HapticFeedback.lightImpact()),
    );
    _start(_Act.checkIn, from: before);
  }

  /// Starts [act], or goes back to his mood with `null`, [from] wherever he
  /// is.
  void _start(_Act? act, {TortoisePose? from}) {
    final start = from ?? _pose(widget.mood);
    setState(() {
      _act = act;
      _facing = start.facing < 0 ? -1 : 1;
      _moveOnFrom(
        start,
        over: act == null && widget.mood == CharlesMood.asleep
            ? tortoiseDozeOff
            : tortoiseWake,
      );
    });
    if (act == null) return;
    _doing
      ..duration = act.duration
      ..forward(from: 0);
  }

  void _changeMood(CharlesMood old) {
    final from = _pose(old);
    _breathe();
    // A check-in or a stretch goes on, and ends in the new mood.
    if (_act == _Act.checkIn || _act == _Act.stretch) return;
    _act = null;
    _doing.stop();
    if (!widget.idles) {
      _blend.value = 1;
      return;
    }
    _moveOnFrom(
      from,
      over: widget.mood == CharlesMood.asleep ? tortoiseDozeOff : tortoiseWake,
    );
  }

  void _moveOnFrom(TortoisePose from, {required Duration over}) {
    if (_still) return;
    _from = from;
    _blend
      ..duration = over
      ..forward(from: 0);
  }

  void _breathe() {
    if (_still || !widget.idles) {
      _breath.stop();
      return;
    }
    _breath
      ..duration = switch (widget.mood) {
        CharlesMood.calm => tortoiseCalmCycle,
        CharlesMood.asleep => tortoiseAsleepCycle,
        CharlesMood.curious => tortoiseCuriousCycle,
      }
      ..repeat();
  }

  void _tapped() {
    if (_still || _act != null) return;
    _start(
      widget.mood == CharlesMood.asleep ? _Act.tappedAsleep : _Act.tappedAwake,
    );
  }

  @override
  void dispose() {
    _landing?.cancel();
    _happy?.cancel();
    _breath.dispose();
    _doing.dispose();
    _blend.dispose();
    super.dispose();
  }

  static double _secondsOf(AnimationController controller) =>
      controller.value *
      (controller.duration ?? Duration.zero).inMicroseconds /
      Duration.microsecondsPerSecond;

  TortoisePose _pose(CharlesMood mood) {
    final breathing = _breath.isAnimating;
    final base = switch (mood) {
      CharlesMood.calm when breathing => tortoiseCalmAt(_secondsOf(_breath)),
      CharlesMood.calm => TortoisePose.rest,
      CharlesMood.asleep when breathing => tortoiseAsleepAt(
        _secondsOf(_breath),
      ),
      CharlesMood.asleep => tortoiseAsleepStill,
      CharlesMood.curious when breathing => tortoiseCuriousAt(
        _secondsOf(_breath),
      ),
      CharlesMood.curious => tortoiseCuriousStill,
    };
    final seconds = _secondsOf(_doing);
    final now = switch (_act) {
      null => base,
      _Act.checkIn => tortoiseCheckInAt(seconds, facing: _facing),
      _Act.stretch => tortoiseStretchAt(seconds, facing: _facing),
      _Act.tappedAwake => tortoiseTappedAwakeAt(base, seconds),
      _Act.tappedAsleep => tortoiseTappedAsleepAt(base, seconds),
    };
    return TortoisePose.lerp(
      _from,
      now,
      Curves.easeInOut.transform(_blend.value),
    );
  }

  Widget _tortoise() {
    final pose = _happy != null
        ? TortoisePose(happy: true, cheeks: 1, facing: _facing)
        : _pose(widget.mood);
    if (pose == TortoisePose.rest) {
      return SteadyTortoise(size: widget.height, stones: widget.stones);
    }
    return PosedTortoise(
      pose: pose,
      size: widget.height,
      stones: widget.stones,
      tail: true,
      semanticsLabel: SteadyTortoise.defaultSemanticsLabel(
        stones: widget.stones,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: _tapped,
    behavior: HitTestBehavior.opaque,
    excludeFromSemantics: true,
    // He moves all the time; what's around him doesn't.
    child: RepaintBoundary(
      child: AnimatedBuilder(
        animation: Listenable.merge([_breath, _doing, _blend]),
        builder: (_, _) => _tortoise(),
      ),
    ),
  );
}
