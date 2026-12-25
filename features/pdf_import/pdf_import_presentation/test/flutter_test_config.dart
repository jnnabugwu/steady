import 'dart:async';

import 'package:golden_testing/golden_testing.dart';

/// `flutter test` runs every test file in this package through this.
Future<void> testExecutable(FutureOr<void> Function() testMain) =>
    withSteadyGoldens(testMain);
