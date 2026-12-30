import 'dart:io';

import 'package:checkin_presentation/checkin_presentation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:steady/providers.dart';

void main() {
  test('Charles keeps moving in the app, and not in tests (#518)', () {
    final container = ProviderContainer.test(
      overrides: appProviderOverridesFor(isIOS: true),
    );
    expect(container.read(charlesIdlesProvider), isFalse);
    // `main` can't run in a test, so this reads it.
    expect(
      File('lib/main.dart').readAsStringSync(),
      contains('charlesIdlesProvider.overrideWithValue(true)'),
    );
  });
}
