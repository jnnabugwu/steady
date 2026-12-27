import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Drawings and shared pictures keep one look whatever the theme is, and the
/// camera screen's controls sit on the camera's picture.
const _fixed = {
  'app/lib/sticker_art.dart',
  'app/lib/stickers.dart',
  'features/dance_video/dance_video_presentation/lib/src/dance_camera_module.dart',
  'packages/shared/ui_kit/lib/src/design_tokens.dart',
  'packages/shared/ui_kit/lib/src/steady_palette.dart',
  'packages/shared/ui_kit/lib/src/steady_theme.dart',
  'packages/shared/ui_kit/lib/src/widgets/steady_cartoons.dart',
  'packages/shared/ui_kit/lib/src/widgets/steady_tortoise.dart',
};

/// The sticker preview's own backdrop, and a mask only its alpha counts in.
const _literals = {
  'app/lib/sticker_sheet.dart',
  'packages/shared/ui_kit/lib/src/widgets/steady_ruler_picker.dart',
};

void main() {
  test("screens read the theme's colors, never a fixed one (#488)", () {
    // Tests run from the package, one level under the repository.
    final root = Directory.current.parent;
    // Charles's and the stickers' own colors are fixed on purpose.
    final fixed = RegExp(
      r'\bSteadyColors\.(?!mascot|sticker)\w+|'
      r'\bSteadyType\.(headline|cardTitle|metricValue|body|eyebrow|label)\b',
    );
    // A see-through white or black shows only on dark or only on light.
    final literal = RegExp(
      r'\bColor\(0x(?!00)|\bColor\.from|\bColors\.(?!transparent)',
    );
    final found = <String>[];
    var read = 0;
    for (final top in ['app/lib', 'features', 'packages/shared']) {
      for (final file in Directory(
        '${root.path}/$top',
      ).listSync(recursive: true, followLinks: false).whereType<File>()) {
        final path = file.path.substring(root.path.length + 1);
        if (!path.endsWith('.dart') ||
            !path.contains('/lib/') ||
            path.contains('/ui_kit/lib/src/stickers/') ||
            _fixed.contains(path)) {
          continue;
        }
        read++;
        for (final (i, line) in file.readAsLinesSync().indexed) {
          if (line.trimLeft().startsWith('//')) continue;
          if (fixed.hasMatch(line) ||
              !_literals.contains(path) && literal.hasMatch(line)) {
            found.add('$path:${i + 1}');
          }
        }
      }
    }
    expect(read, greaterThan(100), reason: 'The sources were not found.');
    expect(
      found,
      isEmpty,
      reason: 'Use context.steadyColors and context.steadyType.',
    );
  });
}
