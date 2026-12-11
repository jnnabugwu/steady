// These tests drive a fake of the native side that follows the
// `steady/barcode` contract (`BarcodeScannerChannel`). They check the
// mapping to a checked barcode and to typed failures. They don't show that
// VisionKit's scanner behaves the way the fake does: only a device run
// shows that.
import 'package:failures/failures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_log_data/food_log_data.dart';
import 'package:food_log_domain/food_log_domain.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel(BarcodeScannerChannel.name);
  late List<MethodCall> calls;

  void answer(Object? Function(MethodCall call) handler) =>
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            calls.add(call);
            return handler(call);
          });

  setUp(() => calls = []);
  tearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null),
  );

  Future<Result<String?>> scan() => MethodChannelBarcodeScanner().scanBarcode();

  test('an EAN-13 comes back as scanned', () async {
    answer(
      (_) => {
        'status': 'scanned',
        'code': '0009800895250',
        'symbology': 'ean13',
      },
    );
    expect((await scan() as Ok<String?>).value, '0009800895250');
    expect(calls.single.method, BarcodeScannerChannel.scanMethod);
  });

  test('a UPC-A gets its leading 0, a UPC-E is expanded', () async {
    answer(
      (_) => {
        'status': 'scanned',
        'code': '009800895250',
        'symbology': 'ean13',
      },
    );
    expect((await scan() as Ok<String?>).value, '0009800895250');
    answer(
      (_) => {'status': 'scanned', 'code': '04252614', 'symbology': 'upce'},
    );
    expect((await scan() as Ok<String?>).value, '0042100005264');
  });

  test('closed without a scan is null', () async {
    answer((_) => {'status': 'cancelled'});
    expect((await scan() as Ok<String?>).value, isNull);
  });

  test('a code that fails its check digit is a failed scan', () async {
    answer(
      (_) => {
        'status': 'scanned',
        'code': '0009800895251',
        'symbology': 'ean13',
      },
    );
    expect(
      (await scan() as Err<String?>).failure,
      isA<FoodCameraFailedFailure>(),
    );
  });

  test('camera errors are typed, as for the label reader', () async {
    for (final (code, type) in [
      (LabelReaderChannel.cameraDeniedCode, FoodCameraDeniedFailure),
      (LabelReaderChannel.cameraUnavailableCode, FoodCameraUnavailableFailure),
      (LabelReaderChannel.recognitionFailedCode, FoodCameraFailedFailure),
    ]) {
      answer((_) => throw PlatformException(code: code));
      expect((await scan() as Err<String?>).failure.runtimeType, type);
    }
  });

  test('no native side (not an iPhone) is unavailable', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    expect(
      (await scan() as Err<String?>).failure,
      isA<FoodCameraUnavailableFailure>(),
    );
  });

  test('an answer it doesn’t know is a failed scan', () async {
    answer((_) => 'scanned');
    expect(
      (await scan() as Err<String?>).failure,
      isA<FoodCameraFailedFailure>(),
    );
    answer((_) => {'status': 'scanned'});
    expect(
      (await scan() as Err<String?>).failure,
      isA<FoodCameraFailedFailure>(),
    );
  });
}
