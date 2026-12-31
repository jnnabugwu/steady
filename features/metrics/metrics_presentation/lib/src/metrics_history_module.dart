import 'package:daily_metrics_domain/daily_metrics_domain.dart';
import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:metrics_presentation/src/live_health.dart';
import 'package:metrics_presentation/src/metric_detail.dart';
import 'package:metrics_presentation/src/metric_format.dart';
import 'package:metrics_presentation/src/metrics_history_controller.dart';
import 'package:metrics_presentation/src/weekly_recap.dart';
import 'package:metrics_presentation/src/weight_detail.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

export 'package:metrics_presentation/src/metric_format.dart'
    show caloriesBurned, formatThousands;

/// The Week tab (#493): this week's stack, then what a usual day this week
/// looked like, the workouts, the stacks of the weeks before, and the way to
/// every day.
///
/// Composed by the app layer (CLAUDE.md §2: features don't import each
/// other): [scene], [workouts] and [weeksBefore] are other features'. The
/// numbers are this package's. No cards: everything stands on the ground of
/// the scene ([SteadyFlatSections]).
///
/// Knows nothing about routing (CLAUDE.md §5), and is built from
/// `shadcn_flutter` and `ui_kit` widgets only.
///
/// **Apple Health (iPhone only).** Steps, burned calories and calories
/// eaten (other apps' win over an imported day's, #138, and food logged in
/// Steady adds to either, #199) come from
/// [healthDayTotalsProvider], read live for the last [healthHistoryDays]
/// days and merged into the stored days in memory ([mergeLiveHealth]).
/// They're never written to the iCloud-synced store (App Store 5.1.3(ii)).
/// Where there's no Health (macOS), or Health fails, the stored days show
/// without them.
class MetricsHistoryModule extends ConsumerWidget {
  /// Creates the Week tab.
  const MetricsHistoryModule({
    required this.today,
    required this.scene,
    this.workouts,
    this.weeksBefore,
    this.onOpenRecap,
    this.onSeeEveryDay,
    this.onOpenCalculator,
    this.onOpenMetric,
    this.onOpenWeight,
    super.key,
  });

  /// Today, at local midnight: the app's today, so the week moves at
  /// midnight with everything else.
  final DateTime today;

  /// The top of the screen, title and gear included: checkin's
  /// `WeekLandscape`. Owns its own padding, the status bar's too.
  final Widget scene;

  /// The workout week view (#294), under the numbers: workouts'
  /// `WeekWorkoutsCard`. It may size to nothing, and **owns the space above
  /// it**.
  final Widget? workouts;

  /// The stacks of earlier weeks: checkin's `WeeksBefore`. It spans the
  /// screen, may size to nothing, and **owns the space above it**.
  final Widget? weeksBefore;

  /// "How last week went" tapped (#456), or `null` while there's no recap to
  /// open.
  final VoidCallback? onOpenRecap;

  /// "See every day" tapped, or `null` for no such row.
  final VoidCallback? onSeeEveryDay;

  /// "Calorie calculator", under Weight, tapped (#532), or `null` for no such
  /// row. The header's button opens it too; it's never on Today and never
  /// suggested.
  final VoidCallback? onOpenCalculator;

  /// A row was tapped (#345): open that metric's week, or `null` for rows
  /// that aren't buttons.
  final void Function(MetricKind metric)? onOpenMetric;

  /// The weight row was tapped (#351): open Weight on the current week.
  /// `null` leaves the row out (no Weight screen, as on the Mac).
  final VoidCallback? onOpenWeight;

