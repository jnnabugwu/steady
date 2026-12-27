import 'dart:async';

import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';
import 'package:workouts_domain/workouts_domain.dart'
    show LoggedWorkout, workoutTypeName;
import 'package:workouts_presentation/src/providers.dart';
import 'package:workouts_presentation/src/workout_copy.dart';
import 'package:workouts_presentation/src/workout_count.dart';
import 'package:workouts_presentation/src/workout_format.dart';
import 'package:workouts_presentation/src/workout_marks.dart';
import 'package:workouts_presentation/src/workout_week_state.dart';
import 'package:workouts_presentation/src/workouts_controller.dart';

/// The Week tab's workouts view (#294): the plan's items by day (Friday to
/// Thursday), a day the item is planned for outlined, "Other" for what Health
/// recorded that isn't in the plan, a legend, totals and the list of
/// recorded workouts.
///
/// **Totals are Health's workouts only** (count, time, active energy): a
/// "yes" counts toward an item's times but adds no time or energy, since
/// there's nothing to add. No streaks and no scores; an empty day is dim,
/// never red or "missed".
///
/// Shows only when there's a plan or a workout this week; takes no space
/// otherwise and where the workout week isn't bound (the Mac). Knows no
/// routes: [onEditPlan] is the "Edit plan" link, or `null` for none.
class WeekWorkoutsCard extends ConsumerWidget {
  /// Creates the view for the week containing [day].
  const WeekWorkoutsCard({required this.day, this.onEditPlan, super.key});

  /// A day in the week shown, normalised to local midnight; the week is
  /// the Friday-Thursday one containing it.
  final DateTime day;

  /// Called when "Edit plan" is tapped, or `null` for no link.
  final void Function()? onEditPlan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(workoutsSupportAvailableProvider)) {
      return const SizedBox.shrink();
    }
    final today = DateTime(day.year, day.month, day.day);
    final state = ref.watch(workoutWeekStateProvider(today));
    final value = state.value;
    if (state.hasError && value == null) {
      final error = state.error;
      return _spaced(
        GlassCard(
          key: const Key('weekWorkoutsError'),
          child: Text(
            error is Failure
                ? 'Something went wrong: ${error.message}'
                : "Couldn't read your workouts.",
            style: context.steadyType.body,
          ),
        ),
      );
    }
    if (value != null && !value.hasAnything) return const SizedBox.shrink();
    return _spaced(
      SteadyLoading(
        loading: state.isLoading,
        label: 'Loading your workouts',
        skeleton: const SteadySkeleton.card(
          padding: EdgeInsets.fromLTRB(18, 16, 18, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SteadySkeleton.line(width: 150, height: 10),
              SizedBox(height: 10),
              SteadySkeleton.line(width: 110, height: 20),
              SizedBox(height: 18),
              SteadySkeleton.line(height: 34),
              SizedBox(height: 8),
              SteadySkeleton.line(height: 34),
            ],
          ),
        ),
        child: value == null
            ? null
            : _View(state: value, onEditPlan: onEditPlan),
      ),
    );
  }

  /// The 12 px above the card is the card's own, so where it shows nothing
  /// the list that holds it keeps no gap.
  Widget _spaced(Widget card) =>
      Padding(padding: const EdgeInsets.only(top: 12), child: card);
}

class _View extends StatelessWidget {
  const _View({required this.state, required this.onEditPlan});

  final WorkoutWeekState state;
  final void Function()? onEditPlan;

  DateTime _dayAt(int i) {
    final first = state.week.window.first;
    return DateTime(first.year, first.month, first.day + i);
  }

