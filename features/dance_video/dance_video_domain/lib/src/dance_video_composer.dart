import 'dart:typed_data';

import 'package:dance_video_domain/src/dance_recording.dart';
import 'package:failures/failures.dart';

/// Lays the dance's frames over a video, on the phone.
abstract interface class DanceVideoComposer {
  /// Makes a new temporary video from the one at [videoPath] with [frames]
  /// (PNGs, looping at [fps]) centred at [placement], whose height is the
  /// frame's. Answers its path.
  ResultFuture<String> compose({
    required String videoPath,
    required List<Uint8List> frames,
    required int fps,
    required DancePlacement placement,
  });
}
