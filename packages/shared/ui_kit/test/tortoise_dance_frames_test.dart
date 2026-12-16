import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

void main() {
  testWidgets('dance frames are padded see-through PNGs that move', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final frames = await renderTortoiseDanceFrames(
        TortoiseDance.hop,
        height: 100,
        frames: 8,
      );
      expect(frames, hasLength(8));
      expect(frames[1], isNot(frames[0]));
      final codec = await ui.instantiateImageCodec(frames.first);
      final image = (await codec.getNextFrame()).image;
      expect(image.height, 140);
      final rgba = (await image.toByteData())!;
      expect(rgba.getUint8(3), 0, reason: 'the corner is see-through');
      final dump = Platform.environment['DUMP_FRAMES'];
      if (dump != null) {
        for (var i = 0; i < frames.length; i++) {
          File('$dump/frame$i.png').writeAsBytesSync(frames[i]);
        }
      }
    });
  });
}
