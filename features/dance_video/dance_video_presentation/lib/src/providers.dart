import 'package:dance_video_domain/dance_video_domain.dart';
import 'package:dance_video_presentation/src/dance_camera.dart';
import 'package:dance_video_presentation/src/plugin_dance_camera.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'providers.g.dart';

/// The permissions. `null` where there's no filming (bound on iOS only).
@Riverpod(keepAlive: true)
DanceCameraPermissions? danceCameraPermissions(Ref ref) => null;

/// Makes a camera. `null` where there's no filming (bound on iOS only).
@Riverpod(keepAlive: true)
DanceCamera Function()? danceCameraFactory(Ref ref) => null;

/// Deletes a recording's temporary file.
@Riverpod(keepAlive: true)
Future<void> Function(String path) danceRecordingDeleter(Ref ref) =>
    deleteDanceRecording;

/// Whether Film with Charles exists here.
@Riverpod(keepAlive: true)
bool danceVideoAvailable(Ref ref) =>
    ref.watch(danceCameraPermissionsProvider) != null &&
    ref.watch(danceCameraFactoryProvider) != null;
