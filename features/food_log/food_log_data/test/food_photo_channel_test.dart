import 'package:failures/failures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_log_data/food_log_data.dart';
import 'package:food_log_domain/food_log_domain.dart';

/// `steady/food_photo`'s wire format, as `FoodPhotoChannel.swift` speaks
/// it: our reading of the Swift side, not a recording.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel(foodPhotoChannelName);
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late List<MethodCall> calls;
  late Object? Function(MethodCall call) answer;

  setUp(() {
    calls = [];
    answer = (_) => null;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return answer(call);
    });
  });

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  const source = MethodChannelFoodPhotoSource();

  test(
    'cameraPermission decodes the status and whether Steady asked',
    () async {
      answer = (_) => {'status': 'denied', 'asked': false};
      final result = await source.cameraPermission();
      expect((result as Ok<CameraPermissionStatus>).value, (
        permission: CameraPermission.denied,
        asked: false,
      ));
      expect(calls.single.method, 'cameraPermission');
    },
  );

  test('requestCameraAccess returns what iOS says after asking', () async {
    answer = (_) => 'allowed';
    expect(
      (await source.requestCameraAccess() as Ok<CameraPermission>).value,
      CameraPermission.allowed,
    );
    answer = (_) => 'restricted';
    expect(
      (await source.requestCameraAccess() as Ok<CameraPermission>).value,
      CameraPermission.restricted,
    );
  });

  test('pickPhoto: the bytes, or null for a cancel', () async {
    answer = (_) => Uint8List.fromList([0xFF, 0xD8, 0xFF]);
    expect((await source.pickPhoto() as Ok<Uint8List?>).value, [
      0xFF,
      0xD8,
      0xFF,
    ]);
    answer = (_) => null;
    expect((await source.pickPhoto() as Ok<Uint8List?>).value, isNull);
  });

  test('excludeFromBackup sends the path', () async {
    await source.excludeFromBackup('/caches/food_photos/a.jpg');
    expect(calls.single.method, 'excludeFromBackup');
    expect(calls.single.arguments, {'path': '/caches/food_photos/a.jpg'});
  });

  test(
    'an unknown answer or a platform error is a PlatformChannelFailure',
    () async {
      answer = (_) => 'maybe';
      expect(
        await source.requestCameraAccess(),
        isA<Err<CameraPermission>>().having(
          (e) => e.failure,
          'failure',
          isA<PlatformChannelFailure>(),
        ),
      );
      answer = (_) => throw PlatformException(code: 'busy');
      expect(
        await source.pickPhoto(),
        isA<Err<Uint8List?>>().having(
          (e) => e.failure,
          'failure',
          isA<PlatformChannelFailure>().having((f) => f.code, 'code', 'busy'),
        ),
      );
    },
  );
}
