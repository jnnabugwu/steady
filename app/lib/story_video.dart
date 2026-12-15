/// The Story card as a short dancing video (#316): the card's frames are
/// rendered here, one at a time, and handed to the iPhone's own encoder
/// (`steady/story_video`, `app/ios/Runner/StoryVideoChannel.swift`, H.264 in
/// an MP4). Everything happens on the phone: nothing is sent, and the file
/// is in the temp directory until the share sheet is done with it, then
/// deleted.
///
/// **The encoder choice (#316):** AVFoundation's `AVAssetWriter` through a
/// thin platform channel, not a Dart package. Stories accept an H.264 MP4
/// at 1080×1920, the phone has a hardware encoder for it, and a pure-Dart
/// encoder would add a dependency and be slower for 72 frames of 8 MB. The
/// cost is a Swift file, like the other runner-adjacent channels (CLAUDE.md
/// §8).
library;

import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:checkin_presentation/checkin_presentation.dart';
import 'package:failures/failures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:ui_kit/ui_kit.dart';

/// The clip's frames per second.
const storyVideoFps = 24;

/// The clip's length in seconds: it loops, so each dance is built to end
/// where it starts.
const storyVideoSeconds = 3;

/// How many frames the clip has.
const int storyVideoFrames = storyVideoFps * storyVideoSeconds;

/// How many frames a clip renders: [storyVideoFrames]. Tests bind fewer.
final storyVideoFramesProvider = Provider<int>((ref) => storyVideoFrames);

/// The clip's size, Instagram's Story size.
const ui.Size storyVideoSize = ui.Size(1080, 1920);

/// The fixed label of [dance] in usage events (`storyDances`), `none` for a
/// still card.
String storyDanceLabel(TortoiseDance? dance) => dance?.name ?? 'none';

/// Where a clip is encoded: begin, add every frame in order, finish.
abstract interface class StoryVideoEncoder {
  /// Starts a clip of [width]×[height] at [fps]; answers its file path.
  ResultFuture<String> begin({
    required int width,
    required int height,
    required int fps,
  });

  /// Appends the next frame: `width * height * 4` straight RGBA bytes.
  ResultFuture<Unit> addFrame(Uint8List rgba);

  /// Ends the clip; answers its file path.
  ResultFuture<String> finish();

  /// Removes the clip at [path] (or cancels it, if it's still being made).
  Future<void> delete(String path);
}

/// The real encoder, over the `steady/story_video` channel.
class MethodChannelStoryVideoEncoder implements StoryVideoEncoder {
  /// Creates the encoder over [channel] (tests pass a mocked one).
  MethodChannelStoryVideoEncoder([
    MethodChannel channel = const MethodChannel('steady/story_video'),
  ]) : _channel = channel;

  final MethodChannel _channel;

  Future<Result<T>> _call<T>(String method, [Object? arguments]) async {
    try {
      final value = await _channel.invokeMethod<Object?>(method, arguments);
      return Ok(value as T);
    } on PlatformException catch (e) {
      return Err(UnknownFailure('The video could not be made.', cause: e));
    } on MissingPluginException catch (e) {
      return Err(UnknownFailure('The video could not be made.', cause: e));
    }
  }

  @override
  ResultFuture<String> begin({
    required int width,
    required int height,
    required int fps,
  }) => _call<String>('begin', {'width': width, 'height': height, 'fps': fps});

  @override
  ResultFuture<Unit> addFrame(Uint8List rgba) async {
    final result = await _call<bool>('addFrame', {'rgba': rgba});
    return switch (result) {
      Ok() => const Ok(unit),
      Err(:final failure) => Err(failure),
    };
  }

  @override
  ResultFuture<String> finish() => _call<String>('finish');

  @override
  Future<void> delete(String path) async {
    await _call<bool>('delete', {'path': path});
  }
}

/// The app's video encoder: `null` except on the iPhone, where
/// `appProviderOverridesFor(isIOS: true)` binds it. With none, the Card tab
/// has no Dance row.
final storyVideoEncoderProvider = Provider<StoryVideoEncoder?>((ref) => null);