  /// Keeps the words phone-width on a wide window.
  static const double maxWidth = 480;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Widget inset(Widget child) => Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: maxWidth),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: SteadyFlatSections.margin,
          ),
          child: child,
        ),
      ),
    );

    return Scaffold(
      child: SingleChildScrollView(
        key: const Key('weekScroll'),
        padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
        child: SteadyFlatSections(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              scene,
              const SizedBox(height: 12),
              if (onOpenRecap case final open?)
                inset(
                  SteadyRow(
                    key: const Key('weekRecapRow'),
                    label: 'How last week went',
                    onPressed: open,
                  ),
                ),
              inset(
                _Numbers(
                  today: today,
                  onOpenMetric: onOpenMetric,
                  onOpenWeight: onOpenWeight,
                  onOpenCalculator: onOpenCalculator,
                ),
              ),
              if (workouts case final view?) inset(view),
              ?weeksBefore,
              if (onSeeEveryDay case final open?) ...[
                const SizedBox(height: 16),
                inset(
                  SteadyRow(
                    key: const Key('weekEveryDay'),
                    label: 'See every day',
                    onPressed: open,
                    divider: false,
                  ),
                ),
              ],
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

/// The stored days with Apple Health's merged in, newest first, and the
/// weigh-ins to show with them.
({
  AsyncValue<List<DailyMetric>> stored,
  List<DailyMetric> days,
  _Weights? weights,
})
_watchDays(WidgetRef ref, DateTime today, {required bool withWeight}) {
  final stored = ref.watch(metricsHistoryControllerProvider);
  final window = healthHistoryWindow(today);
  // `.value` is `null` while loading and on error: the stored days show
  // without Health values rather than waiting on, or failing with, it.
  final health =
      ref.watch(healthDayTotalsProvider(window.start, window.end)).value ??
      const <DateTime, HealthDayTotals>{};
  // Weight shows once its unit is known; until the Health sheet has been
  // shown the unit read fails and there's no weight to show either.
  final unit = ref.watch(healthWeightUnitProvider).value;
  _Weights? weights;
  if (withWeight && unit != null) {
    final readings = weightReadings(health);
    weights = (
      readings: readings,
      byDay: {for (final r in readings) r.day: r.kg},
      unit: unit,
    );
  }
  return (
    stored: stored,
    days: mergeLiveHealth(stored.value ?? const [], health),
    weights: weights,
  );
}

/// "A usual day this week": a row per metric, averaged over the finished
/// days of this Friday–Thursday week (#457), then the latest weigh-in. On a
/// Friday, when no day has finished, a line says when they start.
class _Numbers extends ConsumerWidget {
  const _Numbers({
    required this.today,
    required this.onOpenMetric,
    required this.onOpenWeight,
    required this.onOpenCalculator,
  });

  final DateTime today;
  final void Function(MetricKind metric)? onOpenMetric;
  final VoidCallback? onOpenWeight;
  final VoidCallback? onOpenCalculator;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (:stored, :days, :weights) = _watchDays(
      ref,
      today,
      withWeight: onOpenWeight != null,
    );
    // A re-read (a sync, an import) keeps the rows under the bar
    // (docs/ux_practices.md, "Loading").
    return SteadyLoading(
      loading: stored.isLoading,
      label: 'Loading your week',
      skeleton: const _RowsSkeleton(),
      child: switch (stored) {
        AsyncError(:final error) => _ErrorState(
          message: error is Failure
              ? 'Something went wrong: ${error.message}'
              : 'Something went wrong',
          onRetry: () => ref.invalidate(metricsHistoryControllerProvider),
        ),
        AsyncValue(value: _?) => _rows(context, days, weights),
        _ => null,
      },
    );
  }

  Widget _rows(
    BuildContext context,
    List<DailyMetric> days,
    _Weights? weights,
  ) {
    final finished = finishedDaysThisWeek(today);
    final averages = [
      for (final metric in MetricKind.values)
        if (averageOver(metric, finished, days) case final average?)
          (metric, average),
    ];
    final weight = weights == null
        ? null
        : weightRowFigures(weights.readings, today);
    final note = days.isEmpty
        ? 'No days yet. Log a meal with + to get started.'
        : finished.isEmpty
        ? 'This week’s averages start tomorrow, once Friday is done.'
        : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (averages.isNotEmpty) ...[
          const SizedBox(height: 12),
          const SteadySectionTitle('A usual day this week'),
          Text(
            finishedDaysLabel(finished),
            key: const Key('weekAverageDays'),
            style: context.steadyType.body.copyWith(
              color: context.steadyColors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          for (final (i, (metric, average)) in averages.indexed)
            _average(
              context,
              metric,
              average,
              finished.length,
              divider:
                  weight != null ||
                  onOpenCalculator != null ||
                  i < averages.length - 1,
            ),
        ],
        if (weight != null)
          _WeightRow(
            today: today,
            figures: weight,
            unit: weights!.unit,
            divider: onOpenCalculator != null,
            onPressed: onOpenWeight!,
          ),
        if (onOpenCalculator case final open?)
          SteadyRow(
            key: const Key('weekCalculator'),
            label: 'Calorie calculator',
            detail: 'A rough range, never a target',
            onPressed: open,
            divider: false,
          ),
        if (note != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              note,
              key: const Key('weekNote'),
              style: context.steadyType.body,
            ),
          ),
      ],
    );
  }

  Widget _average(
    BuildContext context,
    MetricKind metric,
    MetricAverage average,
    int finished, {
    required bool divider,
  }) {
    final number = formatThousands(average.value);
    final value = metric == MetricKind.steps ? number : '$number cal';
    // Only the days that have the metric are averaged. Said when that's not
    // all of them.
    final coverage = average.days == finished
        ? null
        : averageCoverage(average.days);
    return SteadyRow(
      key: Key('historyTile_${metric.name}'),
      label: metric.title,
      detail: coverage,
      value: value,
      valueColor: metric.accent.colorIn(context.steadyColors),
      divider: divider,
      onPressed: onOpenMetric == null ? null : () => onOpenMetric!(metric),
      semanticsLabel:
          'Average ${metric.title.toLowerCase()}, $value, '
          '${averageCoverage(average.days)}',
    );
  }
}

/// "Friday to Tuesday, 5 days": which days the averages cover.
@visibleForTesting
String finishedDaysLabel(List<DateTime> days) => days.length == 1
    ? '${_fullWeekdays[days.single.weekday - 1]}, 1 day'
    : '${_fullWeekdays[days.first.weekday - 1]} to '
          '${_fullWeekdays[days.last.weekday - 1]}, ${days.length} days';

/// How many days an average covers: "avg of 3 days".
@visibleForTesting
String averageCoverage(int days) =>
    'avg of $days ${days == 1 ? 'day' : 'days'}';

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.only(top: 12),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(message, style: context.steadyType.body),
        SteadyLink('Retry', key: const Key('retryButton'), onPressed: onRetry),
      ],
    ),
  );
}

