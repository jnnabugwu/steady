import 'dart:async';

import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';
import 'package:workouts_domain/workouts_domain.dart';
import 'package:workouts_presentation/src/providers.dart';
import 'package:workouts_presentation/src/workout_copy.dart';
import 'package:workouts_presentation/src/workout_plan_editor.dart';
import 'package:workouts_presentation/src/workout_reminders_card.dart';
import 'package:workouts_presentation/src/workout_widgets.dart';
import 'package:workouts_presentation/src/workouts_controller.dart';

/// The plan screen, "Your week" (#292): what the person wants to do each
/// week, up to 5 workouts, each with a name, how many times and optional
/// days, then the two reminder switches. Opened from Today's workouts card,
/// the Week tab and Settings.
///
/// Edits are a draft until "Save plan" (`savePlan`, WorkoutPlanSaved); a
/// failed save keeps the draft on screen with the failure. Callbacks only
/// (CLAUDE.md §5): [onBack], [onSaved], [onWhatCountsRequested] and
/// [onRemindersChanged]; the app layer wires them.
class WorkoutPlanModule extends ConsumerStatefulWidget {
  /// Creates the screen.
  const WorkoutPlanModule({
    required this.onBack,
    required this.onWhatCountsRequested,
    this.onSaved,
    this.onRemindersRead,
    this.onRemindersChanged,
    super.key,
  });

  /// Back to where it was opened from.
  final VoidCallback onBack;

  /// Opens "What counts" (the links screen).
  final VoidCallback onWhatCountsRequested;

  /// Called after the plan is stored. The app decides what follows.
  final VoidCallback? onSaved;

  /// Reads the reminder switches as stored, when the screen opens.
  final WorkoutRemindersRead? onRemindersRead;

  /// A reminder switch flipped: saves and schedules, answering whether it's
  /// now so (`WorkoutRemindersCard`). `null` hides the switches. Settings and
  /// scheduling aren't this feature's (#295); the app wires them.
  final WorkoutRemindersChange? onRemindersChanged;

  @override
  ConsumerState<WorkoutPlanModule> createState() => _WorkoutPlanModuleState();
}

class _WorkoutPlanModuleState extends ConsumerState<WorkoutPlanModule> {
  List<PlanItem>? _draft;
  var _saving = false;
  var _saved = false;
  Failure? _problem;
  var _ids = 0;

  String _newId() => newPlanItemId(ref.read(workoutsClockProvider)(), _ids++);

  Future<void> _save() async {
    final draft = _draft;
    if (draft == null) return;
    setState(() {
      _saving = true;
      _problem = null;
    });
    final result = await ref
        .read(workoutsControllerProvider.notifier)
        .savePlan(
          WorkoutPlan(
            items: [for (final i in draft) i.copyWith(name: i.name.trim())],
          ),
        );
    if (!mounted) return;
    setState(() {
      _saving = false;
      switch (result) {
        case Ok():
          _saved = true;
          _draft = null;
        case Err(:final failure):
          _problem = failure;
      }
    });
    if (result is Ok) widget.onSaved?.call();
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(workoutsControllerProvider);
    final stored = data.value;
    final draft = _draft ?? stored?.plan.items;
    final named = draft != null && draft.every((i) => i.name.trim().isNotEmpty);
    final changed =
        stored != null &&
        draft != null &&
        WorkoutPlan(items: draft) != stored.plan;
    return WorkoutScreen(
      title: WorkoutCopy.planTitle,
      onBack: _saving ? null : widget.onBack,
      screenKey: const Key('workoutPlanScreen'),
      children: [
        const WorkoutEyebrow(WorkoutCopy.planHeading),
        const SizedBox(height: 10),
        SteadyLoading(
          loading: data.isLoading || _saving,
          label: _saving ? WorkoutCopy.saving : WorkoutCopy.loading,
          skeleton: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: [
              SteadySkeleton.line(widthFactor: 0.6),
              SteadySkeleton.line(widthFactor: 0.4),
              SteadySkeleton.line(widthFactor: 0.5),
            ],
          ),
          child: switch (data) {
            AsyncError(:final error) when stored == null => Text(
              WorkoutCopy.readFailed(_message(error)),
              key: const Key('workoutPlanError'),
              style: context.steadyType.body,
            ),
            _ when stored == null || draft == null => null,
            _ => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                if (draft.isEmpty)
                  Text(
                    WorkoutCopy.planEmpty,
                    key: const Key('workoutPlanEmpty'),
                    style: context.steadyType.body,
                  ),
                WorkoutPlanEditor(
                  items: draft,
                  enabled: !_saving,
                  newId: _newId,
                  onChanged: (items) => setState(() {
                    _draft = items;
                    _saved = false;
                  }),
                  detailFor: (item) {
                    final types = [
                      for (final e in stored.links.entries)
                        if (e.value == item.id) workoutTypeName(e.key),
                    ];
                    return types.isEmpty ? null : WorkoutCopy.linked(types);
                  },
                ),
                if (!named)
                  Text(
                    WorkoutCopy.nameNeeded,
                    key: const Key('workoutNameNeeded'),
                    style: context.steadyType.body,
                  ),
                if (_problem case final failure?)
                  Text(
                    WorkoutCopy.saveFailed(failure.message),
                    key: const Key('workoutPlanSaveFailed'),
                    style: context.steadyType.body,
                  ),
                if (_saved && !changed)
                  Text(
                    WorkoutCopy.planSaved,
                    key: const Key('workoutPlanSaved'),
                    style: context.steadyType.body,
                  ),
                SizedBox(
                  height: 48,
                  child: PrimaryButton(
                    key: const Key('workoutSavePlan'),
                    onPressed: _saving || !changed || !named
                        ? null
                        : () => unawaited(_save()),
                    child: const Text(WorkoutCopy.savePlan),
                  ),
                ),
                SizedBox(
                  height: 48,
                  child: OutlineButton(
                    key: const Key('workoutWhatCounts'),
                    onPressed: _saving ? null : widget.onWhatCountsRequested,
                    child: const Text(WorkoutCopy.whatCounts),
                  ),
                ),
                if (widget.onRemindersChanged case final onChanged?) ...[
                  const SizedBox(height: 12),
                  WorkoutRemindersCard(
                    enabled: !_saving,
                    onRead: widget.onRemindersRead,
                    onChanged: onChanged,
                  ),
                ],
              ],
            ),
          },
        ),
      ],
    );
  }
}

String _message(Object error) => error is Failure ? error.message : '$error';