/// Hands a finished clip to the share sheet. The seam tests override.
typedef StoryVideoSharer = ResultFuture<ShareOutcome> Function({
  required String path,
  required String fileName,
  ui.Rect? origin,
});

/// The real [StoryVideoSharer]: `share_plus`'s share sheet, with the MP4.
ResultFuture<ShareOutcome> shareVideoViaSystemSheet({
  required String path,
  required String fileName,
  ui.Rect? origin,
}) async {
  try {
    final result = await SharePlus.instance.share(
      ShareParams(
        files: [XFile(path, mimeType: 'video/mp4')],
        fileNameOverrides: [fileName],
        sharePositionOrigin: origin,
      ),
    );
    return Ok(switch (result.status) {
      ShareResultStatus.success => ShareOutcome(
        ShareStatus.shared,
        app: result.raw.isEmpty ? null : result.raw,
      ),
      ShareResultStatus.dismissed => const ShareOutcome(ShareStatus.dismissed),
      ShareResultStatus.unavailable => const ShareOutcome(ShareStatus.unknown),
    });
  } on Object catch (e) {
    return Err(UnknownFailure('The video could not be shared.', cause: e));
  }
}

/// The video sharer the dialog uses.
final storyVideoSharerProvider = Provider<StoryVideoSharer>(
  (ref) => shareVideoViaSystemSheet,
);

/// Renders the dance: for each of [storyVideoFrames] frames, [setTime] moves
/// the card to `t` (0 up to, not including, 1; the dance is closed, so frame
/// 0 follows the last) and [boundaryKey]'s boundary is drawn at
/// [pixelRatio] and encoded. Answers the file's path, or deletes the
/// half-made clip and fails.
///
/// [onProgress] is called after each frame with the fraction done.
ResultFuture<String> renderDanceVideo({
  required StoryVideoEncoder encoder,
  required GlobalKey boundaryKey,
  required void Function(double t) setTime,
  required double pixelRatio,
  int frames = storyVideoFrames,
  void Function(double done)? onProgress,
}) async {
  final begun = await encoder.begin(
    width: storyVideoSize.width.round(),
    height: storyVideoSize.height.round(),
    fps: storyVideoFps,
  );
  final String path;
  switch (begun) {
    case Ok(:final value):
      path = value;
    case Err(:final failure):
      return Err(failure);
  }
  Future<Failure?> fail(Failure failure) async {
    await encoder.delete(path);
    return failure;
  }

  for (var frame = 0; frame < frames; frame++) {
    setTime(frame / frames);
    await WidgetsBinding.instance.endOfFrame;
    final boundary = boundaryKey.currentContext?.findRenderObject();
    if (boundary is! RenderRepaintBoundary) {
      return Err(
        (await fail(const UnknownFailure('The card is not on screen.')))!,
      );
    }
    final ui.Image image;
    final ByteData? bytes;
    try {
      image = await boundary.toImage(pixelRatio: pixelRatio);
      bytes = await image.toByteData(
        format: ui.ImageByteFormat.rawStraightRgba,
      );
      image.dispose();
    } on Object catch (e) {
      return Err(
        (await fail(UnknownFailure('A frame could not be drawn.', cause: e)))!,
      );
    }
    if (bytes == null) {
      return Err(
        (await fail(const UnknownFailure('A frame could not be read.')))!,
      );
    }
    final added = await encoder.addFrame(
      bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
    );
    if (added case Err(:final failure)) return Err((await fail(failure))!);
    onProgress?.call((frame + 1) / frames);
  }
  final finished = await encoder.finish();
  if (finished case Err(:final failure)) return Err((await fail(failure))!);
  return finished;
}

/// The shared clip's file name, e.g. `steady-story-2026-12-08.mp4`.
String storyVideoFileName(DateTime day) {
  String two(int n) => n.toString().padLeft(2, '0');
  return 'steady-story-${day.year}-${two(day.month)}-${two(day.day)}.mp4';
}

/// Deletes the temp clip at [path], if it's there.
Future<void> deleteVideoFile(String path) async {
  try {
    final file = File(path);
    if (file.existsSync()) await file.delete();
  } on Object {
    // A temp file; the system clears the directory.
  }
}
