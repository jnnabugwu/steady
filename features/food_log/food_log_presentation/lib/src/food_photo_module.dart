import 'dart:async';

import 'package:analytics/analytics.dart';
import 'package:failures/failures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_presentation/src/food_camera.dart';
import 'package:food_log_presentation/src/food_log_copy.dart';
import 'package:food_log_presentation/src/food_photo_flow.dart';
import 'package:food_log_presentation/src/providers.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// Snap a photo (#230): the camera in Food mode (its only mode in 1.2.0)
/// with the shutter, Photos (the system picker) and "Describe it instead";
/// then the photo with an optional line of text and Estimate, which sends
/// it in the background like a described meal and returns to Today.
///
/// The camera's permission is asked the first time, after a line saying the
/// photo is deleted once it's estimated, never at launch. Off, the screen
/// says where to turn it on, and Photos still works.
///
/// The app wires the callbacks: [onEstimateStarted] (back to Today),
/// [onDescribeInstead] (Log food), [onClosed] and [onOpenSettings].
/// Getting here goes through the paywall and consent first.
class FoodPhotoModule extends ConsumerStatefulWidget {
  /// Creates the screen.
  const FoodPhotoModule({
    required this.onEstimateStarted,
    required this.onDescribeInstead,
    required this.onClosed,
    required this.onOpenSettings,
    super.key,
  });

  /// The photo is recorded and on its way, as the waiting meal with this
  /// id.
  final ValueChanged<String> onEstimateStarted;

  /// "Describe it instead".
  final VoidCallback onDescribeInstead;

  /// ✕.
  final VoidCallback onClosed;

  /// Opens Steady's page in the iPhone's Settings (the camera switch).
  final VoidCallback onOpenSettings;

  @override
  ConsumerState<FoodPhotoModule> createState() => _FoodPhotoModuleState();
}

