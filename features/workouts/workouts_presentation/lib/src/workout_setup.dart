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
import 'package:workouts_presentation/src/workout_types.dart';
import 'package:workouts_presentation/src/workout_widgets.dart';
import 'package:workouts_presentation/src/workouts_controller.dart';

/// Today's "Plan your workout week" card (#292), for people who finished
/// onboarding before the workout week existed: **Plan my week** opens the
/// setup ([onPlanRequested]), **Not now** hides the card
/// (`dismissWorkoutSetup`, WorkoutSetupDismissed; in memory, so a relaunch
/// offers it again until there's a plan).
///
/// Renders nothing unless [workoutSetupOfferedProvider] says to. Callbacks
/// only (CLAUDE.md §5); the app layer composes it into Today.
class WorkoutSetupCard extends ConsumerWidget {
  /// Creates the card.
  const WorkoutSetupCard({required this.onPlanRequested, super.key});

  /// Opens the setup.
  final VoidCallback onPlanRequested;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(workoutSetupOfferedProvider)) {
      return const SizedBox.shrink();
    }
    return GlassCard(
      key: const Key('workoutSetupCard'),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [
          const Text(WorkoutCopy.inviteEyebrow, style: SteadyType.eyebrow),
          const Text(WorkoutCopy.inviteTitle, style: SteadyType.cardTitle),
          const Text(WorkoutCopy.inviteBody, style: SteadyType.body),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              SizedBox(
                height: 44,
                child: PrimaryButton(
                  key: const Key('workoutSetupPlan'),
                  onPressed: onPlanRequested,
                  child: const Text(WorkoutCopy.planMyWeek),
                ),
              ),
              SizedBox(
                height: 44,
                child: GhostButton(
                  key: const Key('workoutSetupNotNow'),
                  onPressed: () => ref
                      .read(workoutSetupDismissalProvider.notifier)
                      .dismissWorkoutSetup(),
                  child: const Text(WorkoutCopy.notNow),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

enum _Step { why, plan }

/// The setup from Today (#292): a line saying why, Health's sheet for
/// workouts only, then the plan with a suggested count for each workout
/// found in the last 90 days and the two reminder switches (off), then
/// **Save my week**.
///
/// **Health declined, or no workouts there, still works:** the plan step
/// offers Apple's list ([appleWorkoutTypes]) and "+ Add a workout" instead.
/// Days aren't asked here; they're set later on the plan screen. Saving
/// stores the plan (`savePlan`), links each workout found to its row
/// (`linkWorkoutType`) and links the ones the person removed to "Not in the
/// plan", so none is asked about again. Nothing is written to Apple Health.
///
/// Callbacks only (CLAUDE.md §5): [onWorkoutAccessRequested] shows Health's
/// sheet (the app wires `requestWorkoutAccess`), [onFinished] after a save,
/// [onLeft] for "Not now" or back, and [onRemindersChanged] with the
/// switches' values after a save (the reminder unit, #295, wires it).
class WorkoutSetupModule extends ConsumerStatefulWidget {
  /// Creates the setup.
  const WorkoutSetupModule({
    required this.onWorkoutAccessRequested,
    required this.onFinished,
    required this.onLeft,
    this.remindersMorning = false,
    this.remindersEvening = false,
    this.onRemindersChanged,
    super.key,
  });

  /// Shows Health's permission sheet for workouts. Completes when it's
  /// answered; whether it was allowed isn't known, and isn't needed.
  final Future<void> Function() onWorkoutAccessRequested;

  /// The week is saved.
  final VoidCallback onFinished;

  /// The person left without saving.
  final VoidCallback onLeft;

  /// Whether the morning reminder starts on, passed in.
  final bool remindersMorning;

  /// Whether the evening reminder starts on, passed in.
  final bool remindersEvening;

  /// Called after a save with both switches' values. `null` hides the
  /// switches.
  final void Function({required bool morning, required bool evening})?
  onRemindersChanged;

  @override
  ConsumerState<WorkoutSetupModule> createState() => _WorkoutSetupModuleState();
}

class _WorkoutSetupModuleState extends ConsumerState<WorkoutSetupModule> {
  _Step _step = _Step.why;
  var _reading = false;
  var _saving = false;
  Failure? _problem;

  /// The plan's rows.
  List<PlanItem> _items = const [];

  /// Which recorded type each row came from, by row id.
  final _typeOfItem = <String, String>{};

  /// Every type Health had, for linking the removed ones to "not in the plan".
  List<String> _recorded = const [];

  late bool _morning = widget.remindersMorning;
  late bool _evening = widget.remindersEvening;
  var _ids = 0;

  String _newId() {
    final now = ref.read(workoutsClockProvider)();
    return 'w${now.microsecondsSinceEpoch}-${_ids++}';
  }

  Future<void> _continue() async {
    setState(() => _reading = true);
    try {
      await widget.onWorkoutAccessRequested();
    } on Object {
      // A sheet that couldn't show reads like a declined one: the plan step
      // offers Apple's list.
    }
    if (!mounted) return;
    ref.invalidate(recordedWorkoutTypesProvider);
    final types = await ref.read(recordedWorkoutTypesProvider.future);
    if (!mounted) return;
    final items = <PlanItem>[];
    for (final t in types.take(workoutPlanMaxItems)) {
      final id = _newId();
      _typeOfItem[id] = t.activityType;
      items.add(
        PlanItem(
          id: id,
          name: workoutTypeName(t.activityType),
          timesPerWeek: suggestedTimesPerWeek(t.count),
        ),
      );
    }
    setState(() {
      _reading = false;
      _recorded = [for (final t in types) t.activityType];
      _items = items;
      _step = _Step.plan;
    });
  }

  void _addFromList(String type) {
    if (_items.length >= workoutPlanMaxItems) return;
    final id = _newId();
    _typeOfItem[id] = type;
    setState(() {
      _items = [
        ..._items,
        PlanItem(id: id, name: workoutTypeName(type), timesPerWeek: 1),
      ];
    });
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _problem = null;
    });
    final controller = ref.read(workoutsControllerProvider.notifier);
    final items = [for (final i in _items) i.copyWith(name: i.name.trim())];
    final saved = await controller.savePlan(WorkoutPlan(items: items));
    if (saved case Err(:final failure)) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _problem = failure;
      });
      return;
    }
    // Each workout Health had goes to its row, or to "Not in the plan" when
    // the row was removed: it's answered, so it isn't asked about again.
    // A failed link keeps the draft on screen with the failure: saving again
    // rewrites the same plan (same ids) and writes the links again.
    final linked = <String>{};
    Failure? linkFailure;
    Future<void> link(String type, String? itemId) async {
      final result = await controller.linkWorkoutType(type, itemId);
      if (result case Err(:final failure)) linkFailure ??= failure;
    }

    for (final item in items) {
      final type = _typeOfItem[item.id];
      if (type != null && linked.add(type)) await link(type, item.id);
    }
    for (final type in _recorded) {
      if (linked.add(type)) await link(type, null);
    }
    if (!mounted) return;
    if (linkFailure case final failure?) {
      setState(() {
        _saving = false;
        _problem = failure;
      });
      return;
    }
    if (!mounted) return;
    setState(() => _saving = false);
    widget.onRemindersChanged?.call(morning: _morning, evening: _evening);
    widget.onFinished();
  }

  @override
  Widget build(BuildContext context) {
    final busy = _reading || _saving;
    return WorkoutScreen(
      title: WorkoutCopy.inviteTitle,
      onBack: busy ? null : widget.onLeft,
      screenKey: const Key('workoutSetupScreen'),
      children: [
        SteadyLoading(
          loading: busy,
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
          child: switch (_step) {
            _Step.why when _reading => null,
            _Step.why => _why(),
            _Step.plan => _plan(),
          },
        ),
      ],
    );
  }

  Widget _why() => Column(
    key: const Key('workoutSetupWhy'),
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 16,
    children: [
      const Text(WorkoutCopy.whyBody, style: SteadyType.body),
      SizedBox(
        height: 48,
        child: PrimaryButton(
          key: const Key('workoutSetupContinue'),
          onPressed: () => unawaited(_continue()),
          child: const Text(WorkoutCopy.continueLabel),
        ),
      ),
      SizedBox(
        height: 48,
        child: GhostButton(
          key: const Key('workoutSetupWhyNotNow'),
          onPressed: widget.onLeft,
          child: const Text(WorkoutCopy.notNow),
        ),
      ),
    ],
  );

  Widget _plan() {
    final named =
        _items.isNotEmpty && _items.every((i) => i.name.trim().isNotEmpty);
    final fromList = _recorded.isEmpty;
    final offered = [
      for (final code in appleWorkoutTypes)
        if (!_typeOfItem.entries.any(
          (e) => e.value == code && _items.any((i) => i.id == e.key),
        ))
          code,
    ];
    return Column(
      key: const Key('workoutSetupPlanStep'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Text(
          fromList ? WorkoutCopy.setupFromList : WorkoutCopy.setupFromHealth,
          key: const Key('workoutSetupIntro'),
          style: SteadyType.body,
        ),
        WorkoutPlanEditor(
          items: _items,
          showDays: false,
          newId: _newId,
          onChanged: (items) => setState(() => _items = items),
        ),
        if (fromList && _items.length < workoutPlanMaxItems) ...[
          const WorkoutEyebrow(WorkoutCopy.quickPicksHeading),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final code in offered)
                WorkoutChip(
                  key: Key('workoutQuickPick-$code'),
                  label: workoutTypeName(code),
                  selected: false,
                  onPressed: () => _addFromList(code),
                ),
            ],
          ),
        ],
        if (widget.onRemindersChanged != null)
          WorkoutRemindersCard(
            morning: _morning,
            evening: _evening,
            onChanged: ({required morning, required evening}) => setState(() {
              _morning = morning;
              _evening = evening;
            }),
          ),
        if (_items.isEmpty)
          const Text(
            WorkoutCopy.setupNeedsOne,
            key: Key('workoutSetupNeedsOne'),
            style: SteadyType.body,
          )
        else if (!named)
          const Text(
            WorkoutCopy.nameNeeded,
            key: Key('workoutSetupNameNeeded'),
            style: SteadyType.body,
          ),
        if (_problem case final failure?)
          Text(
            WorkoutCopy.saveFailed(failure.message),
            key: const Key('workoutSetupSaveFailed'),
            style: SteadyType.body,
          ),
        SizedBox(
          height: 48,
          child: PrimaryButton(
            key: const Key('workoutSetupSave'),
            onPressed: named ? () => unawaited(_save()) : null,
            child: const Text(WorkoutCopy.saveMyWeek),
          ),
        ),
      ],
    );
  }
}
