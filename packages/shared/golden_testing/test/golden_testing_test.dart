import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:golden_testing/golden_testing.dart';

/// A 100 × 100 PNG in `0xFF404040`, with [changed] of its pixels [step]
/// lighter.
Future<Uint8List> picture({int changed = 0, int step = 0, int width = 100}) {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder)
    ..drawRect(
      ui.Rect.fromLTWH(0, 0, width.toDouble(), 100),
      ui.Paint()..color = const ui.Color(0xFF404040),
    );
  final paint = ui.Paint()
    ..isAntiAlias = false
    ..color = ui.Color.fromARGB(255, 64 + step, 64 + step, 64 + step);
  for (var i = 0; i < changed; i++) {
    canvas.drawRect(
      ui.Rect.fromLTWH((i % width).toDouble(), (i ~/ width).toDouble(), 1, 1),
      paint,
    );
  }
  return recorder
      .endRecording()
      .toImage(width, 100)
      .then((image) => image.toByteData(format: ui.ImageByteFormat.png))
      .then((data) => data!.buffer.asUint8List());
}

void main() {
  late Directory dir;
  late SteadyGoldenComparator comparator;
  final golden = Uri.parse('saved.png');

  setUp(() async {
    dir = Directory.systemTemp.createTempSync('golden_testing');
    comparator = SteadyGoldenComparator(dir.uri.resolve('some_test.dart'));
    File('${dir.path}/saved.png').writeAsBytesSync(await picture());
  });
  tearDown(() => dir.deleteSync(recursive: true));

  test('the same picture matches', () async {
    expect(await comparator.compare(await picture(), golden), isTrue);
  });

  test('a faint change to a few pixels matches', () async {
    final now = await picture(changed: 100, step: 64);
    expect(await comparator.compare(now, golden), isTrue);
  });

  test('one strongly changed pixel fails', () async {
    final now = await picture(changed: 1, step: 65);
    await expectLater(comparator.compare(now, golden), throwsFlutterError);
  });

  test('a faint change to many pixels fails', () async {
    final now = await picture(changed: 101, step: 3);
    await expectLater(comparator.compare(now, golden), throwsFlutterError);
  });

  test('another size fails, and the pictures are kept to look at', () async {
    final now = await picture(width: 101);
    await expectLater(comparator.compare(now, golden), throwsFlutterError);
    expect(Directory('${dir.path}/failures').existsSync(), isTrue);
  });
}
