import 'package:failures/failures.dart';
import 'package:flutter/services.dart';
import 'package:food_log_data/src/nutrition_label_parser.dart';
import 'package:food_log_domain/food_log_domain.dart';

/// The `steady/label_reader` channel contract (#239). The native side is
/// `app/ios/Runner/LabelReaderChannel.swift`; change both together.
///
/// One method, `read`: asks for the camera wherever it isn't already
/// allowed (iOS 27 can say "denied" before it ever asked), shows the
/// camera, and runs Vision's accurate text recognition on the photo, on the
/// iPhone. The photo is never written to disk, sent or saved to the
/// library; it's dropped once read. Answers:
///
/// - `{status: read, text: [{text, x, y, w, h}, …]}`: what was read, each
///   piece with its box (0 to 1, from the photo's top-left corner);
/// - `{status: cancelled}`: the person closed the camera;
/// - or an error with one of the codes below.
abstract final class LabelReaderChannel {
  /// The method channel's name.
  static const String name = 'steady/label_reader';

  /// Method: the camera, then the reading.
  static const String readMethod = 'read';

  /// Code: Steady isn't allowed to use the camera.
  static const String cameraDeniedCode = 'cameraDenied';

  /// Code: there's no camera here (the Simulator).
  static const String cameraUnavailableCode = 'cameraUnavailable';

  /// Code: the text recognition failed.
  static const String recognitionFailedCode = 'recognitionFailed';
}

/// The [FoodCameraFailure] for a channel error [code]. Shared with the
/// barcode scanner's channel, whose codes are the same.
FoodCameraFailure foodCameraFailureFromCode(String code, {Object? cause}) =>
    switch (code) {
      LabelReaderChannel.cameraDeniedCode => FoodCameraDeniedFailure(
        cause: cause,
      ),
      LabelReaderChannel.cameraUnavailableCode => FoodCameraUnavailableFailure(
        cause: cause,
      ),
      _ => FoodCameraFailedFailure(cause: cause),
    };

/// [LabelReader] over the `steady/label_reader` channel: the camera and
/// Vision on the iPhone, then [parseNutritionLabel] in Dart.
final class MethodChannelLabelReader implements LabelReader {
  /// Creates the reader on [channel] (the real one by default).
  MethodChannelLabelReader({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel(LabelReaderChannel.name);

  final MethodChannel _channel;

  @override
  ResultFuture<NutritionLabel?> readLabel() async {
    final Object? answer;
    try {
      answer = await _channel.invokeMethod<Object?>(
        LabelReaderChannel.readMethod,
      );
    } on PlatformException catch (e) {
      return Err(foodCameraFailureFromCode(e.code, cause: e));
    } on MissingPluginException catch (e) {
      return Err(FoodCameraUnavailableFailure(cause: e));
    }
    if (answer is! Map) {
      return Err(FoodCameraFailedFailure(cause: 'Unexpected answer: $answer'));
    }
    switch (answer['status']) {
      case 'cancelled':
        return const Ok(null);
      case 'read':
        final text = answer['text'];
        final pieces = [
          if (text is List)
            for (final piece in text) ?RecognizedText.fromWire(piece),
        ];
        return Ok(parseNutritionLabel(pieces));
      default:
        return Err(
          FoodCameraFailedFailure(cause: 'Unexpected answer: $answer'),
        );
    }
  }
}
