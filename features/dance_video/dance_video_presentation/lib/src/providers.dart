import 'dart:typed_data';

import 'package:dance_video_domain/dance_video_domain.dart';
import 'package:dance_video_presentation/src/dance_camera.dart';
import 'package:dance_video_presentation/src/plugin_dance_camera.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:ui_kit/ui_kit.dart';

part 'providers.g.dart';

/// The permissions. `null` where there's no filming (bound on iOS only).
@Riverpod(keepAlive: true)
DanceCameraPermissions? danceCameraPermissions(Ref ref) => null;

/// Makes a camera. `null` where there's no filming (bound on iOS only).
@Riverpod(keepAlive: true)
DanceCamera Function()? danceCameraFactory(Ref ref) => null;

/// The system video picker. `null` where there's no filming.
@Riverpod(keepAlive: true)
DanceVideoPicker? danceVideoPicker(Ref ref) => null;

/// Saves to Photos. `null` where there's no filming.
@Riverpod(keepAlive: true)
DanceVideoSaver? danceVideoSaver(Ref ref) => null;

/// Makes the finished video. `null` where there's no filming.
@Riverpod(keepAlive: true)
DanceVideoComposer? danceVideoComposer(Ref ref) => null;

/// Draws a dance's frames (tests bind a quick one).
@Riverpod(keepAlive: true)
Future<List<Uint8List>> Function(TortoiseDance, {required double height})
danceFramesRenderer(Ref ref) => renderTortoiseDanceFrames;

/// Deletes a recording's temporary file.
@Riverpod(keepAlive: true)
Future<void> Function(String path) danceRecordingDeleter(Ref ref) =>
    deleteDanceRecording;

/// Whether Film with Charles exists here.
@Riverpod(keepAlive: true)
bool danceVideoAvailable(Ref ref) =>
    ref.watch(danceCameraPermissionsProvider) != null &&
    ref.watch(danceCameraFactoryProvider) != null &&
    ref.watch(danceVideoComposerProvider) != null;
