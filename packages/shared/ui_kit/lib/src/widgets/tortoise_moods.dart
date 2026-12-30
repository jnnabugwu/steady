/// What Charles does on Today, as poses at a moment in time: pure functions,
/// so a test can look at any frame. Times are in seconds, distances in the
/// drawing's own units (the tortoise is about 100 wide).
library;

import 'dart:math' as math;

import 'package:flutter/animation.dart';

import 'package:ui_kit/src/widgets/steady_tortoise.dart';

/// How long [tortoiseCheckInAt] runs.
const tortoiseCheckInDuration = Duration(milliseconds: 3400);

/// His face after a check-in with no movement, for Reduce Motion.
const tortoiseHappyStill = TortoisePose(happy: true, cheeks: 1);

/// His reaction to a check-in (#517), [seconds] in: he looks up as the
/// boulder lands, crouches, hops once and shimmies, happy from the hop on.
/// The same whatever the answer was. He keeps [facing] the way he was.
TortoisePose tortoiseCheckInAt(double seconds, {double facing = 1}) {
  final t = seconds;
  double at(List<(double, double)> keys) => _track(t, keys);
  final hop = at([(0.5, 0), (0.665, 1), (0.83, 0)]);
  // The shimmy fades in as he lands, and out at the end.
  final amount = at([(1, 0), (1.1, 1), (2.6, 1), (3, 0)]);
  final shimmy = tortoiseDanceAt(TortoiseDance.shimmy, (t - 1) / 3);
  return TortoisePose(
    dx: shimmy.dx * amount,
    dy: -7 * hop,
    rotation: shimmy.rotation * amount,
    scaleX: at([
      (0.3, 1),
      (0.47, 1.07),
      (0.665, 0.97),
      (0.83, 1),
      (0.93, 1.06),
      (1.07, 1),
    ]),
    scaleY: at([
      (0.3, 1),
      (0.47, 0.91),
      (0.665, 1.05),
      (0.83, 1),
      (0.93, 0.92),
      (1.07, 1),
    ]),
    backLegLift: 2.6 * hop,
    frontLegLift: 2.6 * hop,
    headNod: _radians(at([(0.05, 0), (0.25, -9), (0.6, 0)])),
    headDx: shimmy.headDx * amount,
    shadowScale: 1 - 0.3 * hop,
    stoneDx: [for (final v in shimmy.stoneDx) v * amount],
    stoneAngle: [for (final v in shimmy.stoneAngle) v * amount],
    happy: t >= 0.5 && t < 3.3,
    cheeks: at([(0.5, 0), (0.7, 1), (3.1, 1), (3.4, 0)]),
    tail: t < 0.3 || t >= 3.1,
    facing: facing,
  );
}

/// One breath of [tortoiseCalmAt].
const tortoiseCalmCycle = Duration(milliseconds: 4300);

/// Calm (#518), [seconds] into a breath: he breathes, his head drifts a
/// little, and he blinks once.
TortoisePose tortoiseCalmAt(double seconds) {
  final breath = _breath(seconds, tortoiseCalmCycle);
  return TortoisePose(
    shell: _mix(0.99, 1.014, breath),
    headDy: -0.5 * breath,
    headNod: _radians(1.1 * _sway(seconds, tortoiseCalmCycle)),
    eyeOpen: _blinks(seconds, const [3], 0.25),
  );
}

/// One breath of [tortoiseAsleepAt].
const tortoiseAsleepCycle = Duration(milliseconds: 5600);

/// How long he takes to fall asleep, and to wake up.
const tortoiseDozeOff = Duration(milliseconds: 900);

/// See [tortoiseDozeOff]. Also how long he takes between any other two
/// things he does.
const tortoiseWake = Duration(milliseconds: 250);

const _asleepDx = -1.5;
const _asleepDy = 2.4;
const _asleepNod = 9.0;

