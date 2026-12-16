import 'package:dance_video_domain/dance_video_domain.dart';
import 'package:failures/failures.dart';
import 'package:flutter/widgets.dart';

/// The camera behind Film with Charles: a preview and a video recording.
/// One per opening of the camera; [close] when it goes. The real one is
/// `PluginDanceCamera`.
abstract class DanceCamera {
  /// Starts the [lens] camera, recording the microphone only if [sound].
  Future<Result<Unit>> open({required DanceLens lens, required bool sound});

  /// The live preview (9:16 upright), once [open] succeeded.
  Widget preview();

  /// Starts recording.
  Future<Result<Unit>> startRecording();

  /// Ends the recording: the temporary video file's path.
  Future<Result<String>> stopRecording();

  /// Stops the camera. Safe to call more than once.
  Future<void> close();
}
