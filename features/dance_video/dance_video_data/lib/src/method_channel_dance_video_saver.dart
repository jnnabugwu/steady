import 'package:dance_video_domain/dance_video_domain.dart';
import 'package:failures/failures.dart';
import 'package:flutter/services.dart';

/// [DanceVideoSaver] over `steady/dance_video` (`save`).
class MethodChannelDanceVideoSaver implements DanceVideoSaver {
  /// Creates it over [channel] (tests pass a mocked one).
  MethodChannelDanceVideoSaver([
    MethodChannel channel = const MethodChannel('steady/dance_video'),
  ]) : _channel = channel;

  final MethodChannel _channel;

  static const _failure = 'The video couldn’t be saved.';

  @override
  ResultFuture<DanceSaveOutcome> save(String path) async {
    try {
      final map = await _channel.invokeMapMethod<String, Object?>('save', {
        'path': path,
      });
      return Ok((saved: map?['saved'] == true, asked: map?['asked'] == true));
    } on PlatformException catch (e) {
      return Err(UnknownFailure(_failure, cause: e));
    } on MissingPluginException catch (e) {
      return Err(UnknownFailure(_failure, cause: e));
    }
  }
}
