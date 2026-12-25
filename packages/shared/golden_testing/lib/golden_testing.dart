/// How Steady's golden tests compare pictures. Tests only: a dev dependency
/// of every package with goldens, used from its `test/flutter_test_config.dart`.
library;

import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

/// Runs [testMain] with [SteadyGoldenComparator] comparing the goldens.
Future<void> withSteadyGoldens(FutureOr<void> Function() testMain) async {
  final comparator = goldenFileComparator;
  if (comparator is LocalFileComparator) {
    goldenFileComparator = SteadyGoldenComparator(
      comparator.basedir.resolve('golden_test.dart'),
    );
  }
  await testMain();
}

/// Compares goldens, allowing for macOS versions drawing text a little
/// differently.
///
/// A macOS update changes how the edges of letters and icons are smoothed
/// (27.2.1 broke five `ui_kit` goldens this way: under 1% of pixels, none by
/// more than 46 of 255). A pixel-exact compare fails on that, on every Mac
/// but the one that made the picture. A small picture full of text changes the
/// most: the iCloud banner differs by 1.06% between macOS 27 and CI's 26, which
/// is why [maxChanged] is 2%. A real change, such as another word, a
/// moved icon or a missing one, changes some pixels a lot, or many pixels.
/// So a picture matches when both hold:
///
/// - no pixel's red, green, blue or alpha differs by more than [maxStep];
/// - at most [maxChanged] of the pixels differ at all.
///
/// What it can't see: a faint change (within [maxStep]) to a small area
/// (within [maxChanged]).
class SteadyGoldenComparator extends LocalFileComparator {
  /// Compares goldens stored relative to [testFile].
  SteadyGoldenComparator(super.testFile);

  /// The most one channel of a pixel may differ by, out of 255.
  static const int maxStep = 64;

  /// The largest share of pixels that may differ at all.
  static const double maxChanged = 0.02;

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    final saved = Uint8List.fromList(await getGoldenBytes(golden));
    final result = await GoldenFileComparator.compareLists(imageBytes, saved);
    try {
      if (result.passed) return true;
      final step = await _largestStep(imageBytes, saved);
      if (step != null && step <= maxStep && result.diffPercent <= maxChanged) {
        return true;
      }
      final error = await generateFailureOutput(result, golden, basedir);
      throw FlutterError(
        '$error\nLargest change to one pixel: '
        '${step == null ? 'not compared, sizes differ' : '$step of 255'}. '
        'Allowed: $maxStep, on at most ${maxChanged * 100}% of pixels.',
      );
    } finally {
      result.dispose();
    }
  }

  /// The largest difference in any channel of any pixel, or null when the
  /// pictures aren't the same size.
  Future<int?> _largestStep(Uint8List a, Uint8List b) async {
    final (widthA, heightA, pixelsA) = await _pixels(a);
    final (widthB, heightB, pixelsB) = await _pixels(b);
    if (widthA != widthB || heightA != heightB) return null;
    var largest = 0;
    for (var i = 0; i < pixelsA.length; i++) {
      final step = (pixelsA[i] - pixelsB[i]).abs();
      if (step > largest) largest = step;
    }
    return largest;
  }

  Future<(int, int, Uint8List)> _pixels(Uint8List png) async {
    final codec = await ui.instantiateImageCodec(png);
    final image = (await codec.getNextFrame()).image;
    final data = await image.toByteData();
    final pixels = (image.width, image.height, data!.buffer.asUint8List());
    image.dispose();
    codec.dispose();
    return pixels;
  }
}