  @override
  Widget build(BuildContext context) {
    final window = state.week.window;
    final workouts = state.workouts;
    final others = [...state.week.other, ...state.week.unlinked];
    final days = [for (var i = 0; i < 7; i++) _dayAt(i)];
    final totalSeconds = workouts.fold<int>(
      0,
      (sum, w) => sum + w.durationSeconds,
    );
    final energy = [
      for (final w in workouts)
        if (w.activeKcal != null) w.activeKcal!,
    ];
    final energyTotal = energy.fold<int>(0, (a, b) => a + b);
    final energyText = energy.isEmpty
        ? ''
        : ' · ${formatThousandsInt(energyTotal)} kcal burned in them';
    // A type not chosen for yet counts toward nothing (workouts_domain), so
    // the unlinked ones stay in the Other row and out of this number.
    final logged = state.week.allLogged;
    final done = state.hasPlan
        ? state.week.items.fold<int>(0, (s, i) => s + i.count) +
              state.week.other.length +
              state.week.otherLogged.length
        : workouts.length + logged.length;
    // The Other row (or the only row, with no plan): what Health recorded
    // that counts toward no item, and what was logged by hand to none.
    final otherRecorded = state.hasPlan ? others : workouts;
    final otherLogged = state.hasPlan ? state.week.otherLogged : logged;
    final otherTotal = otherRecorded.length + otherLogged.length;
    return GlassCard(
      key: const Key('weekWorkoutsCard'),
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  'Workouts · ${formatShortDate(window.first)} – '
                          '${formatShortDate(window.last)}'
                      .toUpperCase(),
                  style: context.steadyType.eyebrow,
                ),
              ),
              if (onEditPlan != null)
                GestureDetector(
                  key: const Key('weekWorkoutsEditPlan'),
                  behavior: HitTestBehavior.opaque,
                  onTap: onEditPlan,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 12, bottom: 8),
                    child: Text(
                      'Edit plan',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: context.steadyColors.accentTealHover,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          Text(
            '$done so far',
            key: const Key('weekWorkoutsHeadline'),
            style: context.steadyType.cardTitle,
          ),
          const SizedBox(height: 16),
          ExcludeSemantics(
            child: Row(
              children: [
                const SizedBox(width: 108),
                for (final d in days)
                  Expanded(
                    child: Center(
                      child: Text(
                        weekdayLetter(d),
                        style: context.steadyType.body.copyWith(
                          fontSize: 13,
                          fontWeight: d == state.day
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: d == state.day
                              ? context.steadyColors.accentTealHover
                              : context.steadyColors.textTertiary,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          for (final item in state.week.items)
            _GridRow(
              key: Key('weekWorkoutsRow_${item.item.id}'),
              label: item.item.name,
              many: isManyWorkouts(item.count) ? item.count : null,
              semantics: workoutCountSemantics(item),
              cells: [
                for (final d in days)
                  WorkoutCell(
                    seed: boulderSeed(d),
                    mark: item.recorded.any((w) => _sameDay(w.start, d))
                        ? WorkoutMark.recorded
                        : item.saidYes.any((a) => _sameDay(a.date, d)) ||
                              item.logged.any((w) => _sameDay(w.date, d))
                        ? WorkoutMark.saidYes
                        : WorkoutMark.empty,
                    count:
                        item.recorded
                            .where((w) => _sameDay(w.start, d))
                            .length +
                        item.saidYes.where((a) => _sameDay(a.date, d)).length +
                        item.logged.where((w) => _sameDay(w.date, d)).length,
                    planned: item.item.plannedOn(d.weekday),
                  ),
              ],
            ),
          if (otherTotal > 0 || !state.hasPlan)
            _GridRow(
              key: const Key('weekWorkoutsRow_other'),
              label: state.hasPlan ? 'Other' : 'Workouts',
              many: isManyWorkouts(otherTotal) ? otherTotal : null,
              semantics: state.hasPlan
                  ? 'Other: $otherTotal this week'
                  : '$otherTotal this week',
              cells: [
                for (final d in days)
                  WorkoutCell(
                    seed: boulderSeed(d),
                    mark: otherRecorded.any((w) => _sameDay(w.start, d))
                        ? WorkoutMark.recorded
                        : otherLogged.any((w) => _sameDay(w.date, d))
                        ? WorkoutMark.saidYes
                        : WorkoutMark.empty,
                    count:
                        otherRecorded
                            .where((w) => _sameDay(w.start, d))
                            .length +
                        otherLogged.where((w) => _sameDay(w.date, d)).length,
                  ),
              ],
            ),
          const SizedBox(height: 12),
          const Wrap(
            spacing: 16,
            runSpacing: 8,
            children: [
              _LegendEntry(mark: WorkoutMark.recorded, label: 'Apple Health'),
              _LegendEntry(mark: WorkoutMark.saidYes, label: 'Logged by you'),
              _LegendEntry(mark: WorkoutMark.empty, label: 'Planned day'),
            ],
          ),
          const SizedBox(height: 14),
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: context.steadyColors.borderSubtleStrong),
              ),
            ),
            child: const SizedBox(height: 1),
          ),
          const SizedBox(height: 12),
          Text(
            workouts.isEmpty
                ? 'Nothing recorded in Apple Health yet this week.'
                : '${workouts.length} recorded · '
                      '${formatWorkoutDuration(totalSeconds)}'
                      '$energyText',
            key: const Key('weekWorkoutsTotals'),
            style: context.steadyType.body.copyWith(fontSize: 14),
          ),
          for (final w in workouts.reversed) ...[
            const SizedBox(height: 10),
            _WorkoutLine(workout: w),
          ],
          if (logged.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              WorkoutCopy.loggedTotals(logged.length),
              key: const Key('weekWorkoutsLoggedTotals'),
              style: context.steadyType.body.copyWith(fontSize: 14),
            ),
            for (final w in logged.reversed) ...[
              const SizedBox(height: 10),
              _LoggedLine(workout: w),
            ],
          ],
        ],
      ),
    );
  }
}

