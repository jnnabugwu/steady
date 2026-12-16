import 'package:analytics/analytics.dart';
import 'package:dance_video_domain/dance_video_domain.dart';
import 'package:dance_video_presentation/src/providers.dart';
import 'package:failures/failures.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:ui_kit/ui_kit.dart';

part 'dance_camera_flow.g.dart';

/// Where the camera screen is.
sealed class DanceCameraState {
  const DanceCameraState();
}

/// The start: film a video, or choose one. Nothing is asked here.
final class DanceCameraStart extends DanceCameraState {
  /// Creates the state.
  const DanceCameraStart({this.problem});

  /// Why a chosen video couldn't be opened.
  final Failure? problem;
}

/// A chosen video's still, to place the tortoise on.
final class DanceCameraPlacing extends DanceCameraState {
  /// Creates the state.
  const DanceCameraPlacing(this.video);

  /// The chosen video.
  final DanceChosenVideo video;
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
  const DanceCameraRecorded(
    this.recording, {
    required this.dance,
    this.video,
    this.making = false,
    this.problem,
    this.saved = false,
    this.photosOff = false,
  });

  /// What was filmed.
  final DanceRecording recording;

  /// The dance picked before filming.
  final TortoiseDance dance;

  /// The finished video with the tortoise on it, once made.
  final String? video;

  /// The video is being made.
  final bool making;

  /// Why it couldn't be made or saved.
  final Failure? problem;

  /// It's in Photos.
  final bool saved;

  /// Steady may not add to Photos.
  final bool photosOff;
}

/// What happened to a video handed to the share sheet.
enum DanceShareResult {
  /// An app or action was picked and finished.
  shared,

  /// The sheet was closed.
  dismissed,

  /// iOS didn't say.
  unknown,

  /// Saved to Photos.
  saved,
}

/// The height, in pixels, the dance's frames are drawn at (scaled to the
/// placement in the video): 72 of them are held at once while it's made.
const double _frameHeight = 480;

/// Film with Charles's flow: the permissions, then recording. The camera
/// itself lives in the screen (`DanceCameraModule`).
///
/// One public method per domain event (CLAUDE.md §4).
@riverpod
class DanceCameraFlow extends _$DanceCameraFlow {
  bool _asking = false;
  bool _asked = false;

  @override
  DanceCameraState build() => const DanceCameraStart();

  /// Domain event: DanceFilmingChosen. "Film a video" on the start screen.
  Future<void> filmDanceVideo() async {
    if (state is! DanceCameraStart) return;
    state = const DanceCameraChecking();
    await checkDanceCamera();
  }

  /// Domain event: DanceVideoPickRequested. "Choose a video". A cancel
  /// changes nothing.
  Future<void> chooseDanceVideo() async {
    final picker = ref.read(danceVideoPickerProvider);
    if (picker == null || _asking) return;
    final from = state;
    if (from is! DanceCameraStart && from is! DanceCameraOff) return;
    _asking = true;
    final picked = await picker.pick();
    _asking = false;
    if (!ref.mounted) return;
    switch (picked) {
      case Ok(value: final video?):
        state = DanceCameraPlacing(video);
      case Ok():
        break;
      case Err(:final failure):
        state = DanceCameraStart(problem: failure);
    }
  }

  /// Domain event: DanceVideoPlaced. The tortoise is where the person wants
  /// him on a chosen video.
  void danceVideoPlaced(
    DanceRecording recording, {
    required TortoiseDance dance,
  }) {
    if (state is DanceCameraPlacing) {
      state = DanceCameraRecorded(recording, dance: dance);
    }
  }

