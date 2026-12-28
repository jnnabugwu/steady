import 'dart:async';

import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';
import 'package:workouts_presentation/src/workout_copy.dart';
import 'package:workouts_presentation/src/workout_widgets.dart';

/// The app's answer to a reminder switch flipped: both switches' new state
/// in, whether it's now so out. `false` (iOS doesn't let Steady notify, or
/// it couldn't be saved) leaves the switches as they were.
typedef WorkoutRemindersChange = Future<bool> Function({
  required bool morning,
  required bool evening,
});

/// Reads the switches as stored, or `null` when they can't be read (they
/// then show off).
typedef WorkoutRemindersRead =
    Future<({bool morning, bool evening})?> Function();

/// The two reminder switches, morning and evening, both **off** until the
/// person turns them on (docs/technical_decisions.md, "A workout week",
/// point 5).
///
/// Callbacks only: it shows what [onRead] answers (off until then), and
/// reports a flip through [onChanged], which saves and schedules (the
/// reminder unit, #295, wired in `app/lib/app_router.dart`). The switch
/// moves only once [onChanged] says yes; a no shows
/// [WorkoutCopy.remindersNotAllowed] under them.
class WorkoutRemindersCard extends StatefulWidget {
  /// Creates the card.
  const WorkoutRemindersCard({
    required this.onChanged,
    this.onRead,
    this.enabled = true,
    super.key,
  });

  /// Called with both switches' values after either one is flipped.
  final WorkoutRemindersChange onChanged;

  /// The stored switches, read once when the card first shows.
  final WorkoutRemindersRead? onRead;

  /// Whether the switches can be used.
  final bool enabled;

  @override
  State<WorkoutRemindersCard> createState() => _WorkoutRemindersCardState();
}

class _WorkoutRemindersCardState extends State<WorkoutRemindersCard> {
  var _morning = false;
  var _evening = false;
  var _asking = false;
  var _notAllowed = false;

  /// A flip came before the read answered: the read mustn't undo it.
  var _touched = false;

  @override
  void initState() {
    super.initState();
    unawaited(_read());
  }

  Future<void> _read() async {
    final read = widget.onRead;
    if (read == null) return;
    ({bool morning, bool evening})? stored;
    try {
      stored = await read();
    } on Object {
      stored = null;
    }
    if (!mounted || _touched || stored == null) return;
    setState(() {
      _morning = stored!.morning;
      _evening = stored.evening;
    });
  }

  Future<void> _change({bool? morning, bool? evening}) async {
    if (_asking) return;
    _touched = true;
    final nextMorning = morning ?? _morning;
    final nextEvening = evening ?? _evening;
    setState(() {
      _asking = true;
      _notAllowed = false;
    });
    var done = false;
    try {
      done = await widget.onChanged(morning: nextMorning, evening: nextEvening);
    } on Object catch (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'workouts_presentation',
          context: ErrorDescription('while changing workout reminders'),
        ),
      );
    }
    if (!mounted) return;
    setState(() {
      _asking = false;
      if (done) {
        _morning = nextMorning;
        _evening = nextEvening;
      } else {
        _notAllowed = true;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final usable = widget.enabled && !_asking;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        const WorkoutHeading(WorkoutCopy.remindersHeading),
        _row(
          key: const Key('workoutMorningSwitch'),
          title: WorkoutCopy.morningTitle,
          detail: WorkoutCopy.morningDetail,
          value: _morning,
          onChanged: usable ? (on) => unawaited(_change(morning: on)) : null,
        ),
        _row(
          key: const Key('workoutEveningSwitch'),
          title: WorkoutCopy.eveningTitle,
          detail: WorkoutCopy.eveningDetail,
          value: _evening,
          onChanged: usable ? (on) => unawaited(_change(evening: on)) : null,
        ),
        if (_notAllowed)
          Text(
            WorkoutCopy.remindersNotAllowed,
            key: const Key('workoutRemindersNotAllowed'),
            style: context.steadyType.body.copyWith(
              color: context.steadyColors.textTertiary,
            ),
          ),
      ],
    );
  }

  Widget _row({
    required Key key,
    required String title,
    required String detail,
    required bool value,
    required ValueChanged<bool>? onChanged,
  }) {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        spacing: 12,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text(
                  title,
                  style: context.steadyType.body.copyWith(
                    color: context.steadyColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(detail, style: context.steadyType.body),
              ],
            ),
          ),
          Semantics(
            label: title,
            child: Switch(key: key, value: value, onChanged: onChanged),
          ),
        ],
      ),
    );
  }
}
