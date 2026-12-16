import 'package:dance_video_data/dance_video_data.dart';
import 'package:dance_video_domain/dance_video_domain.dart';
import 'package:failures/failures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('steady/dance_video');

  void answer(Future<Object?> Function(MethodCall) handler) =>
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, handler);

  test('reads both permissions and whether Steady asked', () async {
    answer(
      (_) async => {
        'camera': 'allowed',
        'microphone': 'notDetermined',
        'asked': true,
      },
    );
    final result = await MethodChannelDanceCameraPermissions().status();
    expect((result as Ok<DancePermissions>).value, (
      camera: DancePermission.allowed,
      microphone: DancePermission.notDetermined,
      asked: true,
    ));
  });

  test('a status it does not know reads as denied', () async {
    answer((_) async => 'limited');
    final result = await MethodChannelDanceCameraPermissions().requestCamera();
    expect((result as Ok<DancePermission>).value, DancePermission.denied);
  });

  test('a platform error is a Failure', () async {
    answer((_) async => throw PlatformException(code: 'boom'));
    final result = await MethodChannelDanceCameraPermissions().status();
    expect(result, isA<Err<DancePermissions>>());
  });
}
