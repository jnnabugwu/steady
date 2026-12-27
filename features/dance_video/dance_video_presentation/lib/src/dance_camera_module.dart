import 'dart:async';
import 'dart:math' as math;

import 'package:dance_video_domain/dance_video_domain.dart';
import 'package:dance_video_presentation/src/dance_camera.dart';
import 'package:dance_video_presentation/src/dance_camera_flow.dart';
import 'package:dance_video_presentation/src/providers.dart';
import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// Film with Charles: the camera with the tortoise dancing on it. Drag him
/// and pinch to size him, pick a dance, record. He stays put while
/// recording.
class DanceCameraModule extends ConsumerStatefulWidget {
  /// Creates the screen.
  const DanceCameraModule({
    required this.onClosed,
    required this.onOpenSettings,
    required this.onShareRequested,
    super.key,
  });

  /// ✕ and Done.
  final VoidCallback onClosed;

  /// Opens Steady's page in the iPhone's Settings.
  final VoidCallback onOpenSettings;

  /// Hands the finished video to the share sheet, anchored at `origin`.
  final Future<DanceShareResult> Function(String path, Rect? origin)
  onShareRequested;

  @override
  ConsumerState<DanceCameraModule> createState() => _DanceCameraModuleState();
}

const Map<TortoiseDance, String> _danceNames = {
  TortoiseDance.twoStep: 'Two-step',
  TortoiseDance.hop: 'Hop',
  TortoiseDance.shimmy: 'Shimmy',
};

