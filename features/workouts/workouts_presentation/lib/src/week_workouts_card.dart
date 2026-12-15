import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';
import 'package:workouts_domain/workouts_domain.dart' show workoutTypeName;
import 'package:workouts_presentation/src/providers.dart';
import 'package:workouts_presentation/src/workout_count.dart';
import 'package:workouts_presentation/src/workout_format.dart';
import 'package:workouts_presentation/src/workout_marks.dart';
import 'package:workouts_presentation/src/workout_week_state.dart';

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
            style: SteadyType.body,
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
    final done = state.hasPlan
        ? state.week.items.fold<int>(0, (s, i) => s + i.count) +
              state.week.other.length
        : workouts.length;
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
                  style: SteadyType.eyebrow,
                ),
              ),
              if (onEditPlan != null)
                GestureDetector(
                  key: const Key('weekWorkoutsEditPlan'),
                  behavior: HitTestBehavior.opaque,
                  onTap: onEditPlan,
                  child: const Padding(
                    padding: EdgeInsets.only(left: 12, bottom: 8),
                    child: Text(
                      'Edit plan',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: SteadyColors.accentTealHover,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          Text(
            '$done so far',
            key: const Key('weekWorkoutsHeadline'),
            style: SteadyType.cardTitle,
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
                        style: SteadyType.body.copyWith(
                          fontSize: 13,
                          fontWeight: d == state.day
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: d == state.day
                              ? SteadyColors.accentTealHover
                              : SteadyColors.textTertiary,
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
                    mark: item.recorded.any((w) => _sameDay(w.start, d))
                        ? WorkoutMark.recorded
                        : item.saidYes.any((a) => _sameDay(a.date, d))
                        ? WorkoutMark.saidYes
                        : WorkoutMark.empty,
                    count:
                        item.recorded
                            .where((w) => _sameDay(w.start, d))
                            .length +
                        item.saidYes.where((a) => _sameDay(a.date, d)).length,
                    planned: item.item.plannedOn(d.weekday),
                  ),
              ],
            ),
          if (others.isNotEmpty || !state.hasPlan)
            _GridRow(
              key: const Key('weekWorkoutsRow_other'),
              label: state.hasPlan ? 'Other' : 'Workouts',
              many: isManyWorkouts((state.hasPlan ? others : workouts).length)
                  ? (state.hasPlan ? others : workouts).length
                  : null,
              semantics: state.hasPlan
                  ? 'Other: ${others.length} this week'
                  : '${workouts.length} this week',
              cells: [
                for (final d in days)
                  WorkoutCell(
                    mark:
                        (state.hasPlan ? others : workouts).any(
                          (w) => _sameDay(w.start, d),
                        )
                        ? WorkoutMark.recorded
                        : WorkoutMark.empty,
                    count: (state.hasPlan ? others : workouts)
                        .where((w) => _sameDay(w.start, d))
                        .length,
                  ),
              ],
            ),
          const SizedBox(height: 12),
          const Wrap(
            spacing: 16,
            runSpacing: 8,
            children: [
              _LegendEntry(mark: WorkoutMark.recorded, label: 'Apple Health'),
              _LegendEntry(mark: WorkoutMark.saidYes, label: 'You said yes'),
              _LegendEntry(mark: WorkoutMark.empty, label: 'Planned day'),
            ],
          ),
          const SizedBox(height: 14),
          const DecoratedBox(
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: SteadyColors.borderSubtleStrong),
              ),
            ),
            child: SizedBox(height: 1),
          ),
          const SizedBox(height: 12),
          Text(
            workouts.isEmpty
                ? 'Nothing recorded in Apple Health yet this week.'
                : '${workouts.length} recorded · '
                      '${formatWorkoutDuration(totalSeconds)}'
                      '$energyText',
            key: const Key('weekWorkoutsTotals'),
            style: SteadyType.body.copyWith(fontSize: 14),
          ),
          for (final w in workouts.reversed) ...[
            const SizedBox(height: 10),
            _WorkoutLine(workout: w),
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
                          style: SteadyType.body.copyWith(
                            fontSize: 15,
                            color: SteadyColors.textPrimary,
                          ),
                        ),
                      ),
                      if (many case final n?)
                        Text(
                          workoutManyLabel(n),
                          key: const Key('weekWorkoutsMany'),
                          style: SteadyType.body.copyWith(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: SteadyColors.accentTealHover,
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
          WorkoutMark.empty => const CustomPaint(
            painter: DashedOutlinePainter(
              color: SteadyColors.workoutDimmed,
              radius: 7,
            ),
            child: SizedBox(width: 26, height: 14),
          ),
          _ => WorkoutStone(mark: mark),
        },
        Text(label, style: SteadyType.body.copyWith(fontSize: 14)),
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
          style: SteadyType.body.copyWith(
            fontWeight: FontWeight.w600,
            color: SteadyColors.textPrimary,
          ),
        ),
        Text(
          parts.join(' · '),
          style: SteadyType.body.copyWith(
            fontSize: 13,
            color: SteadyColors.textTertiary,
          ),
        ),
      ],
    );
  }
}
