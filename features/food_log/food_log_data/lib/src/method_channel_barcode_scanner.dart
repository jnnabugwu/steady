import 'package:failures/failures.dart';
import 'package:flutter/services.dart';
import 'package:food_log_data/src/method_channel_label_reader.dart';
import 'package:food_log_domain/food_log_domain.dart';

/// The `steady/barcode` channel contract (#238). The native side is
/// `app/ios/Runner/BarcodeScannerChannel.swift`; change both together.
///
/// One method, `scan`: asks for the camera wherever it isn't already
/// allowed, then shows VisionKit's live scanner for EAN-13, UPC-A and UPC-E
/// and closes it on the first code read. Nothing is photographed or kept:
/// only the code's digits come back. Answers:
///
/// - `{status: scanned, code: "0009800895250", symbology: "ean13" | "upce"}`;
/// - `{status: cancelled}`: the person closed the scanner;
/// - or an error, with the label reader's codes ([LabelReaderChannel]):
///   `cameraDenied`, `cameraUnavailable` (also: this iPhone can't scan),
///   or `recognitionFailed`.
abstract final class BarcodeScannerChannel {
  /// The method channel's name.
  static const String name = 'steady/barcode';

  /// Method: the scanner.
  static const String scanMethod = 'scan';

  /// `symbology` for a UPC-E code, which is expanded to UPC-A.
  static const String upcE = 'upce';
}

/// [BarcodeScanner] over the `steady/barcode` channel: VisionKit's scanner
/// on the iPhone. A code that isn't a valid EAN-13, UPC-A or UPC-E
/// ([normalizeBarcode]) fails as [FoodCameraFailedFailure], so the person
/// can scan again.
final class MethodChannelBarcodeScanner implements BarcodeScanner {
  /// Creates the scanner on [channel] (the real one by default).
  MethodChannelBarcodeScanner({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel(BarcodeScannerChannel.name);

  final MethodChannel _channel;

  @override
  ResultFuture<String?> scanBarcode() async {
    final Object? answer;
    try {
      answer = await _channel.invokeMethod<Object?>(
        BarcodeScannerChannel.scanMethod,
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
      case 'scanned':
        final code = answer['code'];
        final barcode = code is String
            ? normalizeBarcode(
                code,
                upcE: answer['symbology'] == BarcodeScannerChannel.upcE,
              )
            : null;
        if (barcode == null) {
          return Err(FoodCameraFailedFailure(cause: 'Not a barcode: $code'));
        }
        return Ok(barcode);
      default:
        return Err(
          FoodCameraFailedFailure(cause: 'Unexpected answer: $answer'),
        );
    }
  }
}