/// The title and three rows, while the days are first read.
class _RowsSkeleton extends StatelessWidget {
  const _RowsSkeleton();

  @override
  Widget build(BuildContext context) => const Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SizedBox(height: 18),
      SteadySkeleton.line(width: 190, height: 20),
      SizedBox(height: 12),
      SteadySkeleton.line(width: 150, height: 12),
      SizedBox(height: 24),
      SteadySkeleton.line(height: 14),
      SizedBox(height: 34),
      SteadySkeleton.line(height: 14),
      SizedBox(height: 34),
      SteadySkeleton.line(height: 14),
      SizedBox(height: 18),
    ],
  );
}

/// Weigh-ins from Apple Health and the unit to show them in.
typedef _Weights = ({
  List<WeightReading> readings,
  Map<DateTime, double> byDay,
  WeightUnit unit,
});

/// The latest weigh-in, its day and its change since last Friday's (or the
/// closest). Opens Weight. Neutral: no colour for up or down.
class _WeightRow extends StatelessWidget {
  const _WeightRow({
    required this.today,
    required this.figures,
    required this.unit,
    required this.divider,
    required this.onPressed,
  });

  final DateTime today;
  final WeightRowFigures figures;
  final WeightUnit unit;
  final bool divider;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final weight = formatWeight(figures.latest.kg, unit);
    final day = figures.latest.day;
    // A weekday alone would read as this week's.
    final weighed = day == today
        ? 'today'
        : day.isAfter(DateTime(today.year, today.month, today.day - 7))
        ? _fullWeekdays[day.weekday - 1]
        : formatShortDay(day);
    final change = switch (figures.change) {
      null => null,
      final c when formatWeightChange(c.deltaKg, unit).zero =>
        'Same as ${formatShortDay(c.since)}',
      final c =>
        '${formatWeightChange(c.deltaKg, unit).value} '
            '${formatWeightChange(c.deltaKg, unit).unit} '
            'since ${formatShortDay(c.since)}',
    };
    return SteadyRow(
      key: const Key('historyWeightRow'),
      label: 'Weight',
      detail: change ?? 'Weighed $weighed',
      value: '${weight.value} ${weight.unit}',
      divider: divider,
      onPressed: onPressed,
      semanticsLabel:
          'Weight, ${weight.value} ${weight.unit} '
          '${weighed == 'today' ? weighed : 'on $weighed'}'
          '${change == null ? '' : ', $change'}. Opens weight.',
    );
  }
}

