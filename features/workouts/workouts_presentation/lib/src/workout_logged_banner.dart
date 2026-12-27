import 'dart:async';

import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';
import 'package:workouts_domain/workouts_domain.dart';
import 'package:workouts_presentation/src/workout_copy.dart';
import 'package:workouts_presentation/src/workouts_controller.dart';

/// How long the undo banner stays up.
const workoutLoggedBannerDuration = Duration(seconds: 6);

OverlayEntry? _shownBanner;

/// Shows the undo banner (#341) over everything, [bottom] above the
/// screen's bottom edge (the app passes the tab bar's height): "Logged
/// Tennis", with **Undo**, which removes [logged] again. It goes after
/// [workoutLoggedBannerDuration], or a moment after an undo. A new banner
/// replaces one still showing. Like the saved foods' banner, only the card
/// takes taps.
void showWorkoutLoggedBanner(
  BuildContext context,
  LoggedWorkout logged, {
  required double bottom,
}) {
  _shownBanner?.remove();
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (context) => Align(
      alignment: Alignment.bottomCenter,
      child: Padding(
        padding: EdgeInsets.fromLTRB(12, 0, 12, bottom),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: WorkoutLoggedBanner(
            logged: logged,
            onDismissed: () {
              if (_shownBanner == entry) {
                entry.remove();
                _shownBanner = null;
              }
            },
          ),
        ),
      ),
    ),
  );
  _shownBanner = entry;
  Overlay.of(context, rootOverlay: true).insert(entry);
}

/// The undo banner's card: what was logged, and **Undo**
/// (`removeLoggedWorkout`, LoggedWorkoutRemoved). Calls [onDismissed] when
/// its time is up.
class WorkoutLoggedBanner extends ConsumerStatefulWidget {
  /// Creates the banner.
  const WorkoutLoggedBanner({
    required this.logged,
    required this.onDismissed,
    super.key,
  });

  /// What was logged.
  final LoggedWorkout logged;

  /// Called when it should go.
  final VoidCallback onDismissed;

  @override
  ConsumerState<WorkoutLoggedBanner> createState() =>
      _WorkoutLoggedBannerState();
}

class _WorkoutLoggedBannerState extends ConsumerState<WorkoutLoggedBanner> {
  Timer? _timer;
  bool? _undone;
  var _undoing = false;

  @override
  void initState() {
    super.initState();
    _dismissAfter(workoutLoggedBannerDuration);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _dismissAfter(Duration wait) {
    _timer?.cancel();
    _timer = Timer(wait, widget.onDismissed);
  }

  Future<void> _undo() async {
    _timer?.cancel();
    setState(() => _undoing = true);
    final result = await ref
        .read(workoutsControllerProvider.notifier)
        .removeLoggedWorkout(widget.logged.id);
    if (!mounted) return;
    final undone = result is Ok;
    setState(() {
      _undoing = false;
      _undone = undone;
    });
    _dismissAfter(Duration(seconds: undone ? 2 : 4));
  }

  @override
  Widget build(BuildContext context) {
    final text = switch (_undone) {
      null => WorkoutCopy.logged(widget.logged.name),
      true => WorkoutCopy.loggedUndone,
      false => WorkoutCopy.loggedUndoFailed,
    };
    return Semantics(
      liveRegion: true,
      container: true,
      child: DecoratedBox(
        key: const Key('workoutLoggedBanner'),
        decoration: BoxDecoration(
          color: context.steadyColors.bgCard,
          borderRadius: BorderRadius.circular(SteadyRadii.tile),
          border: Border.all(color: context.steadyColors.glassBorder),
          boxShadow: [FloatingSurface.shadow(context)],
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 8, 8),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Row(
              spacing: 8,
              children: [
                Icon(
                  LucideIcons.check,
                  size: 18,
                  color: context.steadyColors.accentTeal,
                ),
                Expanded(
                  child: Text(
                    text,
                    key: const Key('workoutLoggedBannerText'),
                    style: context.steadyType.body.copyWith(
                      color: context.steadyColors.textPrimary,
                    ),
                  ),
                ),
                if (_undone == null)
                  GhostButton(
                    key: const Key('workoutLoggedUndo'),
                    onPressed: _undoing ? null : () => unawaited(_undo()),
                    child: const Text(WorkoutCopy.undo),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
