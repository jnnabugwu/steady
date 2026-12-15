import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';
import 'package:workouts_presentation/src/workout_copy.dart';
import 'package:workouts_presentation/src/workout_widgets.dart';

/// The two reminder switches, morning and evening, both **off** until the
/// person turns them on (docs/technical_decisions.md, "A workout week",
/// point 5).
///
/// Callbacks only: it renders [morning] and [evening] and reports a change
/// through [onChanged]. It schedules nothing and keeps nothing; the real
/// settings and scheduling are the reminder unit's (#295), wired in
/// `app/lib/app_router.dart`.
class WorkoutRemindersCard extends StatelessWidget {
  /// Creates the card.
  const WorkoutRemindersCard({
    required this.morning,
    required this.evening,
    required this.onChanged,
    this.enabled = true,
    super.key,
  });

  /// Whether the morning reminder is on.
  final bool morning;

  /// Whether the evening reminder is on.
  final bool evening;

  /// Called with both switches' values after either one changes.
  final void Function({required bool morning, required bool evening}) onChanged;

  /// Whether the switches can be used.
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        const WorkoutEyebrow(WorkoutCopy.remindersHeading),
        _row(
          key: const Key('workoutMorningSwitch'),
          title: WorkoutCopy.morningTitle,
          detail: WorkoutCopy.morningDetail,
          value: morning,
          onChanged: (on) => onChanged(morning: on, evening: evening),
        ),
        _row(
          key: const Key('workoutEveningSwitch'),
          title: WorkoutCopy.eveningTitle,
          detail: WorkoutCopy.eveningDetail,
          value: evening,
          onChanged: (on) => onChanged(morning: morning, evening: on),
        ),
      ],
    );
  }

  Widget _row({
    required Key key,
    required String title,
    required String detail,
    required bool value,
    required ValueChanged<bool> onChanged,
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
                Text(title, style: SteadyType.cardTitle),
                Text(detail, style: SteadyType.body),
              ],
            ),
          ),
          Semantics(
            label: title,
            child: Switch(
              key: key,
              value: value,
              onChanged: enabled ? onChanged : null,
            ),
          ),
        ],
      ),
    );
  }
}