/// Asleep (#518), [seconds] into a breath: eyes shut, head low, slower
/// breathing, and two z's drifting up in turn.
TortoisePose tortoiseAsleepAt(double seconds) {
  final phase = seconds / _seconds(tortoiseAsleepCycle) % 1;
  return TortoisePose(
    shell: _mix(0.982, 1.022, _breath(seconds, tortoiseAsleepCycle)),
    headDx: _asleepDx,
    headDy: _asleepDy,
    headNod: _radians(_asleepNod + 2.2 * _sway(seconds, tortoiseAsleepCycle)),
    eyeOpen: 0,
    zs: [_zAt(phase, 1), _zAt((phase + 0.5) % 1, 0.75)],
  );
}

/// Asleep with no movement, for Reduce Motion: one still z.
final tortoiseAsleepStill = TortoisePose(
  headDx: _asleepDx,
  headDy: _asleepDy,
  headNod: _radians(_asleepNod),
  eyeOpen: 0,
  zs: [_zAt(0.5, 1)],
);

TortoiseZ _zAt(double phase, double scale) => (
  rise: phase,
  size: _mix(0.56, 0.96, phase) * scale,
  opacity: _track(phase, const [(0, 0), (0.2, 1), (0.65, 1), (1, 0)]),
);

/// How long [tortoiseTappedAwakeAt] runs.
const tortoiseTappedAwakeDuration = Duration(milliseconds: 1200);

/// Tapped while awake (#518), over whatever [base] he's in: his head comes
/// up, his eyes widen and he blinks twice.
TortoisePose tortoiseTappedAwakeAt(TortoisePose base, double seconds) {
  final up = _track(seconds, const [(0, 0), (0.2, 1), (0.87, 1), (1.2, 0)]);
  return base.withHead(
    headDy: base.headDy - 1.2 * up,
    headNod: base.headNod - _radians(6) * up,
    eyeScale: base.eyeScale * _mix(1, 1.25, up),
    eyeOpen: _mix(base.eyeOpen, _blinks(seconds, const [0.43, 0.67], 0.2), up),
  );
}

/// How long [tortoiseTappedAsleepAt] runs.
const tortoiseTappedAsleepDuration = Duration(milliseconds: 1600);

/// Tapped while asleep (#518), over his sleeping [base]: his head lifts a
/// little and one eye opens halfway, then he dozes on.
TortoisePose tortoiseTappedAsleepAt(TortoisePose base, double seconds) {
  final up = _track(seconds, const [(0, 0), (0.3, 1), (1.1, 1), (1.6, 0)]);
  return base.withHead(
    headDy: base.headDy - 0.9 * up,
    headNod: base.headNod - _radians(4) * up,
    eyeOpen: _track(seconds, const [
      (0.23, 0),
      (0.43, 0.55),
      (1.03, 0.55),
      (1.27, 0),
    ]),
  );
}

/// How long [tortoiseStretchAt] runs.
const tortoiseStretchDuration = Duration(milliseconds: 2600);

/// His morning stretch (#518), [seconds] in: he rises on his legs, puts his
/// head back and yawns. He keeps [facing] the way he was.
TortoisePose tortoiseStretchAt(double seconds, {double facing = 1}) {
  final back = _track(seconds, const [(0, 0), (0.83, 1), (1.6, 1), (2.07, 0)]);
  return TortoisePose(
    scaleY: _track(seconds, const [
      (0, 1),
      (0.83, 1.06),
      (1.6, 1.06),
      (2.07, 0.98),
      (2.6, 1),
    ]),
    headDy: -1.4 * back,
    headNod: -_radians(16) * back,
    eyeOpen: _track(seconds, const [(0.27, 1), (0.37, 0), (2, 0), (2.1, 1)]),
    yawn: _track(seconds, const [(0.33, 0), (0.8, 1), (1.53, 1), (1.9, 0)]),
    facing: facing,
  );
}

/// One round of [tortoiseThinkingAt].
const tortoiseThinkingCycle = Duration(milliseconds: 4800);

/// How long his thought bubble takes to come.
const tortoiseThoughtIn = Duration(milliseconds: 350);

