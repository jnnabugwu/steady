import 'package:freezed_annotation/freezed_annotation.dart';

part 'dance_recording.freezed.dart';

/// The longest video Steady records, in seconds.
const danceVideoMaxSeconds = 60;

/// Which camera films.
enum DanceLens {
  /// The selfie camera.
  front,

  /// The camera away from the person.
  back,
}

/// Where a video came from.
enum DanceSource {
  /// Filmed in Steady.
  filmed,

  /// Chosen from the person's library.
  chosen,
}

/// Where the tortoise stands on the video, in fractions of the frame, so it
/// means the same on the preview and on the saved video.
@freezed
abstract class DancePlacement with _$DancePlacement {
  /// [x] and [y] are its centre (0 left/top, 1 right/bottom); [height] is its
  /// height as a fraction of the frame's height.
  const factory DancePlacement({
    @Default(0.62) double x,
    @Default(0.74) double y,
    @Default(0.2) double height,
  }) = _DancePlacement;

  const DancePlacement._();

  /// The smallest and largest [height].
  static const double minHeight = 0.08;

  /// See [minHeight].
  static const double maxHeight = 0.5;

  /// Moved by ([dx], [dy]) frame fractions and set to [newHeight], kept with
  /// its centre on the frame.
  DancePlacement adjusted({double dx = 0, double dy = 0, double? newHeight}) =>
      DancePlacement(
        x: (x + dx).clamp(0, 1).toDouble(),
        y: (y + dy).clamp(0, 1).toDouble(),
        height: (newHeight ?? height).clamp(minHeight, maxHeight),
      );
}

/// A video to put the tortoise on: a temporary file, deleted when the screen
/// closes.
@freezed
abstract class DanceRecording with _$DanceRecording {
  /// Creates the recording.
  const factory DanceRecording({
    required String path,
    required int seconds,
    required bool sound,
    required DanceLens lens,
    required DancePlacement placement,
    @Default(DanceSource.filmed) DanceSource source,
  }) = _DanceRecording;
}
