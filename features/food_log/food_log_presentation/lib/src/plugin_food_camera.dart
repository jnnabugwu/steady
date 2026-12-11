import 'dart:io';
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:failures/failures.dart';
import 'package:flutter/widgets.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_presentation/src/food_camera.dart';

/// A [FoodCamera] on the `camera` plugin (#230): the back camera at
/// [ResolutionPreset.veryHigh] (1920 × 1080; the photo is shrunk to about
/// 1.15 MP anyway), JPEG, no audio, so the microphone is never asked for.
/// The picture's temporary file is deleted as soon as it's read.
///
/// Platform only: no unit test reaches it. Its permission is asked first
/// through `FoodPhotoSource`, because the plugin doesn't ask when iOS
/// reports denied.
class PluginFoodCamera implements FoodCamera {
  CameraController? _controller;

  @override
  Future<Result<Unit>> open() async {
    try {
      final cameras = await availableCameras();
      final back = cameras
          .where((c) => c.lensDirection == CameraLensDirection.back)
          .firstOrNull;
      final camera = back ?? cameras.firstOrNull;
      if (camera == null) {
        return const Err(FoodCameraFailure('This iPhone has no camera'));
      }
      final controller = CameraController(
        camera,
        ResolutionPreset.veryHigh,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );
      _controller = controller;
      await controller.initialize();
      await controller.setFlashMode(FlashMode.off);
      return const Ok(unit);
    } on CameraException catch (e) {
      return Err(
        FoodCameraFailure(
          'The camera couldn’t start: ${e.description ?? e.code}',
          cause: e,
        ),
      );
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
  Future<Result<Uint8List>> takePicture() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) {
      return const Err(FoodCameraFailure('The camera isn’t ready'));
    }
    try {
      final file = await controller.takePicture();
      final bytes = await file.readAsBytes();
      // Nothing lingers: the shrunk copy is what's kept, and only until the
      // estimate is back.
      try {
        await File(file.path).delete();
      } on FileSystemException {
        // Already gone.
      }
      return Ok(bytes);
    } on CameraException catch (e) {
      return Err(
        FoodCameraFailure(
          'The picture couldn’t be taken: ${e.description ?? e.code}',
          cause: e,
        ),
      );
    }
  }

  @override
  Future<void> close() async {
    final controller = _controller;
    _controller = null;
    await controller?.dispose();
  }
}
