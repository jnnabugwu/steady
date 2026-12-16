import 'dart:typed_data';

import 'package:failures/failures.dart';

/// A video chosen from the library, copied to a temporary file.
typedef DanceChosenVideo = ({
  String path,
  Uint8List poster,
  int width,
  int height,
  int seconds,
});

/// The system video picker. It needs no photo permission.
// One method, but an interface: the data layer implements it.
abstract interface class DanceVideoPicker {
  /// The chosen video, or `null` when cancelled.
  ResultFuture<DanceChosenVideo?> pick();
}
