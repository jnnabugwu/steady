import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';
import 'package:workouts_domain/workouts_domain.dart';
import 'package:workouts_presentation/src/providers.dart';
import 'package:workouts_presentation/src/workout_copy.dart';
import 'package:workouts_presentation/src/workout_count.dart';
import 'package:workouts_presentation/src/workout_format.dart';
import 'package:workouts_presentation/src/workout_marks.dart';
import 'package:workouts_presentation/src/workout_week_state.dart';
import 'package:workouts_presentation/src/workouts_controller.dart';

/// Today's "This week's workouts" card (#294): a row per plan item with its
/// stones (solid: Health recorded it, dashed: the person said yes, dim: not
/// yet) and "N of M", whatever else Health recorded today as chips, and the
/// one question the card ever asks.
///
/// **Shows only when there's something to show:** a plan, or a workout
/// recorded this week (Friday to Thursday). With neither it takes no space,
/// as it does where the workout week isn't bound (the Mac) and when the plan
/// can't be read; the invite to set a plan up is another card's
/// (`#292`). Never a streak, a score or a "behind": an empty day is dim,
/// not red.
///
/// **The question.** For an item planned for today with nothing recorded
/// and no "yes": "Did you get X in today? Apple Health doesn't have it."
/// Yes keeps the person's answer on the phone (`answerYes`, never written to
/// Health); Not today drops the question for the day. One answer and it's
/// gone. One question at a time.
///
/// Knows no routes: [onOpenPlan] is the "Plan" link, or `null` for none.
/// [onAnswered] hears each answer to the question (the app records the
/// usage event), after a Yes is saved or on Not today.
class TodayWorkoutsCard extends ConsumerWidget {
  /// Creates the card for [day].
  const TodayWorkoutsCard({
    required this.day,
    this.onOpenPlan,
    this.onAnswered,
    super.key,
  });

  /// The day shown, normalised to local midnight.
  final DateTime day;

  /// Called when "Plan" is tapped, or `null` for no link.
  final void Function()? onOpenPlan;

  /// The question was answered: `yes` for a saved Yes, `false` for Not
  /// today. Never which workout.
  final void Function({required bool yes})? onAnswered;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(workoutsSupportAvailableProvider)) {
      return const SizedBox.shrink();
    }
    final today = DateTime(day.year, day.month, day.day);
    final state = ref.watch(workoutWeekStateProvider(today));
    final value = state.value;
    // An unreadable plan never spoils Today.
    if (state.hasError && value == null) return const SizedBox.shrink();
    if (value != null && !value.hasAnything) return const SizedBox.shrink();
    return SteadyLoading(
      loading: state.isLoading,
      label: "Loading this week's workouts",
      skeleton: const SteadySkeleton.card(
        padding: EdgeInsets.fromLTRB(18, 16, 18, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SteadySkeleton.line(width: 140, height: 10),
            SizedBox(height: 10),
            SteadySkeleton.line(width: 120, height: 18),
            SizedBox(height: 16),
            SteadySkeleton.line(height: 14),
            SizedBox(height: 14),
            SteadySkeleton.line(height: 14),
          ],
        ),
      ),
      child: value == null
          ? null
          : _Card(state: value, onOpenPlan: onOpenPlan, onAnswered: onAnswered),
    );
  }
}

class _Card extends ConsumerWidget {
  const _Card({
    required this.state,
    required this.onOpenPlan,
    required this.onAnswered,
  });

