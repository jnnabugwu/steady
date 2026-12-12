import 'dart:isolate';
import 'dart:typed_data';

import 'package:failures/failures.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:image/image.dart' as img;

/// A [FoodPhotoShrinker] in Dart (`package:image`), on another isolate so
/// the screen never stalls: decodes the photo, turns it upright by its EXIF
/// orientation, shrinks it to [foodPhotoSize] and re-encodes it as a JPEG
/// at [foodPhotoJpegQuality] with no EXIF (no location, no camera details)
/// and no colour profile.
class ImageFoodPhotoShrinker implements FoodPhotoShrinker {
  /// Creates the shrinker.
  const ImageFoodPhotoShrinker();

  @override
  ResultFuture<Uint8List> shrink(Uint8List original) async {
    try {
      final jpeg = await Isolate.run(() => shrinkFoodPhotoNow(original));
      if (jpeg == null) return const Err(FoodPhotoUnreadableFailure());
      return Ok(jpeg);
    } on Object catch (e) {
      return Err(FoodPhotoUnreadableFailure(cause: e));
    }
  }
}

/// [ImageFoodPhotoShrinker]'s work, on the calling isolate: the shrunk
/// JPEG, or `null` when [original] isn't a picture.
Uint8List? shrinkFoodPhotoNow(Uint8List original) {
  final decoded = img.decodeImage(original);
  if (decoded == null) return null;
  final upright = img.bakeOrientation(decoded);
  final size = foodPhotoSize(upright.width, upright.height);
  final unchanged =
      size.width == upright.width && size.height == upright.height;
  // Nothing about where or how it was taken goes with it.
  final shrunk =
      (unchanged
            ? upright
            : img.copyResize(
                upright,
                width: size.width,
                height: size.height,
                interpolation: img.Interpolation.average,
              ))
        ..exif = img.ExifData()
        ..iccProfile = null
        ..textData = null;
  return img.encodeJpg(shrunk, quality: foodPhotoJpegQuality);
}
