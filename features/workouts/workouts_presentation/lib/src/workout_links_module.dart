import 'dart:async';

import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';
import 'package:workouts_domain/workouts_domain.dart';
import 'package:workouts_presentation/src/providers.dart';
import 'package:workouts_presentation/src/workout_copy.dart';
import 'package:workouts_presentation/src/workout_types.dart';
import 'package:workouts_presentation/src/workout_widgets.dart';
import 'package:workouts_presentation/src/workouts_controller.dart';

/// "What counts" (#292): the workout types Apple Health has for the person
/// from the last 90 days, with how many of each, and what each counts toward:
/// a plan item, or "Not in the plan". With no workouts in Health (none
/// recorded, no access, or no watch) it lists Apple's full list instead
/// ([appleWorkoutTypes]). A type seen for the first time is asked once, in
/// "Something new" ([NewWorkoutTypeCard]).
///
/// Each choice is saved at once (`linkWorkoutType`, WorkoutTypeLinked); a
/// failure shows under the list and leaves the choice as it was. Callbacks
/// only (CLAUDE.md §5): [onBack].
class WorkoutLinksModule extends ConsumerStatefulWidget {
  /// Creates the screen.
  const WorkoutLinksModule({required this.onBack, super.key});

  /// Back to where it was opened from.
  final VoidCallback onBack;

  @override
  ConsumerState<WorkoutLinksModule> createState() => _WorkoutLinksModuleState();
}

class _WorkoutLinksModuleState extends ConsumerState<WorkoutLinksModule> {
  var _writing = false;
  Failure? _problem;

  Future<void> _link(String type, String? itemId) async {
    setState(() {
      _writing = true;
      _problem = null;
    });
    final result = await ref
        .read(workoutsControllerProvider.notifier)
        .linkWorkoutType(type, itemId);
    if (!mounted) return;
    setState(() {
      _writing = false;
      if (result case Err(:final failure)) _problem = failure;
    });
  }

  Future<void> _choose(String type, WorkoutPlan plan) async {
    final pick = await showOverlay<_Pick>(
      context,
      const DialogConfiguration(),
      builder: (context) => SteadyAlertDialog(
        title: Text(WorkoutCopy.countsTowardTitle(workoutTypeName(type))),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            for (final item in plan.items)
              OutlineButton(
                key: Key('workoutPick-${item.id}'),
                onPressed: () =>
                    unawaited(closeOverlay<_Pick>(context, _Pick(item.id))),
                child: Text(item.name),
              ),
            OutlineButton(
              key: const Key('workoutPickNone'),
              onPressed: () =>
                  unawaited(closeOverlay<_Pick>(context, const _Pick(null))),
              child: const Text(WorkoutCopy.notInPlan),
            ),
          ],
        ),
        actions: [
          GhostButton(
            key: const Key('workoutPickCancel'),
            onPressed: () => unawaited(closeOverlay<_Pick>(context)),
            child: const Text(WorkoutCopy.cancel),
          ),
        ],
      ),
    ).future;
    if (pick == null || !mounted) return;
    await _link(type, pick.itemId);
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(workoutsControllerProvider);
    final recorded = ref.watch(recordedWorkoutTypesProvider);
    final stored = data.value;
    final types = recorded.value;
    final fromHealth = types != null && types.isNotEmpty;
    final loading = data.isLoading || recorded.isLoading;
    return WorkoutScreen(
      title: WorkoutCopy.linksTitle,
      onBack: _writing ? null : widget.onBack,
      screenKey: const Key('workoutLinksScreen'),
      children: [
        SteadyLoading(
          loading: loading || _writing,
          label: _writing ? WorkoutCopy.saving : WorkoutCopy.loading,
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
              WorkoutCopy.readFailed(
                error is Failure ? error.message : '$error',
              ),
              key: const Key('workoutLinksError'),
              style: context.steadyType.body,
            ),
            _ when stored == null || types == null => null,
            _ => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                if (stored.plan.isEmpty)
                  Text(
                    WorkoutCopy.linksNeedPlan,
                    key: const Key('workoutLinksNeedPlan'),
                    style: context.steadyType.body,
                  ),
                if (fromHealth)
                  const NewWorkoutTypeCard(key: Key('workoutLinksNewType')),
                GlassCard(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 14,
                    children: [
                      Text(
                        fromHealth
                            ? WorkoutCopy.fromHealthTitle
                            : WorkoutCopy.fromListTitle,
                        style: context.steadyType.cardTitle,
                      ),
                      Text(
                        fromHealth
                            ? WorkoutCopy.fromHealthBody
                            : WorkoutCopy.fromListBody,
                        style: context.steadyType.body,
                      ),
                      if (fromHealth)
                        for (final t in _listed(types, stored))
                          _TypeRow(
                            type: t.activityType,
                            detail: WorkoutCopy.workoutCount(t.count),
                            data: stored,
                            enabled: !_writing && !stored.plan.isEmpty,
                            onPressed: () =>
                                unawaited(_choose(t.activityType, stored.plan)),
                          )
                      else
                        for (final code in appleWorkoutTypes)
                          _TypeRow(
                            type: code,
                            data: stored,
                            enabled: !_writing && !stored.plan.isEmpty,
                            onPressed: () =>
                                unawaited(_choose(code, stored.plan)),
                          ),
                    ],
                  ),
                ),
                if (_problem case final failure?)
                  Text(
                    WorkoutCopy.saveFailed(failure.message),
                    key: const Key('workoutLinksSaveFailed'),
                    style: context.steadyType.body,
                  ),
              ],
            ),
          },
        ),
      ],
    );
  }

  /// The recorded types to list. A type with no choice yet is asked in
  /// "Something new" once something is linked; before any choice exists
  /// (the first visit) every type is listed to choose here.
  List<RecordedWorkoutType> _listed(
    List<RecordedWorkoutType> types,
    WorkoutsData data,
  ) {
    if (data.links.isEmpty) return types;
    return [
      for (final t in types)
        if (data.isLinked(t.activityType)) t,
    ];
  }
}

