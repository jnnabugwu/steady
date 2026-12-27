import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Shapes drawn by hand, and marks rounded to their own height: not on the
/// corner scale.
const _drawings = {
  'packages/shared/ui_kit/lib/src/widgets/steady_cartoons.dart',
  'packages/shared/ui_kit/lib/src/widgets/steady_ruler_picker.dart',
};

void main() {
  test('no screen writes a corner as a number: SteadyRadii has the four '
      'sizes (#490)', () {
    // Tests run from the package, one level under the repository.
    final root = Directory.current.parent;
    final number = RegExp(r'(?:Radius\.circular\(|\bradius:)\s*\d');
    final found = <String>[];
    var read = 0;
    for (final top in ['app/lib', 'features', 'packages/shared']) {
      for (final file in Directory(
        '${root.path}/$top',
      ).listSync(recursive: true, followLinks: false).whereType<File>()) {
        final path = file.path.substring(root.path.length + 1);
        if (!path.endsWith('.dart') ||
            !path.contains('/lib/') ||
            _drawings.contains(path)) {
          continue;
        }
        read++;
        final source = file.readAsStringSync();
        for (final match in number.allMatches(source)) {
          final line = '\n'.allMatches(source.substring(0, match.start)).length;
          found.add('$path:${line + 1}');
        }
      }
    }
    expect(read, greaterThan(100), reason: 'The sources were not found.');
    expect(found, isEmpty);
  });
}