  final WorkoutWeekState state;
  final void Function()? onOpenPlan;
  final void Function({required bool yes})? onAnswered;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final window = state.week.window;
    final dismissed = ref.watch(
      workoutQuestionDismissalsProvider.select((m) => m[state.day] ?? {}),
    );
    final question = state.questionItem(dismissed);
    final extras = state.otherToday;
    final loggedToday = [
      for (final w in state.week.otherLogged)
        if (w.date == state.day) w,
    ];
    return GlassCard(
      key: const Key('todayWorkoutsCard'),
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  'This week · ${formatShortDate(window.first)} – '
                          '${formatShortDate(window.last)}'
                      .toUpperCase(),
                  style: context.steadyType.eyebrow,
                ),
              ),
              if (onOpenPlan != null)
                GestureDetector(
                  key: const Key('todayWorkoutsPlanLink'),
                  behavior: HitTestBehavior.opaque,
                  onTap: onOpenPlan,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 12, bottom: 8),
                    child: Text(
                      'Plan',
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
          Text('Workouts', style: context.steadyType.cardTitle),
          if (state.hasPlan)
            for (final item in state.week.items) ...[
              const SizedBox(height: 16),
              _ItemRow(item: item, state: state),
            ]
          else ...[
            const SizedBox(height: 10),
            Text(
              _noPlanLine(
                recorded: state.workouts.length,
                logged: state.week.allLogged.length,
              ),
              key: const Key('todayWorkoutsNoPlan'),
              style: context.steadyType.body,
            ),
          ],
          if (question != null) ...[
            const SizedBox(height: 16),
            _Question(
              key: ValueKey('workoutQuestion_${question.item.id}'),
              item: question.item,
              day: state.day,
              onAnswered: onAnswered,
            ),
          ],
          if (extras.isNotEmpty || loggedToday.isNotEmpty) ...[
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final w in extras) _AlsoChip(workout: w),
                for (final w in loggedToday) _LoggedChip(workout: w),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// "2 workouts this week, from Apple Health.", "2 workouts this week." for
/// ones logged by hand, or "3 workouts this week, 1 from Apple Health." for
/// both. Never a streak or a shortfall.
String _noPlanLine({required int recorded, required int logged}) {
  final count = recorded + logged;
  final noun = count == 1 ? 'workout' : 'workouts';
  if (logged == 0) return '$count $noun this week, from Apple Health.';
  if (recorded == 0) return WorkoutCopy.noPlanLine(count);
  return '$count $noun this week, $recorded from Apple Health.';
}

class _ItemRow extends StatelessWidget {
  const _ItemRow({required this.item, required this.state});

  final PlanItemWeek item;
  final WorkoutWeekState state;

  @override
  Widget build(BuildContext context) {
    final plan = item.item;
    final recorded = item.recorded.length;
    // A workout logged by hand is the person's word, like a "yes": a dashed
    // stone, since Health has nothing for it.
    final yes = item.saidYes.length + item.logged.length;
    final many = isManyWorkouts(item.count);
    final stones = item.count > plan.timesPerWeek
        ? item.count
        : plan.timesPerWeek;
    final doneToday = state.doneOn(item, state.day);
    final notes = [
      if (item.saidYes.isNotEmpty) '${item.saidYes.length} you said yes to',
      if (item.logged.isNotEmpty) '${item.logged.length} you logged',
      if (!doneToday && plan.plannedOn(state.day.weekday)) 'planned for today',
    ];
    final summary =
        workoutCountSummary(item) +
        (notes.isEmpty ? '' : ' · ${notes.join(' · ')}');
    return Semantics(
      container: true,
      label:
          workoutCountSemantics(item) +
          (item.saidYes.isNotEmpty
              ? ', ${item.saidYes.length} you said yes to'
              : '') +
          (item.logged.isNotEmpty ? ', ${item.logged.length} you logged' : ''),
      child: ExcludeSemantics(
        child: Row(
          key: Key('workoutRow_${plan.id}'),
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    plan.name,
                    style: context.steadyType.body.copyWith(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: context.steadyColors.textPrimary,
                    ),
                  ),
                  Text(
                    summary,
                    style: context.steadyType.body.copyWith(
                      fontSize: 13,
                      color: context.steadyColors.textTertiary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            if (many)
              Column(
                key: Key('workoutMany_${plan.id}'),
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    workoutManyLabel(item.count),
                    style: context.steadyType.metricValue.copyWith(
                      fontSize: 28,
                      color: context.steadyColors.accentTealHover,
                    ),
                  ),
                  Text(
                    'this week',
                    style: context.steadyType.body.copyWith(
                      fontSize: 11,
                      color: context.steadyColors.textTertiary,
                    ),
                  ),
                ],
              )
            else
              Wrap(
                spacing: 6,
                runSpacing: 6,
                alignment: WrapAlignment.end,
                children: [
                  for (var i = 0; i < stones; i++)
                    WorkoutStone(
                      seed: i,
                      mark: i < recorded
                          ? WorkoutMark.recorded
                          : i < recorded + yes
                          ? WorkoutMark.saidYes
                          : WorkoutMark.empty,
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _AlsoChip extends StatelessWidget {
  const _AlsoChip({required this.workout});

  final HealthWorkout workout;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.steadyColors.bgChip,
        borderRadius: BorderRadius.circular(SteadyRadii.pill),
        border: Border.all(color: context.steadyColors.borderSubtleStrong),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: context.steadyColors.workout,
                shape: BoxShape.circle,
              ),
              child: const SizedBox(
                width: steadyDotSize,
                height: steadyDotSize,
              ),
            ),
            Flexible(
              child: Text(
                'Also today: ${workoutTypeName(workout.activityType)} · '
                '${formatWorkoutDuration(workout.durationSeconds)}',
                style: context.steadyType.body.copyWith(fontSize: 14),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A workout the person logged today that counts toward no plan item
/// (#341): "Logged today: Swim · 30 min", a dashed dot like the stones.
class _LoggedChip extends StatelessWidget {
  const _LoggedChip({required this.workout});

  final LoggedWorkout workout;

  @override
  Widget build(BuildContext context) {
    final minutes = workout.minutes;
    return DecoratedBox(
      key: Key('todayLogged_${workout.id}'),
      decoration: BoxDecoration(
        color: context.steadyColors.bgChip,
        borderRadius: BorderRadius.circular(SteadyRadii.pill),
        border: Border.all(color: context.steadyColors.borderSubtleStrong),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            CustomPaint(
              painter: DashedOutlinePainter(
                color: context.steadyColors.workoutDimmed,
                radius: SteadyRadii.pill,
              ),
              child: const SizedBox(
                width: steadyDotSize,
                height: steadyDotSize,
              ),
            ),
            Flexible(
              child: Text(
                'Logged today: ${workout.name}'
                '${minutes == null ? '' : ' · $minutes min'}',
                style: context.steadyType.body.copyWith(fontSize: 14),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Did you get X in today? Apple Health doesn't have it." with Yes and Not
/// today. Either answer takes the question away.
class _Question extends ConsumerStatefulWidget {
  const _Question({
    required this.item,
    required this.day,
    required this.onAnswered,
    super.key,
  });

  final PlanItem item;
  final DateTime day;
  final void Function({required bool yes})? onAnswered;

  @override
  ConsumerState<_Question> createState() => _QuestionState();
}

class _QuestionState extends ConsumerState<_Question> {
  bool _saving = false;
  String? _error;

  Future<void> _yes() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final result = await ref
        .read(workoutsControllerProvider.notifier)
        .answerYes(widget.day, widget.item.id);
    if (result is Ok<WorkoutsData>) widget.onAnswered?.call(yes: true);
    if (!mounted) return;
    setState(() {
      _saving = false;
      if (result is Err<WorkoutsData>) {
        _error = "Couldn't save that. Try again.";
      }
    });
  }

  void _notToday() {
    ref
        .read(workoutQuestionDismissalsProvider.notifier)
        .answerNotToday(widget.day, widget.item.id);
    widget.onAnswered?.call(yes: false);
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.item.name;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.steadyColors.glassFill,
        borderRadius: BorderRadius.circular(SteadyRadii.option),
        border: Border.all(color: context.steadyColors.glassControlBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              "Did you get $name in today? Apple Health doesn't have it.",
              style: context.steadyType.body.copyWith(
                color: context.steadyColors.textPrimary,
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 6),
              Text(
                _error!,
                key: const Key('workoutQuestionError'),
                style: context.steadyType.body.copyWith(fontSize: 13),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              spacing: 8,
              children: [
                Expanded(
                  child: SizedBox(
                    height: 44,
                    child: PrimaryButton(
                      key: const Key('workoutQuestionYes'),
                      onPressed: _saving ? null : _yes,
                      alignment: Alignment.center,
                      child: const Text('Yes'),
                    ),
                  ),
                ),
                Expanded(
                  child: SizedBox(
                    height: 44,
                    child: Button(
                      key: const Key('workoutQuestionNotToday'),
                      style: const ButtonStyle.secondary()
                          .withBackgroundColor(
                            color: context.steadyColors.glassControlFill,
                            hoverColor: context.steadyColors.glassControlBorder,
                          )
                          .withBorder(
                            border: Border.all(
                              color: context.steadyColors.glassControlBorder,
                            ),
                          ),
                      alignment: Alignment.center,
                      onPressed: _saving ? null : _notToday,
                      child: const Text('Not today'),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
