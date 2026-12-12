import 'dart:typed_data';

import 'package:failures/failures.dart';
import 'package:flutter/widgets.dart';

/// The Snap a photo screen's camera (#230): its live preview and its
/// shutter. One per opening of the screen; [close] when it goes.
///
/// The real one is `PluginFoodCamera` (the `camera` plugin, back camera,
/// no audio). It's opened only once Steady may use the camera
/// (`FoodPhotoSource`): the plugin itself won't ask when iOS reports
/// denied, so the screen asks first.
abstract class FoodCamera {
  /// Starts the back camera. `FoodPhotoCameraFailure` when it can't.
  Future<Result<Unit>> open();

  /// The live preview, once [open] succeeded.
  Widget preview();

  /// Takes a picture: the image file's bytes as the camera wrote them (a
  /// JPEG, with its EXIF), to be shrunk. `FoodPhotoCameraFailure` when it can't.
  Future<Result<Uint8List>> takePicture();

  /// Stops the camera. Safe to call more than once.
  Future<void> close();
}
