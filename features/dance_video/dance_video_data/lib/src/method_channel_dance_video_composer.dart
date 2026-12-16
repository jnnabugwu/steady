import 'package:dance_video_domain/dance_video_domain.dart';
import 'package:failures/failures.dart';
import 'package:flutter/services.dart';

/// [DanceVideoComposer] over `steady/dance_video` (`compose`); the Swift
/// side is `DanceVideoComposer.swift`.
class MethodChannelDanceVideoComposer implements DanceVideoComposer {
  /// Creates it over [channel] (tests pass a mocked one).
  MethodChannelDanceVideoComposer([
    MethodChannel channel = const MethodChannel('steady/dance_video'),
  ]) : _channel = channel;

  final MethodChannel _channel;

  static const _failure = 'The video couldn’t be made.';

  @override
  ResultFuture<String> compose({
    required String videoPath,
    required List<Uint8List> frames,
    required int fps,
    required DancePlacement placement,
  }) async {
    try {
      final path = await _channel.invokeMethod<String>('compose', {
        'video': videoPath,
        'frames': frames,
        'fps': fps,
        'x': placement.x,
        'y': placement.y,
        'height': placement.height,
      });
      return path == null ? const Err(UnknownFailure(_failure)) : Ok(path);
    } on PlatformException catch (e) {
      return Err(UnknownFailure(_failure, cause: e));
    } on MissingPluginException catch (e) {
      return Err(UnknownFailure(_failure, cause: e));
    }
  }
}
