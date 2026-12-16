import 'package:analytics/analytics.dart';
import 'package:dance_video_domain/dance_video_domain.dart';
import 'package:dance_video_presentation/src/providers.dart';
import 'package:failures/failures.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'dance_camera_flow.g.dart';

/// Where the camera screen is.
sealed class DanceCameraState {
  const DanceCameraState();
}

/// Reading the permissions.
final class DanceCameraChecking extends DanceCameraState {
  /// Creates the state.
  const DanceCameraChecking();
}

/// Steady's own line before iOS's sheets.
final class DanceCameraExplaining extends DanceCameraState {
  /// Creates the state.
  const DanceCameraExplaining();
}

/// The camera is off ([restricted]: Settings can't change it).
final class DanceCameraOff extends DanceCameraState {
  /// Creates the state.
  const DanceCameraOff({this.restricted = false});

  /// Not allowed on this iPhone at all.
  final bool restricted;
}

/// The preview, ready to record.
final class DanceCameraReady extends DanceCameraState {
  /// Creates the state.
  const DanceCameraReady({required this.sound, this.problem});

  /// Whether the microphone is on.
  final bool sound;

  /// Why the camera or the last recording failed.
  final Failure? problem;
}

/// Recording.
final class DanceCameraRecording extends DanceCameraState {
  /// Creates the state.
  const DanceCameraRecording({required this.sound});

  /// Whether the microphone is on.
  final bool sound;
}

/// A video is filmed.
final class DanceCameraRecorded extends DanceCameraState {
  /// Creates the state.
  const DanceCameraRecorded(this.recording);

  /// What was filmed.
  final DanceRecording recording;
}

/// Film with Charles's flow: the permissions, then recording. The camera
/// itself lives in the screen (`DanceCameraModule`).
///
/// One public method per domain event (CLAUDE.md §4).
@riverpod
class DanceCameraFlow extends _$DanceCameraFlow {
  bool _asking = false;
  bool _asked = false;

  @override
  DanceCameraState build() => const DanceCameraChecking();

  /// Domain event: DanceCameraChecked. On open and on coming back.
  Future<void> checkDanceCamera() async {
    final permissions = ref.read(danceCameraPermissionsProvider);
    if (permissions == null || _asking) return;
    if (state is DanceCameraRecording || state is DanceCameraRecorded) return;
    final result = await permissions.status();
    if (!ref.mounted || _asking) return;
    switch (result) {
      case Err():
        state = const DanceCameraOff();
      case Ok(:final value):
        final camera = value.camera;
        if (camera == DancePermission.allowed) {
          state = DanceCameraReady(
            sound: value.microphone == DancePermission.allowed,
          );
        } else if (camera == DancePermission.restricted) {
          state = const DanceCameraOff(restricted: true);
        } else if (camera == DancePermission.notDetermined || !value.asked) {
          state = const DanceCameraExplaining();
        } else if (!_asked) {
          // iOS can report denied before it ever showed its sheet.
          await _ask(permissions);
        } else {
          state = const DanceCameraOff();
        }
    }
  }

  /// Domain event: DanceCameraAccessAsked. Continue on Steady's own line.
  Future<void> allowDanceCamera() async {
    final permissions = ref.read(danceCameraPermissionsProvider);
    if (permissions == null || _asking || state is! DanceCameraExplaining) {
      return;
    }
    await _ask(permissions);
  }

  Future<void> _ask(DanceCameraPermissions permissions) async {
    _asking = true;
    _asked = true;
    final analytics = ref.read(analyticsProvider);
    final camera = await permissions.requestCamera();
    final cameraOn =
        camera is Ok<DancePermission> &&
        camera.value == DancePermission.allowed;
    analytics.record(
      AnalyticsEvent.danceVideoPermission(
        permission: DanceVideoPermissionKind.camera,
        granted: cameraOn,
      ),
    );
    var sound = false;
    // A no to the camera ends it: the microphone alone films nothing.
    if (cameraOn) {
      final microphone = await permissions.requestMicrophone();
      sound =
          microphone is Ok<DancePermission> &&
          microphone.value == DancePermission.allowed;
      analytics.record(
        AnalyticsEvent.danceVideoPermission(
          permission: DanceVideoPermissionKind.microphone,
          granted: sound,
        ),
      );
    }
    _asking = false;
    if (!ref.mounted) return;
    state = cameraOn ? DanceCameraReady(sound: sound) : const DanceCameraOff();
  }

  /// Domain event: DanceRecordingStarted.
  void danceRecordingStarted() {
    if (state case DanceCameraReady(:final sound)) {
      state = DanceCameraRecording(sound: sound);
    }
  }

  /// Domain event: DanceVideoFilmed. [dance] is the fixed dance label.
  void danceVideoFilmed(DanceRecording recording, {required String dance}) {
    if (state is! DanceCameraRecording) return;
    ref
        .read(analyticsProvider)
        .record(
          AnalyticsEvent.danceVideoRecorded(
            dance: dance,
            lens: recording.lens.name,
            sound: recording.sound,
            seconds: recording.seconds,
          ),
        );
    state = DanceCameraRecorded(recording);
  }

  /// Domain event: DanceCameraFailed. The camera or a recording failed.
  void danceCameraFailed(Failure problem) {
    final sound = switch (state) {
      DanceCameraReady(:final sound) => sound,
      DanceCameraRecording(:final sound) => sound,
      _ => null,
    };
    if (sound != null) {
      state = DanceCameraReady(sound: sound, problem: problem);
    }
  }

  /// Domain event: DanceVideoDiscarded. Film again.
  void discardDanceVideo() {
    if (state case DanceCameraRecorded(:final recording)) {
      state = DanceCameraReady(sound: recording.sound);
    }
  }
}
