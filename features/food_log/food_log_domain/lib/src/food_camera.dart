import 'package:failures/failures.dart';
import 'package:food_log_domain/src/nutrition_label.dart';

/// Reads a Nutrition Facts panel with the iPhone's camera (#239): the
/// camera, then Apple's Vision text recognition, both on the iPhone.
///
/// **Nothing leaves the phone.** The photo isn't sent, kept or saved to the
/// photo library; it's dropped once its text is read. Free: no model call,
/// no estimate consent, no limit.
abstract interface class LabelReader {
  /// Opens the camera and reads the panel the person photographs. `Ok(null)`
  /// when they closed the camera without taking one. A reading with nothing
  /// in it ([NutritionLabel.isEmpty]) means no panel was found. Fails with a
  /// [FoodCameraFailure].
  ResultFuture<NutritionLabel?> readLabel();
}

/// Why the camera couldn't read a label or scan a barcode. Mapped from the
/// native channel's errors at the `food_log_data` boundary (CLAUDE.md §9).
sealed class FoodCameraFailure extends Failure {
  /// Creates the failure with a plain-English [message].
  const FoodCameraFailure(super.message, {super.cause});
}

/// Steady isn't allowed to use the camera: the person said no, or turned it
/// off in Settings → Steady. Only Settings turns it back on.
final class FoodCameraDeniedFailure extends FoodCameraFailure {
  /// Creates the failure; [message] defaults to plain-English copy.
  const FoodCameraDeniedFailure({
    String message = 'Steady is not allowed to use the camera.',
    super.cause,
  }) : super(message);
}

/// This device has no camera Steady can use (or, for barcodes, can't scan).
final class FoodCameraUnavailableFailure extends FoodCameraFailure {
  /// Creates the failure; [message] defaults to plain-English copy.
  const FoodCameraUnavailableFailure({
    String message = "The camera isn't available on this device.",
    super.cause,
  }) : super(message);
}

/// The camera or the recognition failed for another reason. Trying again
/// may work.
final class FoodCameraFailedFailure extends FoodCameraFailure {
  /// Creates the failure; [message] defaults to plain-English copy.
  const FoodCameraFailedFailure({
    String message = 'The camera stopped before it could read anything.',
    super.cause,
  }) : super(message);
}
