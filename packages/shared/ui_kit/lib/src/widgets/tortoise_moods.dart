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
/// The same whatever the answer was.
TortoisePose tortoiseCheckInAt(double seconds) {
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
  );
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
