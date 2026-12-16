import 'package:dance_video_domain/dance_video_domain.dart';
import 'package:failures/failures.dart';
import 'package:flutter/services.dart';

/// [DanceCameraPermissions] over `steady/dance_video`
/// (`app/ios/Runner/DanceVideoChannel.swift`); change both together.
class MethodChannelDanceCameraPermissions implements DanceCameraPermissions {
  /// Creates it over [channel] (tests pass a mocked one).
  MethodChannelDanceCameraPermissions([
    MethodChannel channel = const MethodChannel('steady/dance_video'),
  ]) : _channel = channel;

  final MethodChannel _channel;

  static const _failure = 'The camera permission could not be read.';

  static DancePermission _permission(Object? wire) =>
      DancePermission.values.where((p) => p.name == wire).firstOrNull ??
      DancePermission.denied;

  Future<Result<T>> _call<T>(String method, T Function(Object?) read) async {
    try {
      return Ok(read(await _channel.invokeMethod<Object?>(method)));
    } on PlatformException catch (e) {
      return Err(UnknownFailure(_failure, cause: e));
    } on MissingPluginException catch (e) {
      return Err(UnknownFailure(_failure, cause: e));
    }
  }

  @override
  ResultFuture<DancePermissions> status() => _call('status', (value) {
    final map = value is Map ? value : const <Object?, Object?>{};
    return (
      camera: _permission(map['camera']),
      microphone: _permission(map['microphone']),
      asked: map['asked'] == true,
    );
  });

  @override
  ResultFuture<DancePermission> requestCamera() =>
      _call('requestCamera', _permission);

  @override
  ResultFuture<DancePermission> requestMicrophone() =>
      _call('requestMicrophone', _permission);
}
