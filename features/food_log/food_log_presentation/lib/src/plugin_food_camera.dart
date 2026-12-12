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
/// Platform only: no unit test reaches it, except
/// [deleteTemporaryPicture]. Its permission is asked first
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
        return const Err(FoodPhotoCameraFailure('This iPhone has no camera'));
      }
      final controller = CameraController(
        camera,
        ResolutionPreset.veryHigh,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );
      // Kept only once it's ready: one that failed to start is let go.
      try {
        await controller.initialize();
        await controller.setFlashMode(FlashMode.off);
      } on Object {
        await controller.dispose();
        rethrow;
      }
      _controller = controller;
      return const Ok(unit);
    } on CameraException catch (e) {
      return Err(
        FoodPhotoCameraFailure(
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
      return const Err(FoodPhotoCameraFailure('The camera isn’t ready'));
    }
    final XFile file;
    try {
      file = await controller.takePicture();
    } on CameraException catch (e) {
      return Err(
        FoodPhotoCameraFailure(
          'The picture couldn’t be taken: ${e.description ?? e.code}',
          cause: e,
        ),
      );
    }
    // Nothing lingers: the shrunk copy is what's kept, and only while its
    // estimate waits. The temporary file goes whether or not it was read.
    Result<Uint8List> read;
    try {
      read = Ok(await file.readAsBytes());
    } on FileSystemException catch (e) {
      read = Err(
        FoodPhotoCameraFailure(
          'The picture couldn’t be read: ${e.message}',
          cause: e,
        ),
      );
    } finally {
      final deleted = await deleteTemporaryPicture(file.path);
      if (deleted case Err(:final failure)) read = Err(failure);
    }
    return read;
  }

  @override
  Future<void> close() async {
    final controller = _controller;
    _controller = null;
    await controller?.dispose();
  }
}

/// Deletes the camera's temporary picture at [path]. One that's already
/// gone counts as deleted; any other failure is a [FoodPhotoCameraFailure], so
/// a picture left on disk is never reported as cleaned up.
@visibleForTesting
Future<Result<Unit>> deleteTemporaryPicture(String path) async {
  try {
    await File(path).delete();
    return const Ok(unit);
  } on PathNotFoundException {
    return const Ok(unit);
  } on FileSystemException catch (e) {
    return Err(
      FoodPhotoCameraFailure(
        'The picture’s temporary file couldn’t be deleted: ${e.message}',
        cause: e,
      ),
    );
  }
}