class _FoodPhotoModuleState extends ConsumerState<FoodPhotoModule>
    with WidgetsBindingObserver {
  final _note = TextEditingController();
  FoodCamera? _camera;
  bool _cameraReady = false;
  bool _shooting = false;

  FoodPhotoFlow get _flow => ref.read(foodPhotoFlowProvider.notifier);

  String get _locale =>
      View.of(context).platformDispatcher.locale.toLanguageTag();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_flow.checkFoodCamera());
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_closeCamera(rebuild: false));
    _note.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycle) {
    switch (lifecycle) {
      // The camera is let go while Steady isn't on screen.
      case AppLifecycleState.inactive ||
          AppLifecycleState.paused ||
          AppLifecycleState.hidden:
        unawaited(_closeCamera());
      // Back: the camera again, or a switch turned on in Settings.
      case AppLifecycleState.resumed:
        unawaited(_flow.checkFoodCamera());
        if (ref.read(foodPhotoFlowProvider) is FoodPhotoCamera) {
          unawaited(_openCamera());
        }
      case AppLifecycleState.detached:
        break;
    }
  }

  Future<void> _openCamera() async {
    if (_camera != null) return;
    final make = ref.read(foodCameraFactoryProvider);
    if (make == null) return;
    final camera = make();
    _camera = camera;
    final opened = await camera.open();
    if (!mounted || _camera != camera) {
      await camera.close();
      return;
    }
    switch (opened) {
      case Ok():
        setState(() => _cameraReady = true);
      case Err(:final failure):
        // Let go of it, so Try again (or a return to Steady) opens a new
        // one.
        await _closeCamera();
        if (!mounted) return;
        _flow.foodCameraFailed(
          failure is FoodPhotoCameraFailure
              ? failure
              : FoodPhotoCameraFailure(failure.message, cause: failure),
        );
    }
  }

  Future<void> _closeCamera({bool rebuild = true}) async {
    final camera = _camera;
    _camera = null;
    _cameraReady = false;
    if (rebuild && mounted) setState(() {});
    await camera?.close();
  }

  Future<void> _shoot() async {
    final camera = _camera;
    if (camera == null || !_cameraReady || _shooting) return;
    setState(() => _shooting = true);
    final taken = await camera.takePicture();
    if (!mounted) return;
    setState(() => _shooting = false);
    switch (taken) {
      case Ok(value: final bytes):
        await _flow.useFoodPhoto(bytes);
      case Err(:final failure):
        _flow.foodCameraFailed(
          failure is FoodPhotoCameraFailure
              ? failure
              : FoodPhotoCameraFailure(failure.message, cause: failure),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(foodPhotoFlowProvider, (previous, next) {
      if (next is FoodPhotoSent && previous is! FoodPhotoSent) {
        widget.onEstimateStarted(next.mealId);
      }
      if (next is FoodPhotoCamera) {
        // Not again straight after it failed to start (that would try
        // forever): a return to Steady or a retake tries again.
        if (next.problem is! FoodPhotoCameraFailure) unawaited(_openCamera());
      } else if (next is! FoodPhotoPreparing) {
        // The camera runs only while its preview shows (a retake opens it
        // again).
        unawaited(_closeCamera());
      }
      if (next is FoodPhotoChosen && previous is! FoodPhotoChosen) {
        _note.clear();
      }
    });
    final state = ref.watch(foodPhotoFlowProvider);
    final sending = state is FoodPhotoChosen && state.sending;

    return Scaffold(
      headers: [
        AppBar(
          title: const Text(FoodLogCopy.snapAPhoto),
          leading: [
            Semantics(
              label: 'Close',
              button: true,
              excludeSemantics: true,
              child: IconButton.ghost(
                key: const Key('foodPhotoClose'),
                icon: const Icon(LucideIcons.x),
                onPressed: sending ? null : widget.onClosed,
              ),
            ),
          ],
          trailing: [
            if (state is FoodPhotoCamera ||
                state is FoodPhotoCameraOff ||
                state is FoodPhotoAskingCamera)
              const _ModeChip(),
          ],
        ),
      ],
      child: SafeArea(
        top: false,
        child: switch (state) {
          FoodPhotoChecking() => const SizedBox.shrink(
            key: Key('foodPhotoChecking'),
          ),
          FoodPhotoAskingCamera(:final problem) => _notCamera(
            key: const Key('foodPhotoAsk'),
            title: FoodLogCopy.cameraIntroTitle,
            body: FoodLogCopy.cameraIntroBody,
            problem: problem,
            primary: PrimaryButton(
              key: const Key('foodPhotoAllowCamera'),
              onPressed: _flow.allowFoodCamera,
              leading: const Icon(LucideIcons.camera),
              child: const Text(FoodLogCopy.useCamera),
            ),
          ),
          FoodPhotoCameraOff(:final restricted, :final problem) => _notCamera(
            key: const Key('foodPhotoCameraOff'),
            body: restricted
                ? FoodLogCopy.cameraRestricted
                : FoodLogCopy.photoCameraOff,
            problem: problem,
            primary: restricted
                ? null
                : PrimaryButton(
                    key: const Key('foodPhotoOpenSettings'),
                    onPressed: widget.onOpenSettings,
                    child: const Text(FoodLogCopy.openSettings),
                  ),
          ),
          FoodPhotoCamera(:final problem) => _cameraView(problem),
          FoodPhotoPreparing() => const _Preparing(),
          final FoodPhotoChosen chosen => _chosen(chosen),
          FoodPhotoSent() => const SizedBox.shrink(),
        },
      ),
    );
  }

  Widget _photosButton() => OutlineButton(
    key: const Key('foodPhotoLibrary'),
    onPressed: () {
      ref
          .read(analyticsProvider)
          .record(
            AnalyticsEvent.buttonTapped(AnalyticsButton.foodPhotoLibrary),
          );
      unawaited(_flow.pickFoodPhoto());
    },
    leading: const Icon(LucideIcons.images),
    child: const Text(FoodLogCopy.choosePhoto),
  );

  Widget _describeInstead() => GhostButton(
    key: const Key('foodPhotoDescribe'),
    onPressed: widget.onDescribeInstead,
    child: const Text(FoodLogCopy.describeInstead),
  );

  Widget _problemText(FoodPhotoFailure problem) => Text(
    switch (problem) {
      FoodPhotoCameraFailure() => FoodLogCopy.cameraProblem,
      _ => FoodLogCopy.photoUnreadable,
    },
    key: const Key('foodPhotoProblem'),
    style: context.steadyType.body.copyWith(
      color: context.steadyColors.textSecondary,
    ),
  );

  Widget _notCamera({
    required Key key,
    required String body,
    required Widget? primary,
    String? title,
    FoodPhotoFailure? problem,
  }) => ListView(
    key: key,
    padding: const EdgeInsets.fromLTRB(22, 18, 22, 24),
    children: [
      Icon(
        LucideIcons.camera,
        size: 40,
        color: context.steadyColors.accentTeal,
      ),
      const SizedBox(height: 16),
      if (title != null) ...[
        Semantics(
          header: true,
          child: Text(title, style: context.steadyType.headline),
        ),
        const SizedBox(height: 8),
      ],
      Text(body, style: context.steadyType.body),
      if (problem != null) ...[
        const SizedBox(height: 12),
        _problemText(problem),
      ],
      const SizedBox(height: 24),
      if (primary != null) ...[
        SizedBox(height: 52, child: primary),
        const SizedBox(height: 12),
      ],
      SizedBox(height: 52, child: _photosButton()),
      const SizedBox(height: 8),
      _describeInstead(),
    ],
  );

  Widget _cameraView(FoodPhotoFailure? problem) {
    final camera = _camera;
    return Column(
      key: const Key('foodPhotoCamera'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(SteadyRadii.card),
              child: ColoredBox(
                color: context.steadyColors.bgBase,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (camera != null && _cameraReady)
                      Semantics(
                        label: 'Camera preview',
                        child: FittedBox(
                          fit: BoxFit.cover,
                          clipBehavior: Clip.hardEdge,
                          child: SizedBox(
                            width: 1080,
                            height: 1920,
                            child: camera.preview(),
                          ),
                        ),
                      ),
                    if (problem != null)
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: _problemText(problem),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 18, 22, 8),
          child: Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: SizedBox(height: 48, child: _photosButton()),
                ),
              ),
              _Shutter(
                enabled: _cameraReady && !_shooting && problem == null,
                busy: _shooting,
                onPressed: _shoot,
              ),
              const Expanded(child: SizedBox.shrink()),
            ],
          ),
        ),
        Center(child: _describeInstead()),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _chosen(FoodPhotoChosen chosen) => ListView(
    key: const Key('foodPhotoChosen'),
    padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
    children: [
      Semantics(
        label: FoodLogCopy.photoOfMeal,
        image: true,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(SteadyRadii.card),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 360),
            child: Image.memory(
              chosen.jpeg,
              key: const Key('foodPhotoPreview'),
              fit: BoxFit.cover,
              gaplessPlayback: true,
              // Never expected (it was just encoded), but never blank.
              errorBuilder: (_, _, _) => SizedBox(
                height: 240,
                child: ColoredBox(
                  color: context.steadyColors.bgCard,
                  child: Center(
                    child: Icon(
                      LucideIcons.image,
                      color: context.steadyColors.textTertiary,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      const SizedBox(height: 18),
      Text(FoodLogCopy.photoNote, style: context.steadyType.body),
      const SizedBox(height: 8),
      TextField(
        key: const Key('foodPhotoNote'),
        controller: _note,
        placeholder: const Text(FoodLogCopy.photoNoteHint),
        borderRadius: BorderRadius.circular(SteadyRadii.textArea),
        maxLines: 3,
        maxLength: foodEstimateMaxTextChars,
        maxLengthEnforcement: MaxLengthEnforcement.enforced,
        enabled: !chosen.sending,
        textCapitalization: TextCapitalization.sentences,
      ),
      if (chosen.notRecorded) ...[
        const SizedBox(height: 12),
        Text(
          FoodLogCopy.photoNotRecorded,
          key: const Key('foodPhotoNotRecorded'),
          style: context.steadyType.body.copyWith(
            color: context.steadyColors.textSecondary,
          ),
        ),
      ],
      const SizedBox(height: 20),
      SteadyLoading(
        loading: chosen.sending,
        label: FoodLogCopy.estimatingLabel,
        child: SizedBox(
          height: 52,
          child: PrimaryButton(
            key: const Key('foodPhotoEstimate'),
            onPressed: chosen.sending
                ? null
                : () => _flow.estimateFoodPhoto(_note.text, locale: _locale),
            child: const Text(FoodLogCopy.estimate),
          ),
        ),
      ),
      const SizedBox(height: 12),
      SizedBox(
        height: 48,
        child: OutlineButton(
          key: const Key('foodPhotoRetake'),
          onPressed: chosen.sending ? null : _flow.retakeFoodPhoto,
          leading: const Icon(LucideIcons.rotateCcw),
          child: const Text(FoodLogCopy.retake),
        ),
      ),
    ],
  );
}

/// "Food": the camera's one mode in 1.2.0 (Barcode and Label stay hidden).
class _ModeChip extends StatelessWidget {
  const _ModeChip();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: DecoratedBox(
      key: const Key('foodPhotoMode'),
      decoration: BoxDecoration(
        color: context.steadyColors.coachCardFill,
        borderRadius: BorderRadius.circular(SteadyRadii.pill),
        border: Border.all(color: context.steadyColors.coachCardBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Text(FoodLogCopy.foodMode, style: context.steadyType.body),
      ),
    ),
  );
}

/// The shutter: a 72 pt ring.
class _Shutter extends StatelessWidget {
  const _Shutter({
    required this.enabled,
    required this.busy,
    required this.onPressed,
  });

  final bool enabled;
  final bool busy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    label: FoodLogCopy.takePhoto,
    button: true,
    enabled: enabled,
    excludeSemantics: true,
    child: GestureDetector(
      key: const Key('foodPhotoShutter'),
      onTap: enabled ? onPressed : null,
      child: Container(
        width: 72,
        height: 72,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: context.steadyColors.textPrimary, width: 4),
        ),
        padding: const EdgeInsets.all(5),
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: enabled || busy
                ? context.steadyColors.textPrimary
                : context.steadyColors.textDisabled,
          ),
        ),
      ),
    ),
  );
}

class _Preparing extends StatelessWidget {
  const _Preparing();

  @override
  Widget build(BuildContext context) => const Padding(
    key: Key('foodPhotoPreparing'),
    padding: EdgeInsets.fromLTRB(22, 12, 22, 24),
    child: SteadyLoading(
      loading: true,
      label: FoodLogCopy.preparingPhoto,
      skeleton: SteadySkeleton.box(height: 360, radius: SteadyRadii.card),
    ),
  );
}
