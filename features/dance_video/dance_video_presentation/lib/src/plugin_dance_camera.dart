import 'dart:io';

import 'package:camera/camera.dart';
import 'package:dance_video_domain/dance_video_domain.dart';
import 'package:dance_video_presentation/src/dance_camera.dart';
import 'package:failures/failures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// A [DanceCamera] on the `camera` plugin: 1920×1080, held upright. The
/// plugin writes recordings to the temp directory, so they're never in a
/// backup.
///
/// Platform only: no unit test reaches it.
class PluginDanceCamera implements DanceCamera {
  CameraController? _controller;

  static Failure _failure(String what, CameraException e) =>
      UnknownFailure('$what: ${e.description ?? e.code}', cause: e);

  @override
  Future<Result<Unit>> open({
    required DanceLens lens,
    required bool sound,
  }) async {
    try {
      final cameras = await availableCameras();
      final wanted = switch (lens) {
        DanceLens.front => CameraLensDirection.front,
        DanceLens.back => CameraLensDirection.back,
      };
      final camera =
          cameras.where((c) => c.lensDirection == wanted).firstOrNull ??
          cameras.firstOrNull;
      if (camera == null) {
        return const Err(UnknownFailure('This iPhone has no camera'));
      }
      final controller = CameraController(
        camera,
        ResolutionPreset.veryHigh,
        enableAudio: sound,
      );
      try {
        await controller.initialize();
        await controller.lockCaptureOrientation(DeviceOrientation.portraitUp);
      } on Object {
        await controller.dispose();
        rethrow;
      }
      _controller = controller;
      return const Ok(unit);
    } on CameraException catch (e) {
      return Err(_failure('The camera couldn’t start', e));
    }
  }

  @override
  Widget preview() => switch (_controller) {
    final controller? when controller.value.isInitialized => CameraPreview(
      controller,
    ),
    _ => const SizedBox.shrink(),
  };

  @override
  Future<Result<Unit>> startRecording() async {
    final controller = _controller;
    if (controller == null) {
      return const Err(UnknownFailure('The camera isn’t ready'));
    }
    try {
      await controller.startVideoRecording();
      return const Ok(unit);
    } on CameraException catch (e) {
      return Err(_failure('Recording couldn’t start', e));
    }
  }

  @override
  Future<Result<String>> stopRecording() async {
    final controller = _controller;
    if (controller == null) {
      return const Err(UnknownFailure('The camera isn’t ready'));
    }
    try {
      return Ok((await controller.stopVideoRecording()).path);
    } on CameraException catch (e) {
      return Err(_failure('The video couldn’t be saved', e));
    }
  }

  @override
  Future<void> close() async {
    final controller = _controller;
    _controller = null;
    await controller?.dispose();
  }
}

/// Deletes the temporary video at [path], if it's there.
Future<void> deleteDanceRecording(String path) async {
  try {
    await File(path).delete();
  } on FileSystemException {
    // Already gone, or left for the system to clear from temp.
  }
}
