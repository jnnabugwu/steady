import 'dart:async';

import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';
import 'package:workouts_domain/workouts_domain.dart';
import 'package:workouts_presentation/src/workouts_controller.dart';

/// How long the banner stays when nothing is tapped.
const workoutLoggedBannerDuration = Duration(seconds: 6);

OverlayEntry? _shownBanner;

/// Shows "Logged: Run" with **Undo** above the tab bar, [bottom] from the
/// screen's foot, for [workoutLoggedBannerDuration] (#341). Replaces one
/// already showing. Undo removes it (`removeLoggedWorkout`,
/// LoggedWorkoutRemoved).
void showWorkoutLoggedBanner(
  BuildContext context,
  LoggedWorkout logged, {
  required double bottom,
  VoidCallback? onUndone,
}) {
  _shownBanner?.remove();
  late final OverlayEntry entry;
  entry = OverlayEntry(
    // Only the card takes taps: the rest of the screen stays usable.
    builder: (context) => Align(
      alignment: Alignment.bottomCenter,
      child: Padding(
        padding: EdgeInsets.fromLTRB(12, 0, 12, bottom),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: WorkoutLoggedBanner(
            logged: logged,
            onUndone: onUndone,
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

/// The banner's card: what was logged, and **Undo**. Calls [onDismissed]
/// when its time is up.
class WorkoutLoggedBanner extends ConsumerStatefulWidget {
  /// Creates the banner.
  const WorkoutLoggedBanner({
    required this.logged,
    required this.onDismissed,
    this.onUndone,
    super.key,
  });

  /// The workout just logged.
  final LoggedWorkout logged;

  /// Called when it should go.
  final VoidCallback onDismissed;

  /// Called once the workout was removed.
  final VoidCallback? onUndone;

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
    if (undone) widget.onUndone?.call();
    _dismissAfter(Duration(seconds: undone ? 2 : 4));
  }

  @override
  Widget build(BuildContext context) {
    final text = switch (_undone) {
      null => 'Logged: ${widget.logged.name}',
      true => 'Removed.',
      false => 'Couldn’t remove it. Delete it from the Week tab.',
    };
    return Semantics(
      liveRegion: true,
      container: true,
      child: DecoratedBox(
        key: const Key('workoutLoggedBanner'),
        decoration: BoxDecoration(
          color: SteadyColors.bgCard,
          borderRadius: BorderRadius.circular(SteadyRadii.tile),
          border: Border.all(color: SteadyColors.glassBorder),
          boxShadow: const [GlassTabBar.shadow],
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 8, 8),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Row(
              spacing: 8,
              children: [
                const Icon(
                  LucideIcons.check,
                  size: 18,
                  color: SteadyColors.accentTeal,
                ),
                Expanded(
                  child: Text(
                    text,
                    key: const Key('workoutLoggedBannerText'),
                    style: SteadyType.body.copyWith(
                      color: SteadyColors.textPrimary,
                    ),
                  ),
                ),
                if (_undone == null)
                  GhostButton(
                    key: const Key('workoutLoggedUndo'),
                    onPressed: _undoing ? null : () => unawaited(_undo()),
                    child: const Text('Undo'),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