/// Every day there is, newest first, with its numbers (#493): the Week tab's
/// "See every day".
///
/// The same days and the same live Health reads as [MetricsHistoryModule]. A
/// day with Health data but no stored row still shows.
class EveryDayModule extends ConsumerWidget {
  /// Creates the list.
  const EveryDayModule({
    required this.today,
    required this.onClosed,
    this.onOpenMetric,
    this.onOpenWeight,
    super.key,
  });

  /// The app's today, at local midnight.
  final DateTime today;

  /// Back was tapped.
  final VoidCallback onClosed;

  /// A number was tapped (#351): open that metric on the week holding the
  /// day, with it picked. `null` for numbers that aren't buttons.
  final void Function(MetricKind metric, DateTime day)? onOpenMetric;

  /// A day's weight was tapped: the same for Weight. `null` leaves weights
  /// out.
  final void Function(DateTime day)? onOpenWeight;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (:stored, :days, :weights) = _watchDays(
      ref,
      today,
      withWeight: onOpenWeight != null,
    );
    return Scaffold(
      headers: [
        AppBar(
          backgroundColor: context.steadyColors.bgScreen,
          title: const Text('Every day'),
          leading: [
            Semantics(
              label: 'Back',
              button: true,
              child: IconButton.ghost(
                key: const Key('everyDayBack'),
                icon: const Icon(LucideIcons.chevronLeft),
                onPressed: onClosed,
              ),
            ),
          ],
        ),
      ],
      child: SteadyLoading(
        loading: stored.isLoading,
        label: 'Loading your days',
        skeleton: const Padding(
          padding: EdgeInsets.symmetric(horizontal: SteadyFlatSections.margin),
          child: _RowsSkeleton(),
        ),
        child: switch (stored) {
          AsyncError(:final error) => Padding(
            padding: const EdgeInsets.all(SteadyFlatSections.margin),
            child: _ErrorState(
              message: error is Failure
                  ? 'Something went wrong: ${error.message}'
                  : 'Something went wrong',
              onRetry: () => ref.invalidate(metricsHistoryControllerProvider),
            ),
          ),
          AsyncValue(value: _?) when days.isEmpty => Padding(
            padding: const EdgeInsets.all(SteadyFlatSections.margin),
            child: Text(
              'No days yet. Log a meal with + to get started.',
              style: context.steadyType.body,
            ),
          ),
          AsyncValue(value: _?) => ListView.builder(
            padding: EdgeInsets.fromLTRB(
              SteadyFlatSections.margin,
              0,
              SteadyFlatSections.margin,
              MediaQuery.paddingOf(context).bottom + 16,
            ),
            itemCount: days.length + 1,
            itemBuilder: (context, i) => i == 0
                ? _DayHeader(weight: weights != null && onOpenWeight != null)
                : _DayRow(
                    day: days[i - 1],
                    onOpenMetric: onOpenMetric,
                    onOpenWeight: onOpenWeight,
                    weights: weights,
                  ),
          ),
          _ => null,
        },
      ),
    );
  }
}