  /// Domain event: DanceCameraChecked. On open and on coming back.
  Future<void> checkDanceCamera() async {
    final permissions = ref.read(danceCameraPermissionsProvider);
    if (permissions == null || _asking) return;
    if (state
        case DanceCameraStart() ||
            DanceCameraPlacing() ||
            DanceCameraRecording() ||
            DanceCameraRecorded()) {
      return;
    }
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
  void danceVideoFilmed(
    DanceRecording recording, {
    required TortoiseDance dance,
  }) {
    if (state is! DanceCameraRecording) return;
    ref
        .read(analyticsProvider)
        .record(
          AnalyticsEvent.danceVideoRecorded(
            dance: dance.name,
            lens: recording.lens.name,
            sound: recording.sound,
            seconds: recording.seconds,
          ),
        );
    state = DanceCameraRecorded(recording, dance: dance);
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

  /// Domain event: DanceVideoMade. Puts the tortoise on the recording and
  /// answers the new video's path, or `null` (the state says why). Made
  /// once; a second share reuses it.
  Future<String?> makeDanceVideo() async {
    final composer = ref.read(danceVideoComposerProvider);
    final now = state;
    if (composer == null || now is! DanceCameraRecorded || now.making) {
      return null;
    }
    if (now.video != null) return now.video;
    final DanceCameraRecorded(:recording, :dance) = now;
    state = DanceCameraRecorded(recording, dance: dance, making: true);
    final render = ref.read(danceFramesRendererProvider);
    final delete = ref.read(danceRecordingDeleterProvider);
    final frames = await render(dance, height: _frameHeight);
    if (!ref.mounted) return null;
    final placement = recording.placement;
    final made = await composer.compose(
      videoPath: recording.path,
      frames: frames,
      fps: frames.length ~/ 3,
      // The frames have clear space around the tortoise.
      placement: placement.copyWith(
        height: placement.height * (1 + 2 * tortoiseFramePadding.vertical),
      ),
    );
    if (!ref.mounted) {
      if (made case Ok(:final value)) await delete(value);
      return null;
    }
    switch (made) {
      case Ok(:final value):
        state = DanceCameraRecorded(recording, dance: dance, video: value);
        return value;
      case Err(:final failure):
        state = DanceCameraRecorded(recording, dance: dance, problem: failure);
        return null;
    }
  }

  /// Domain event: DanceVideoSaved. Makes the video if it isn't yet, then
  /// adds it to Photos.
  Future<void> saveDanceVideo() async {
    final saver = ref.read(danceVideoSaverProvider);
    final path = await makeDanceVideo();
    final now = state;
    if (saver == null || path == null || !ref.mounted) return;
    if (now is! DanceCameraRecorded || now.saved) return;
    final analytics = ref.read(analyticsProvider);
    final result = await saver.save(path);
    if (result case Ok(:final value) when value.asked) {
      analytics.record(
        AnalyticsEvent.danceVideoPermission(
          permission: DanceVideoPermissionKind.photos,
          granted: value.saved,
        ),
      );
    }
    if (!ref.mounted) return;
    final saved = result is Ok<DanceSaveOutcome> && result.value.saved;
    state = DanceCameraRecorded(
      now.recording,
      dance: now.dance,
      video: path,
      saved: saved,
      photosOff: result is Ok<DanceSaveOutcome> && !result.value.saved,
      problem: result is Err<DanceSaveOutcome> ? result.failure : null,
    );
    if (saved) danceVideoShared(DanceShareResult.saved);
  }

  /// Domain event: DanceVideoShared. The share sheet closed with [result].
  void danceVideoShared(DanceShareResult result) {
    if (state case DanceCameraRecorded(:final dance, :final recording)) {
      ref
          .read(analyticsProvider)
          .record(
            AnalyticsEvent.danceVideoShared(
              dance: dance.name,
              source: recording.source.name,
              result: result.name,
            ),
          );
    }
  }

  /// Domain event: DanceVideoDiscarded. Film again, or back to the start
  /// for a chosen video.
  void discardDanceVideo() {
    if (state case DanceCameraRecorded(:final recording)) {
      state = recording.source == DanceSource.chosen
          ? const DanceCameraStart()
          : DanceCameraReady(sound: recording.sound);
    } else if (state is DanceCameraPlacing) {
      state = const DanceCameraStart();
    }
  }
}