/// Thinking (#519), [seconds] in: head up, one slow blink, and three dots
/// lighting up in turn in a bubble.
TortoisePose tortoiseThinkingAt(double seconds) {
  // Three rounds of the dots in one of his.
  double dot(int i) => _track((seconds - 0.3 * i) % 1.6, const [
    (0, 0.25),
    (0.25, 1),
    (0.6, 1),
    (1, 0.25),
  ]);
  return TortoisePose(
    headNod: -_radians(tortoiseThinkingLookUp(seconds)),
    eyeDx: 0.6,
    eyeDy: -0.7,
    eyeOpen: tortoiseThinkingEye(seconds),
    thought: (shown: 1, one: dot(0), two: dot(1), three: dot(2)),
  );
}

/// How far up he looks while thinking, in degrees.
double tortoiseThinkingLookUp(double seconds) =>
    _mix(7.5, 12, _breath(seconds, tortoiseThinkingCycle));

/// How open his eye is while thinking.
double tortoiseThinkingEye(double seconds) =>
    _blinks(seconds % _seconds(tortoiseThinkingCycle), const [3], 0.65);

/// Thinking with no movement, for Reduce Motion.
final tortoiseThinkingStill = TortoisePose(
  headNod: -_radians(tortoiseThinkingLookUp(0)),
  eyeDx: 0.6,
  eyeDy: -0.7,
  thought: (shown: 1, one: 1, two: 1, three: 1),
);

/// One look of [tortoiseCuriousAt], with the rest after it.
const tortoiseCuriousCycle = Duration(milliseconds: 5200);

const _curiousNod = 5.7;
const _curiousEye = 1.2;

/// Curious (#520), [seconds] in: facing the empty place on his left, he
/// stretches his neck out, tilts his head for a second look, then draws back
/// and rests. Interested, never waiting.
TortoisePose tortoiseCuriousAt(double seconds) {
  final out = _track(seconds, const [(0.4, 0), (1.2, 1), (3.8, 1), (4.5, 0)]);
  return TortoisePose(
    facing: -1,
    reach: out,
    shell: _mix(0.99, 1.014, _breath(seconds, tortoiseCuriousCycle)),
    headNod: _radians(
      _track(seconds, const [
        (0.4, 0),
        (1.2, _curiousNod),
        (1.97, _curiousNod),
        (2.4, -8),
        (3.1, -8),
        (3.8, 0),
      ]),
    ),
    eyeScale: _mix(1, _curiousEye, out),
    eyeOpen: _blinks(seconds, const [1.65], 0.25),
  );
}

/// Curious with no movement, for Reduce Motion: his neck out.
final tortoiseCuriousStill = TortoisePose(
  facing: -1,
  reach: 1,
  headNod: _radians(_curiousNod),
  eyeScale: _curiousEye,
);

double _seconds(Duration d) => d.inMilliseconds / 1000;

double _mix(double from, double to, double t) => from + (to - from) * t;

/// 0 to 1 and back over one [cycle], easing at both ends.
double _breath(double seconds, Duration cycle) =>
    (1 - math.cos(2 * math.pi * seconds / _seconds(cycle))) / 2;

/// -1 to 1 and back over one [cycle].
double _sway(double seconds, Duration cycle) =>
    math.sin(2 * math.pi * seconds / _seconds(cycle));

/// How open an eye is that shuts at each of [middles], each blink taking
/// [length].
double _blinks(double seconds, List<double> middles, double length) {
  for (final middle in middles) {
    final away = (seconds - middle).abs() / (length / 2);
    if (away < 1) return Curves.easeInOut.transform(away);
  }
  return 1;
}

double _radians(double degrees) => degrees * math.pi / 180;

/// The value at [t] of a track through [keys] (time, value), easing in and
/// out between them and holding the first and last outside them.
double _track(double t, List<(double, double)> keys) {
  if (t <= keys.first.$1) return keys.first.$2;
  for (var i = 1; i < keys.length; i++) {
    final (end, to) = keys[i];
    if (t >= end) continue;
    final (start, from) = keys[i - 1];
    final k = Curves.easeInOut.transform((t - start) / (end - start));
    return from + (to - from) * k;
  }
  return keys.last.$2;
}
