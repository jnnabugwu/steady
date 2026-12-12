import 'dart:math' as math;
import 'dart:typed_data';

import 'package:failures/failures.dart';

/// The most pixels a meal photo is sent with: about 1.15 megapixels
/// (docs/technical_decisions.md, "Steady is the food log", item 3), which
/// is 1,268 × 951 for a 4:3 photo, about 1,600 tokens.
const int foodPhotoMaxPixels = 1205862; // 1.15 × 1024 × 1024

/// The longest side a meal photo is sent with, in pixels.
const int foodPhotoMaxLongSide = 1568;

/// The JPEG quality a meal photo is re-encoded at.
const int foodPhotoJpegQuality = 85;

/// The size a [width] × [height] photo is shrunk to: no bigger than
/// [foodPhotoMaxPixels] in all and [foodPhotoMaxLongSide] on its long side,
/// keeping its shape. A photo already within both is kept as it is (never
/// enlarged).
({int width, int height}) foodPhotoSize(int width, int height) {
  if (width <= 0 || height <= 0) return (width: width, height: height);
  final long = math.max(width, height);
  final scale = math.min(
    1,
    math.min(
      foodPhotoMaxLongSide / long,
      math.sqrt(foodPhotoMaxPixels / (width * height)),
    ),
  );
  if (scale >= 1) return (width: width, height: height);
  return (
    width: math.max(1, (width * scale).floor()),
    height: math.max(1, (height * scale).floor()),
  );
}

/// Whether Steady may use the camera, as iOS says.
enum CameraPermission {
  /// Never asked.
  notDetermined,

  /// Turned off, in Settings → Steady → Camera. iOS may say this before
  /// it was ever asked, so ask whenever it isn't [allowed].
  denied,

  /// Not allowed on this iPhone (Screen Time, a profile); Settings can't
  /// change it.
  restricted,

  /// Allowed.
  allowed,
}

/// The camera's permission, and whether Steady has asked for it on this
/// install (iOS may report [CameraPermission.denied] before it ever has).
typedef CameraPermissionStatus = ({CameraPermission permission, bool asked});

/// Where a meal photo comes from besides the camera's preview (#230): the
/// camera permission and the system photo picker, which needs no
/// photo-library permission. iOS only (`steady/food_photo`).
abstract class FoodPhotoSource {
  /// The camera's permission and whether Steady asked. Never asks.
  ResultFuture<CameraPermissionStatus> cameraPermission();

  /// Asks for the camera (iOS's sheet, if iOS will show it), records that
  /// Steady asked, and returns the permission.
  ResultFuture<CameraPermission> requestCameraAccess();

  /// The system photo picker: one picture, as image bytes (upright, with
  /// no metadata), or `null` when the person cancelled.
  ResultFuture<Uint8List?> pickPhoto();
}

/// Shrinks a photo to [foodPhotoSize] and re-encodes it as a JPEG with no
/// metadata at all: no location, no camera details, no orientation (it's
/// turned upright first).
abstract class FoodPhotoShrinker {
  /// The photo [original] (a JPEG, PNG or other decodable image), shrunk.
  /// `FoodPhotoUnreadableFailure` when it isn't a picture.
  ResultFuture<Uint8List> shrink(Uint8List original);
}

/// Where a meal's photo waits for its estimate (#230): the app's caches
/// directory, excluded from backups, one file per meal (named by the
/// meal's id). Deleted when the estimate comes back, when the meal is
/// discarded, reviewed or expires, and by [sweep].
abstract class FoodPhotoStore {
  /// Keeps [jpeg] for the meal [mealId], replacing any.
  ResultFuture<Unit> keep(String mealId, Uint8List jpeg);

  /// The meal [mealId]'s photo, or `null` when there's none (deleted, or
  /// swept).
  ResultFuture<Uint8List?> read(String mealId);

  /// Deletes the meal [mealId]'s photo. Nothing when there's none.
  ResultFuture<Unit> delete(String mealId);

  /// Deletes every photo whose meal isn't in [waiting], and every one
  /// older than a day. Returns how many it deleted.
  ResultFuture<int> sweep({required Set<String> waiting});
}

/// Why a photo couldn't be used.
sealed class FoodPhotoFailure extends Failure {
  /// Creates the failure.
  const FoodPhotoFailure(super.message, {super.cause});
}

/// The bytes aren't a picture Steady can read.
final class FoodPhotoUnreadableFailure extends FoodPhotoFailure {
  /// Creates the failure.
  const FoodPhotoUnreadableFailure({
    String message = 'That picture couldn’t be read.',
    super.cause,
  }) : super(message);
}

/// The photo couldn't be kept, read or deleted on this iPhone.
final class FoodPhotoStorageFailure extends FoodPhotoFailure {
  /// Creates the failure.
  const FoodPhotoStorageFailure(super.message, {super.cause});
}

/// The camera couldn't start or take the picture.
final class FoodPhotoCameraFailure extends FoodPhotoFailure {
  /// Creates the failure.
  const FoodPhotoCameraFailure(super.message, {super.cause});
}

/// A photo meal whose photo is gone (deleted, or more than a day old): it
/// can't be sent again.
final class FoodPhotoGoneFailure extends FoodPhotoFailure {
  /// Creates the failure.
  const FoodPhotoGoneFailure({
    String message = 'The photo isn’t on this iPhone any more.',
    super.cause,
  }) : super(message);
}