bool _sameDay(DateTime a, DateTime b) {
  final l = a.toLocal();
  return l.year == b.year && l.month == b.month && l.day == b.day;
}

class _GridRow extends StatelessWidget {
  const _GridRow({
    required this.label,
    required this.semantics,
    required this.cells,
    this.many,
    super.key,
  });

  /// The row's number once it's past a full row of seven (#312), or `null`.
  final int? many;

  final String label;
  final String semantics;
  final List<Widget> cells;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: semantics,
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Row(
            children: [
              SizedBox(
                width: 108,
                child: Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Row(
                    spacing: 6,
                    children: [
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.steadyType.body.copyWith(
                            fontSize: 15,
                            color: context.steadyColors.textPrimary,
                          ),
                        ),
                      ),
                      if (many case final n?)
                        Text(
                          workoutManyLabel(n),
                          key: const Key('weekWorkoutsMany'),
                          style: context.steadyType.body.copyWith(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: context.steadyColors.accentTealHover,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              for (final c in cells)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: c,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LegendEntry extends StatelessWidget {
  const _LegendEntry({required this.mark, required this.label});

  final WorkoutMark mark;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        switch (mark) {
          WorkoutMark.empty => CustomPaint(
            painter: DashedOutlinePainter(
              color: context.steadyColors.workoutDimmed,
              radius: SteadyRadii.pill,
            ),
            child: const SizedBox(width: 26, height: 14),
          ),
          _ => WorkoutStone(mark: mark),
        },
        Text(label, style: context.steadyType.body.copyWith(fontSize: 14)),
      ],
    );
  }
}

class _WorkoutLine extends StatelessWidget {
  const _WorkoutLine({required this.workout});

  final HealthWorkout workout;

  @override
  Widget build(BuildContext context) {
    final start = workout.start.toLocal();
    final parts = [
      formatWeekdayDate(start),
      formatWorkoutDuration(workout.durationSeconds),
      if (workout.activeKcal != null) '${workout.activeKcal} kcal',
      ?workout.sourceName,
    ];
    return Column(
      key: Key('weekWorkout_${workout.start.microsecondsSinceEpoch}'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          workoutTypeName(workout.activityType),
          style: context.steadyType.body.copyWith(
            fontWeight: FontWeight.w600,
            color: context.steadyColors.textPrimary,
          ),
        ),
        Text(
          parts.join(' · '),
          style: context.steadyType.body.copyWith(
            fontSize: 13,
            color: context.steadyColors.textTertiary,
          ),
        ),
      ],
    );
  }
}

/// A workout the person logged by hand, in the Week view's list, with
/// **Delete** (asked once more). Not part of Health's totals above: it adds
/// no time or energy there.
class _LoggedLine extends ConsumerStatefulWidget {
  const _LoggedLine({required this.workout});

  final LoggedWorkout workout;

  @override
  ConsumerState<_LoggedLine> createState() => _LoggedLineState();
}

class _LoggedLineState extends ConsumerState<_LoggedLine> {
  var _asking = false;
  var _failed = false;

  /// Domain event: LoggedWorkoutRemoved.
  Future<void> _delete() async {
    final result = await ref
        .read(workoutsControllerProvider.notifier)
        .removeLoggedWorkout(widget.workout.id);
    if (!mounted) return;
    if (result is Err) {
      setState(() {
        _asking = false;
        _failed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.workout;
    final parts = [
      formatWeekdayDate(w.date),
      if (w.minutes != null) '${w.minutes} min',
      'logged by you',
    ];
    return Row(
      key: Key('weekLogged_${w.id}'),
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _asking ? WorkoutCopy.deleteLoggedQuestion(w.name) : w.name,
                style: context.steadyType.body.copyWith(
                  fontWeight: FontWeight.w600,
                  color: context.steadyColors.textPrimary,
                ),
              ),
              Text(
                _failed ? "Couldn't delete it. Try again." : parts.join(' · '),
                style: context.steadyType.body.copyWith(
                  fontSize: 13,
                  color: context.steadyColors.textTertiary,
                ),
              ),
            ],
          ),
        ),
        if (_asking) ...[
          GhostButton(
            key: Key('weekLoggedCancel_${w.id}'),
            onPressed: () => setState(() => _asking = false),
            child: const Text(WorkoutCopy.cancel),
          ),
          GhostButton(
            key: Key('weekLoggedConfirm_${w.id}'),
            onPressed: () => unawaited(_delete()),
            child: const Text(WorkoutCopy.deleteLogged),
          ),
        ] else
          GhostButton(
            key: Key('weekLoggedDelete_${w.id}'),
            onPressed: () => setState(() {
              _asking = true;
              _failed = false;
            }),
            child: const Text(WorkoutCopy.deleteLogged),
          ),
      ],
    );
  }
}