/// The columns' names, once, above the days.
class _DayHeader extends StatelessWidget {
  const _DayHeader({required this.weight});

  final bool weight;

  @override
  Widget build(BuildContext context) {
    final style = context.steadyType.body.copyWith(
      fontSize: 13,
      color: context.steadyColors.textTertiary,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: context.steadyColors.borderSubtle),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.only(top: 4, bottom: 8),
        child: _dayCells(Text('Day', style: style), [
          for (final name in ['Eaten', 'Burned', 'Steps', if (weight) 'Weight'])
            Text(name, style: style, textAlign: TextAlign.end),
        ]),
      ),
    );
  }
}

Widget _dayCells(Widget day, List<Widget> values) => Row(
  spacing: 8,
  children: [
    SizedBox(width: 92, child: day),
    for (final value in values) Expanded(child: value),
  ],
);

class _DayRow extends StatelessWidget {
  const _DayRow({
    required this.day,
    this.onOpenMetric,
    this.onOpenWeight,
    this.weights,
  });

  final DailyMetric day;
  final void Function(MetricKind metric, DateTime day)? onOpenMetric;
  final void Function(DateTime day)? onOpenWeight;
  final _Weights? weights;

  @override
  Widget build(BuildContext context) {
    final colors = context.steadyColors;
    final date = DateTime(day.date.year, day.date.month, day.date.day);
    final kg = weights?.byDay[date];

    Widget cell(String? value, Color color, String spoken, VoidCallback? open) {
      final text = Text(
        value ?? '—',
        textAlign: TextAlign.end,
        maxLines: 1,
        style: context.steadyType.metricValue.copyWith(
          fontSize: 16,
          fontWeight: FontWeight.w500,
          color: value == null ? colors.textMuted : color,
        ),
      );
      return Semantics(
        button: value != null && open != null,
        label: value == null ? 'Nothing' : spoken,
        excludeSemantics: true,
        onTap: value == null ? null : open,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: value == null ? null : open,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Align(
              alignment: Alignment.centerRight,
              heightFactor: 1,
              child: FittedBox(fit: BoxFit.scaleDown, child: text),
            ),
          ),
        ),
      );
    }

    Widget metric(MetricKind kind, int? value) => cell(
      value == null ? null : formatThousands(value),
      kind.accent.colorIn(colors),
      '${value == null ? '' : formatThousands(value)} ${kind.title} on '
      '${formatShortDayWithWeekday(date)}. '
      'Opens ${kind.title} for that week.',
      onOpenMetric == null ? null : () => onOpenMetric!(kind, date),
    );

    final weight = kg == null ? null : formatWeight(kg, weights!.unit);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.borderSubtle)),
      ),
      child: _dayCells(
        Text(
          formatShortDayWithWeekday(date),
          style: context.steadyType.body.copyWith(color: colors.textPrimary),
        ),
        [
          metric(MetricKind.eaten, day.caloriesEaten),
          metric(MetricKind.burned, caloriesBurned(day)),
          metric(MetricKind.steps, day.steps),
          if (weights != null && onOpenWeight != null)
            cell(
              weight?.value,
              colors.textPrimary,
              '${weight?.value} ${weight?.unit} on '
              '${formatShortDayWithWeekday(date)}. '
              'Opens Weight for that week.',
              () => onOpenWeight!(date),
            ),
        ],
      ),
    );
  }
}

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _fullWeekdays = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];
const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// Formats [date] as e.g. "Aug 16", for the week label.
@visibleForTesting
String formatShortDay(DateTime date) =>
    '${_months[date.month - 1]} ${date.day}';

/// "Wed, Dec 9": a day on the Every day list. Dependency-free (no `intl`).
@visibleForTesting
String formatShortDayWithWeekday(DateTime date) =>
    '${_weekdays[date.weekday - 1]}, ${_months[date.month - 1]} ${date.day}';
