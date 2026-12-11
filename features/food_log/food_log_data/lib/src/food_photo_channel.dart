import 'package:failures/failures.dart';
import 'package:flutter/services.dart';
import 'package:food_log_domain/food_log_domain.dart';

/// The meal photos' channel name (#230). The iOS side is `SteadyFoodPhoto`
/// in `app/ios/Runner/FoodPhotoChannel.swift`; change both together.
const foodPhotoChannelName = 'steady/food_photo';

/// A [FoodPhotoSource] over the `steady/food_photo` channel, iOS only.
/// Thin: it marshals.
///
/// Wire format (Dart → iOS):
/// - `cameraPermission` returns `{"status": "notDetermined" | "denied" |
///   "restricted" | "allowed", "asked": bool}`. Never asks.
/// - `requestCameraAccess` asks for the camera (`AVCaptureDevice
///   .requestAccess`, whatever the status says, since iOS can say denied
///   before it ever asked), records that Steady asked, and returns the
///   status.
/// - `pickPhoto` shows the system photo picker (`PHPickerViewController`,
///   one image, no photo-library permission) and returns the picture as a
///   JPEG (upright, at most 3,000 px on its long side, no metadata), or
///   `null` when cancelled.
/// - `excludeFromBackup` with `{"path"}` sets the file's
///   `isExcludedFromBackup`.
///
/// Errors are `PlatformChannelFailure`s.
class MethodChannelFoodPhotoSource implements FoodPhotoSource {
  /// Creates it on [channel] (the real one by default).
  const MethodChannelFoodPhotoSource({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel(foodPhotoChannelName);

  final MethodChannel _channel;

  @override
  ResultFuture<CameraPermissionStatus> cameraPermission() => _invoke(
    'cameraPermission',
    decode: (reply) => switch (reply) {
      {'status': final Object? status, 'asked': final bool asked} => (
        permission: _decodePermission(status),
        asked: asked,
      ),
      _ => throw FormatException('Unknown camera permission', reply),
    },
  );

  @override
  ResultFuture<CameraPermission> requestCameraAccess() =>
      _invoke('requestCameraAccess', decode: _decodePermission);

  @override
  ResultFuture<Uint8List?> pickPhoto() => _invoke(
    'pickPhoto',
    decode: (reply) => switch (reply) {
      null => null,
      final Uint8List bytes when bytes.isNotEmpty => bytes,
      _ => throw FormatException('Unknown picked photo', reply),
    },
  );

  /// Marks the file at [path] excluded from backups. Errors are ignored by
  /// the caller (`FileFoodPhotoStore`), so this one throws them.
  Future<void> excludeFromBackup(String path) async {
    await _channel.invokeMethod<void>('excludeFromBackup', {'path': path});
  }

  static CameraPermission _decodePermission(Object? reply) => switch (reply) {
    'allowed' => CameraPermission.allowed,
    'denied' => CameraPermission.denied,
    'restricted' => CameraPermission.restricted,
    'notDetermined' => CameraPermission.notDetermined,
    _ => throw FormatException('Unknown camera permission', reply),
  };

  Future<Result<T>> _invoke<T>(
    String method, {
    required T Function(Object? reply) decode,
    Object? arguments,
  }) async {
    try {
      final reply = await _channel.invokeMethod<Object?>(method, arguments);
      return Ok(decode(reply));
    } on PlatformException catch (e) {
      return Err(
        PlatformChannelFailure(
          'Food photo: $method failed: ${e.message ?? e.code}',
          code: e.code,
          cause: e,
        ),
      );
    } on MissingPluginException catch (e) {
      return Err(
        PlatformChannelFailure(
          'Food photo: $method is not available here',
          cause: e,
        ),
      );
    } on FormatException catch (e) {
      return Err(
        PlatformChannelFailure(
          'Food photo: $method answered something unexpected',
          cause: e,
        ),
      );
    }
  }
}