/// What a dialog returns: [itemId] `null` is "Not in the plan" (a dismissed
/// dialog returns no [_Pick] at all).
class _Pick {
  const _Pick(this.itemId);
  final String? itemId;
}

class _TypeRow extends StatelessWidget {
  const _TypeRow({
    required this.type,
    required this.data,
    required this.enabled,
    required this.onPressed,
    this.detail,
  });

  final String type;
  final String? detail;
  final WorkoutsData data;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final name = workoutTypeName(type);
    final choice = !data.isLinked(type)
        ? WorkoutCopy.choose
        : switch (data.planItemIdFor(type)) {
            final id? => data.plan.itemById(id)?.name ?? WorkoutCopy.choose,
            null => WorkoutCopy.notInPlan,
          };
    return Row(
      key: Key('workoutType-$type'),
      spacing: 12,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 2,
            children: [
              Text(
                name,
                style: context.steadyType.body.copyWith(
                  color: context.steadyColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (detail != null) Text(detail!, style: context.steadyType.body),
            ],
          ),
        ),
        Semantics(
          label: '$name counts toward $choice',
          button: true,
          excludeSemantics: true,
          child: OutlineButton(
            key: Key('workoutChoice-$type'),
            trailing: const Icon(LucideIcons.chevronDown),
            onPressed: enabled ? onPressed : null,
            child: Text(choice),
          ),
        ),
      ],
    );
  }
}

/// "Something new": the first workout type Apple Health has that the person
/// hasn't chosen for, asked about with [WorkoutTypeQuestion]. Asked once: a
/// choice, "Not in the plan" included, is kept.
///
/// Renders nothing when there's nothing new, or no plan to count toward.
class NewWorkoutTypeCard extends ConsumerWidget {
  /// Creates the card.
  const NewWorkoutTypeCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unlinked = ref.watch(unlinkedWorkoutTypesProvider).value;
    final plan = ref.watch(workoutsControllerProvider).value?.plan;
    if (unlinked == null || unlinked.isEmpty || plan == null || plan.isEmpty) {
      return const SizedBox.shrink();
    }
    return GlassCard(
      key: const Key('newWorkoutTypeCard'),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Text(WorkoutCopy.somethingNew, style: context.steadyType.cardTitle),
          WorkoutTypeQuestion(
            key: ValueKey('workoutTypeQuestion-${unlinked.first}'),
            type: unlinked.first,
            items: plan.items,
          ),
        ],
      ),
    );
  }
}

/// "Pickleball showed up in Apple Health. Does it count toward anything?",
/// with a chip for each plan item and "Not in the plan". A choice is saved at
/// once (`linkWorkoutType`, WorkoutTypeLinked); a failed one says so and can
/// be tapped again. "What counts" and Today's workouts card show it.
class WorkoutTypeQuestion extends ConsumerStatefulWidget {
  /// Creates the question about [type].
  const WorkoutTypeQuestion({
    required this.type,
    required this.items,
    super.key,
  });

  /// The workout type's code.
  final String type;

  /// The plan's items, to count toward.
  final List<PlanItem> items;

  @override
  ConsumerState<WorkoutTypeQuestion> createState() =>
      _WorkoutTypeQuestionState();
}

class _WorkoutTypeQuestionState extends ConsumerState<WorkoutTypeQuestion> {
  var _writing = false;
  Failure? _problem;

  Future<void> _answer(String? itemId) async {
    setState(() {
      _writing = true;
      _problem = null;
    });
    final result = await ref
        .read(workoutsControllerProvider.notifier)
        .linkWorkoutType(widget.type, itemId);
    if (!mounted) return;
    setState(() {
      _writing = false;
      if (result case Err(:final failure)) _problem = failure;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Text(
          WorkoutCopy.newTypeQuestion(workoutTypeName(widget.type)),
          key: const Key('newWorkoutTypeQuestion'),
          style: context.steadyType.body,
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final item in widget.items)
              WorkoutChip(
                key: Key('newWorkoutType-${item.id}'),
                label: item.name,
                selected: false,
                onPressed: _writing ? null : () => unawaited(_answer(item.id)),
              ),
            WorkoutChip(
              key: const Key('newWorkoutTypeNone'),
              label: WorkoutCopy.notInPlan,
              selected: false,
              onPressed: _writing ? null : () => unawaited(_answer(null)),
            ),
          ],
        ),
        if (_problem case final failure?)
          Text(
            WorkoutCopy.saveFailed(failure.message),
            key: const Key('newWorkoutTypeFailed'),
            style: context.steadyType.body,
          ),
      ],
    );
  }
}
