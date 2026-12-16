import 'package:dance_video_domain/dance_video_domain.dart';
import 'package:failures/failures.dart';
import 'package:flutter/services.dart';

/// [DanceVideoPicker] over `steady/dance_video` (`pickVideo`).
class MethodChannelDanceVideoPicker implements DanceVideoPicker {
  /// Creates it over [channel] (tests pass a mocked one).
  MethodChannelDanceVideoPicker([
    MethodChannel channel = const MethodChannel('steady/dance_video'),
  ]) : _channel = channel;

  final MethodChannel _channel;

  static const _failure = 'That video couldn’t be opened.';

  @override
  ResultFuture<DanceChosenVideo?> pick() async {
    try {
      final map = await _channel.invokeMapMethod<String, Object?>('pickVideo');
      if (map == null) return const Ok(null);
      if (map case {
        'path': final String path,
        'poster': final Uint8List poster,
        'width': final int width,
        'height': final int height,
        'seconds': final int seconds,
      }) {
        return Ok((
          path: path,
          poster: poster,
          width: width,
          height: height,
          seconds: seconds,
        ));
      }
      return const Err(UnknownFailure(_failure));
    } on PlatformException catch (e) {
      return Err(UnknownFailure(_failure, cause: e));
    } on MissingPluginException catch (e) {
      return Err(UnknownFailure(_failure, cause: e));
    }
  }
}