class _DanceCameraModuleState extends ConsumerState<DanceCameraModule>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  );

  DanceCamera? _camera;
  bool _cameraReady = false;
  bool _busy = false;
  DanceLens _lens = DanceLens.front;
  TortoiseDance _dance = TortoiseDance.shimmy;
  DancePlacement _placement = const DancePlacement();
  double _pinchStart = 0;
  Timer? _timer;
  int _seconds = 0;
  String? _recordedPath;
  String? _videoPath;

  /// Read up front: `ref` can't be used in [dispose].
  late final Future<void> Function(String) _delete;

  DanceCameraFlow get _flow => ref.read(danceCameraFlowProvider.notifier);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _delete = ref.read(danceRecordingDeleterProvider);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // With Reduce Motion on he stands still.
    if (MediaQuery.disableAnimationsOf(context)) {
      _loop
        ..stop()
        ..value = 0;
    } else if (!_loop.isAnimating) {
      _loop.repeat();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _loop.dispose();
    final camera = _camera;
    _camera = null;
    unawaited(camera?.close());
    _deleteFiles();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycle) {
    switch (lifecycle) {
      case AppLifecycleState.paused || AppLifecycleState.hidden:
        unawaited(_leave());
      case AppLifecycleState.resumed:
        unawaited(_flow.checkDanceCamera());
        if (ref.read(danceCameraFlowProvider) is DanceCameraReady) {
          unawaited(_openCamera());
        }
      case AppLifecycleState.inactive || AppLifecycleState.detached:
        break;
    }
  }

  /// Leaving Steady ends the recording, and lets the camera go.
  Future<void> _leave() async {
    await _stop();
    await _closeCamera();
  }

  Future<void> _openCamera() async {
    final state = ref.read(danceCameraFlowProvider);
    if (_camera != null || state is! DanceCameraReady) return;
    final make = ref.read(danceCameraFactoryProvider);
    if (make == null) return;
    final camera = make();
    _camera = camera;
    final opened = await camera.open(lens: _lens, sound: state.sound);
    if (!mounted || _camera != camera) {
      await camera.close();
      return;
    }
    switch (opened) {
      case Ok():
        setState(() => _cameraReady = true);
      case Err(:final failure):
        await _closeCamera();
        if (mounted) _flow.danceCameraFailed(failure);
    }
  }

  Future<void> _closeCamera() async {
    final camera = _camera;
    _camera = null;
    _cameraReady = false;
    if (mounted) setState(() {});
    await camera?.close();
  }

  Future<void> _flip() async {
    if (_busy) return;
    _lens = _lens == DanceLens.front ? DanceLens.back : DanceLens.front;
    await _closeCamera();
    if (mounted) await _openCamera();
  }

  Future<void> _record() async {
    final camera = _camera;
    if (camera == null || !_cameraReady || _busy) return;
    _busy = true;
    final started = await camera.startRecording();
    _busy = false;
    if (!mounted) return;
    switch (started) {
      case Ok():
        _flow.danceRecordingStarted();
        _seconds = 0;
        _timer = Timer.periodic(const Duration(seconds: 1), (_) {
          setState(() => _seconds++);
          if (_seconds >= danceVideoMaxSeconds) unawaited(_stop());
        });
      case Err(:final failure):
        _flow.danceCameraFailed(failure);
    }
  }

  Future<void> _stop() async {
    final camera = _camera;
    final state = ref.read(danceCameraFlowProvider);
    if (camera == null || state is! DanceCameraRecording || _busy) return;
    _busy = true;
    _timer?.cancel();
    final stopped = await camera.stopRecording();
    _busy = false;
    switch (stopped) {
      case Ok(:final value):
        if (!mounted) {
          await _delete(value);
          return;
        }
        _recordedPath = value;
        _flow.danceVideoFilmed(
          DanceRecording(
            path: value,
            seconds: _seconds,
            sound: state.sound,
            lens: _lens,
            placement: _placement,
          ),
          dance: _dance,
        );
      case Err(:final failure):
        if (mounted) _flow.danceCameraFailed(failure);
    }
  }

  void _deleteFiles() {
    for (final path in [_recordedPath, _videoPath]) {
      if (path != null) unawaited(_delete(path));
    }
    _recordedPath = null;
    _videoPath = null;
  }

  void _again() {
    _deleteFiles();
    _flow.discardDanceVideo();
  }

  Future<void> _save() async {
    await _flow.saveDanceVideo();
    final now = ref.read(danceCameraFlowProvider);
    if (mounted && now is DanceCameraRecorded) _videoPath = now.video;
  }

  Future<void> _share() async {
    final box = context.findRenderObject() as RenderBox?;
    final origin = box == null
        ? null
        : box.localToGlobal(Offset.zero) & box.size;
    final path = await _flow.makeDanceVideo();
    if (path == null || !mounted) return;
    _videoPath = path;
    final result = await widget.onShareRequested(path, origin);
    if (mounted) _flow.danceVideoShared(result);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(danceCameraFlowProvider, (previous, next) {
      // A chosen video's copy is this screen's to delete.
      if (next is DanceCameraPlacing) {
        _recordedPath = next.video.path;
        _placement = const DancePlacement();
      } else if (next is DanceCameraStart && previous is! DanceCameraStart) {
        _deleteFiles();
      }
      if (next is DanceCameraReady) {
        // Not straight after a failure, which would retry forever.
        if (next.problem == null) unawaited(_openCamera());
      } else if (next is! DanceCameraRecording) {
        unawaited(_closeCamera());
      }
    });
    final state = ref.watch(danceCameraFlowProvider);

    // One look whatever the app is showing: it's a camera screen.
    return SteadyAlwaysDark(
      child: Scaffold(
        headers: [
          AppBar(
            title: const Text('Dance with Charles'),
            leading: [
              Semantics(
                label: 'Close',
                button: true,
                excludeSemantics: true,
                child: IconButton.ghost(
                  key: const Key('danceCameraClose'),
                  icon: const Icon(LucideIcons.x),
                  onPressed: widget.onClosed,
                ),
              ),
            ],
          ),
        ],
        child: SafeArea(
          top: false,
          bottom: state is! DanceCameraReady && state is! DanceCameraRecording,
          child: Padding(
            padding: state is DanceCameraReady || state is DanceCameraRecording
                ? EdgeInsets.zero
                : const EdgeInsets.all(16),
            child: switch (state) {
              DanceCameraStart(:final problem) => _message(
                title: 'Put Charles on your video',
                body:
                    problem?.message ??
                    'He dances wherever you put him. The video is made on this '
                        'iPhone. Choosing one needs no permission.',
                action: 'Film a video',
                key: 'danceFilm',
                onPressed: () => unawaited(_flow.filmDanceVideo()),
                secondary: ('Choose a video', _choose),
              ),
              DanceCameraPlacing(:final video) => _placing(video),
              DanceCameraChecking() => const SizedBox.shrink(),
              DanceCameraExplaining() => _message(
                title: 'Film a video for Charles to dance on',
                body:
                    'Next, your iPhone asks for the camera and microphone. The '
                    'microphone is for your video’s sound: you can say no and '
                    'film without it.',
                action: 'Continue',
                key: 'danceCameraContinue',
                onPressed: () => unawaited(_flow.allowDanceCamera()),
              ),
              DanceCameraOff(:final restricted) => _message(
                title: 'The camera is off',
                body: restricted
                    ? 'This iPhone doesn’t allow the camera.'
                    : 'To film here, turn on Camera for Steady in Settings.',
                action: restricted ? null : 'Open Settings',
                key: 'danceCameraSettings',
                onPressed: widget.onOpenSettings,
                secondary: ('Choose a video', _choose),
              ),
              DanceCameraRecorded(
                :final recording,
                :final making,
                :final problem,
                :final saved,
                :final photosOff,
              ) =>
                SteadyLoading(
                  loading: making,
                  label: 'Putting Charles on your video',
                  child: _message(
                    title: making
                        ? 'Putting Charles on your video'
                        : recording.source == DanceSource.chosen
                        ? 'Your video is ready for him'
                        : 'Filmed ${recording.seconds} seconds',
                    body:
                        problem?.message ??
                        (photosOff
                            ? 'Steady can’t save to Photos. Turn on Photos for '
                                  'Steady in Settings, or share the video.'
                            : saved
                            ? 'Saved to Photos.'
                            : 'He’s added on this iPhone, then you choose where '
                                  'the video goes.'),
                    action: making ? null : 'Share video',
                    key: 'danceCameraShare',
                    onPressed: () => unawaited(_share()),
                    extra: making || saved
                        ? null
                        : photosOff
                        ? ('Open Settings', widget.onOpenSettings)
                        : ('Save to Photos', () => unawaited(_save())),
                    secondary: making
                        ? null
                        : (
                            recording.source == DanceSource.chosen
                                ? 'Start over'
                                : 'Film again',
                            _again,
                          ),
                  ),
                ),
              DanceCameraReady() ||
              DanceCameraRecording() => _viewfinder(state),
            },
          ),
        ),
      ),
    );
  }

  void _choose() => unawaited(_flow.chooseDanceVideo());

  /// Placing the tortoise on a still from a chosen video, then sharing.
  Widget _placing(DanceChosenVideo video) => Column(
    spacing: 12,
    children: [
      Expanded(
        child: Center(
          child: AspectRatio(
            aspectRatio: video.width / video.height,
            child: LayoutBuilder(
              builder: (context, box) => _frame(
                box.biggest,
                false,
                Image.memory(video.poster, fit: BoxFit.cover),
              ),
            ),
          ),
        ),
      ),
      const Text('Drag Charles. Pinch to resize.', style: SteadyType.body),
      _dancePicker(),
      Row(
        spacing: 8,
        children: [
          Expanded(
            child: PrimaryButton(
              key: const Key('danceUseVideo'),
              onPressed: () {
                _flow.danceVideoPlaced(
                  DanceRecording(
                    path: video.path,
                    seconds: video.seconds,
                    sound: true,
                    lens: DanceLens.back,
                    placement: _placement,
                    source: DanceSource.chosen,
                  ),
                  dance: _dance,
                );
                unawaited(_share());
              },
              child: const Text('Share video'),
            ),
          ),
          OutlineButton(
            key: const Key('danceStartOver'),
            onPressed: _again,
            child: const Text('Start over'),
          ),
        ],
      ),
    ],
  );

  Widget _dancePicker() => Row(
    spacing: 8,
    children: [
      for (final MapEntry(key: dance, value: name) in _danceNames.entries)
        Expanded(
          child: dance == _dance
              ? PrimaryButton(
                  key: Key('dance_${dance.name}'),
                  onPressed: () {},
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(name, maxLines: 1, softWrap: false),
                  ),
                )
              : OutlineButton(
                  key: Key('dance_${dance.name}'),
                  onPressed: () => setState(() => _dance = dance),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(name, maxLines: 1, softWrap: false),
                  ),
                ),
        ),
    ],
  );

  Widget _message({
    required String title,
    required String body,
    required String? action,
    required String key,
    required VoidCallback onPressed,
    (String, VoidCallback)? secondary,
    (String, VoidCallback)? extra,
  }) => Center(
    child: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 14,
        children: [
          const SteadyTortoise(size: 130),
          Text(title, style: SteadyType.cardTitle, textAlign: TextAlign.center),
          Text(body, style: SteadyType.body, textAlign: TextAlign.center),
          if (action != null)
            PrimaryButton(
              key: Key(key),
              onPressed: onPressed,
              child: Text(action),
            ),
          if (extra != null)
            OutlineButton(
              key: const Key('danceCameraExtra'),
              onPressed: extra.$2,
              child: Text(extra.$1),
            ),
          if (secondary != null)
            OutlineButton(
              key: const Key('danceCameraSecondary'),
              onPressed: secondary.$2,
              child: Text(secondary.$1),
            ),
        ],
      ),
    ),
  );

  Widget _viewfinder(DanceCameraState state) {
    final recording = state is DanceCameraRecording;
    final sound = switch (state) {
      DanceCameraReady(:final sound) => sound,
      DanceCameraRecording(:final sound) => sound,
      _ => false,
    };
    final problem = state is DanceCameraReady ? state.problem : null;
    final controls = Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 12,
      children: [
        if (problem != null)
          Text(problem.message, style: SteadyType.body)
        else
          Text(
            recording
                ? '$_seconds s of $danceVideoMaxSeconds'
                : sound
                ? 'Drag Charles. Pinch to resize.'
                : 'No sound: the microphone is off.',
            style: SteadyType.body,
          ),
        if (!recording) _dancePicker(),
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: PrimaryButton(
                key: const Key('danceCameraRecord'),
                onPressed: recording
                    ? () => unawaited(_stop())
                    : _cameraReady
                    ? () => unawaited(_record())
                    : problem != null
                    ? () => unawaited(_openCamera())
                    : null,
                child: Text(
                  recording
                      ? 'Stop'
                      : problem != null
                      ? 'Try again'
                      : 'Record',
                ),
              ),
            ),
            if (!recording)
              Semantics(
                label: 'Switch camera',
                button: true,
                excludeSemantics: true,
                child: IconButton.outline(
                  key: const Key('danceCameraFlip'),
                  icon: const Icon(LucideIcons.switchCamera),
                  onPressed: _cameraReady ? () => unawaited(_flip()) : null,
                ),
              ),
          ],
        ),
      ],
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        // The preview fills the screen under the title. The video is 9:16,
        // so it's scaled to cover, and the tortoise is placed on the whole
        // 9:16 frame: he lands where he's seen.
        ClipRect(
          child: LayoutBuilder(
            builder: (context, box) {
              final scale = math.max(box.maxWidth / 9, box.maxHeight / 16);
              final size = Size(9 * scale, 16 * scale);
              return OverflowBox(
                maxWidth: size.width,
                maxHeight: size.height,
                child: SizedBox.fromSize(
                  size: size,
                  child: _frame(
                    size,
                    recording,
                    _cameraReady ? _camera!.preview() : null,
                  ),
                ),
              );
            },
          ),
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: SteadyColors.bgBase.withValues(alpha: 0.65),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: controls,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _frame(Size frame, bool recording, Widget? background) {
    final height = frame.height * _placement.height;
    final width = SteadyTortoise.widthFor(height);
    return ClipRect(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onScaleStart: recording ? null : (_) => _pinchStart = _placement.height,
        onScaleUpdate: recording
            ? null
            : (details) => setState(() {
                _placement = _placement.adjusted(
                  dx: details.focalPointDelta.dx / frame.width,
                  dy: details.focalPointDelta.dy / frame.height,
                  newHeight: _pinchStart * details.scale,
                );
              }),
        child: Stack(
          children: [
            Positioned.fill(
              child: ColoredBox(color: SteadyColors.bgBase, child: background),
            ),
            Positioned(
              key: const Key('dancingCharles'),
              left: frame.width * _placement.x - width / 2,
              top: frame.height * _placement.y - height / 2,
              child: AnimatedBuilder(
                animation: _loop,
                builder: (context, _) => PosedTortoise(
                  size: height,
                  pose: tortoiseDanceAt(_dance, _loop.value),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
