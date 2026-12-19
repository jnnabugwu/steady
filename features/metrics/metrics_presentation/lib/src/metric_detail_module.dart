import 'dart:math' as math;

import 'package:daily_metrics_domain/daily_metrics_domain.dart';
import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:metrics_presentation/src/live_health.dart';
import 'package:metrics_presentation/src/metric_detail.dart';
import 'package:metrics_presentation/src/metric_format.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// One metric over a week or a month (#345): a Week | Month switch, the
/// period with ‹ › to page back, the daily average (or one day, once its bar
/// is tapped), a bar chart with a dashed average line, then the highest,
/// lowest and total days. The week adds the week before's average; the
/// month, the last four weeks' averages.
///
/// No targets, no "over", no streaks: the average line is the only
/// reference (CLAUDE.md §11's guardrails). A day with no value is a stub
/// and is left out of every figure, never counted as 0.
///
/// Knows nothing about routing (CLAUDE.md §5): [onClosed] is the back
/// button, and the app decides what that does. [today] is the app's today
/// (checkin's `checkInTodayProvider`), so the screen moves at midnight with
/// the rest of the app and tests can pin it.
class MetricDetailModule extends ConsumerStatefulWidget {
  /// Creates the detail screen for [metric].
  const MetricDetailModule({
    required this.metric,
    required this.today,
    required this.onClosed,
    this.initialRange = MetricRange.week,
    super.key,
  });

  /// The metric to show.
  final MetricKind metric;

  /// Today, at local midnight: the last day of the newest period.
  final DateTime today;

  /// The back button was tapped.
  final VoidCallback onClosed;

  /// Week or month, when the screen opens.
  final MetricRange initialRange;

  @override
  ConsumerState<MetricDetailModule> createState() => _MetricDetailState();
}

class _MetricDetailState extends ConsumerState<MetricDetailModule> {
  late MetricRange _range = widget.initialRange;

  /// How many periods back from the newest, 0 being the newest.
  int _back = 0;

  /// The tapped bar's index into the period, or `null` for the average.
  int? _selected;

  /// Domain event: MetricRangeChosen.
  void _chooseRange(MetricRange range) => setState(() {
    _range = range;
    _back = 0;
    _selected = null;
  });

  /// Domain event: MetricPeriodPaged.
  void _page(int by) => setState(() {
    _back = math.max(0, _back + by);
    _selected = null;
  });

  /// Domain event: MetricDaySelected (or cleared, tapped again).
  void _select(int index) =>
      setState(() => _selected = _selected == index ? null : index);

  @override
  Widget build(BuildContext context) {
    final metric = widget.metric;
    final period = metricPeriod(_range, widget.today, back: _back);
    final window = metricReadWindow(_range, period);
    final rows = ref.watch(metricRowsProvider(window.start, window.end));
    // `.value` is null while loading and on error: stored days show without
    // Health rather than waiting on, or failing with, it (as the Week tab).
    final health =
        ref.watch(healthDayTotalsProvider(window.start, window.end)).value ??
        const <DateTime, HealthDayTotals>{};

    return Scaffold(
      headers: [
        AppBar(
          title: Text(metric.title),
          leading: [
            Semantics(
              label: 'Back',
              button: true,
              child: IconButton.ghost(
                key: const Key('metricDetailBack'),
                icon: const Icon(LucideIcons.chevronLeft),
                onPressed: widget.onClosed,
              ),
            ),
          ],
        ),
      ],
      child: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            _RangeSwitch(range: _range, onChanged: _chooseRange),
            const SizedBox(height: 14),
            _PeriodNav(
              label: periodLabel(period, widget.today),
              onEarlier: () => _page(1),
              onLater: _back == 0 ? null : () => _page(-1),
            ),
            const SizedBox(height: 10),
            SteadyLoading(
              loading: rows.isLoading,
              label: 'Loading ${metric.title.toLowerCase()}',
              skeleton: const _DetailSkeleton(),
              child: switch (rows) {
                AsyncValue(:final error?) => _ErrorCard(
                  message: error is Failure
                      ? "Couldn't load ${metric.title.toLowerCase()}: "
                            '${error.message}'
                      : "Couldn't load ${metric.title.toLowerCase()}.",
                  onRetry: () => ref.invalidate(
                    metricRowsProvider(window.start, window.end),
                  ),
                ),
                AsyncValue(:final value?) => _content(
                  period,
                  window,
                  _byDay(mergeLiveHealth(value, health)),
                ),
                _ => null,
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _content(
    MetricPeriod period,
    MetricPeriod window,
    Map<DateTime, DailyMetric> byDay,
  ) {
    final metric = widget.metric;
    final days = [for (final d in period.days) byDay[d]];
    final values = [for (final d in days) d?.let(metric.read)];
    final summary = summarizeMetric(values);
    final selected = _selected;
    final todayIndex = period.days.indexOf(widget.today);
    // The current Friday–Thursday week runs past today: those days are
    // drawn as empty slots, not as days with nothing logged.
    final futureFrom = period.days.indexWhere((d) => d.isAfter(widget.today));

    final (label, value, sub) = switch (selected) {
      null => (
        'Daily average',
        summary.average == null ? '—' : formatThousands(summary.average!),
        summary.daysWithValue == 0
            ? 'Nothing for these days yet'
            : _range == MetricRange.week
            ? 'Tap a day to see it'
            : '${summary.daysWithValue} of ${values.length} days have a value',
      ),
      final i => (
        longDay(period.days[i]),
        values[i] == null ? '—' : formatThousands(values[i]!),
        values[i] == null
            ? 'Nothing for this day'
            : metric == MetricKind.burned
            ? 'Active ${formatThousands(days[i]!.caloriesBurnedActive ?? 0)}'
                  ' · Resting '
                  '${formatThousands(days[i]!.caloriesBurnedBasal ?? 0)}'
            : i == todayIndex
            ? 'Today so far'
            : 'Tap again for the average',
      ),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Readout(
          label: label,
          value: value,
          unit: metric.unit,
          sub: sub,
          color: metric.accent.color,
        ),
        const SizedBox(height: 12),
        _MetricChart(
          key: Key('metricChart_${_range.name}'),
          metric: metric,
          range: _range,
          days: period.days,
          rows: days,
          values: values,
          average: summary.average,
          selected: selected,
          todayIndex: todayIndex,
          futureFrom: futureFrom < 0 ? values.length : futureFrom,
          onSelect: _select,
        ),
        if (summary.daysWithValue > 0) ...[
          const SizedBox(height: 16),
          _Stats(
            metric: metric,
            range: _range,
            days: period.days,
            values: values,
            summary: summary,
          ),
        ],
        const SizedBox(height: 12),
        if (_range == MetricRange.week)
          _WeekBefore(
            window: window,
            values: [
              for (final d in window.days.take(7)) byDay[d]?.let(metric.read),
            ],
          )
        else
          _WeekByWeek(
            weeks: weekByWeek(period.days, values),
            color: metric.accent.color,
          ),
        const SizedBox(height: 14),
        Text(
          switch (metric) {
            MetricKind.eaten =>
              'From Apple Health and food you log in Steady, or a Cal AI '
                  'import. Days with nothing logged are left out of the '
                  'average.',
            MetricKind.burned =>
              'From Apple Health. Bright: active energy. Faded: resting '
                  'energy.',
            MetricKind.steps => 'From Apple Health, read on this iPhone.',
          },
          style: SteadyType.body.copyWith(
            fontSize: 12,
            color: SteadyColors.textTertiary,
          ),
        ),
      ],
    );
  }
}

extension on DailyMetric {
  T let<T>(T Function(DailyMetric) f) => f(this);
}

Map<DateTime, DailyMetric> _byDay(List<DailyMetric> days) => {
  for (final d in days) DateTime(d.date.year, d.date.month, d.date.day): d,
};

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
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

/// "Sat, Dec 12".
@visibleForTesting
String longDay(DateTime d) =>
    '${_weekdays[d.weekday - 1]}, ${_months[d.month - 1]} ${d.day}';

/// "Dec 12".
String _shortDay(DateTime d) => '${_months[d.month - 1]} ${d.day}';

/// The period's label: "Dec 8 – 14", "Nov 29 – Dec 5", "Nov 15 – Dec 14",
/// with the year when it isn't [today]'s ("Dec 26 2025 – Jan 1 2026").
@visibleForTesting
String periodLabel(MetricPeriod period, DateTime today) {
  final s = period.start;
  final e = period.end;
  if (s.year != today.year || e.year != today.year) {
    return '${_shortDay(s)} ${s.year} – ${_shortDay(e)} ${e.year}';
  }
  if (s.month == e.month) return '${_shortDay(s)} – ${e.day}';
  return '${_shortDay(s)} – ${_shortDay(e)}';
}

/// The Week | Month switch.
class _RangeSwitch extends StatelessWidget {
  const _RangeSwitch({required this.range, required this.onChanged});

  final MetricRange range;
  final ValueChanged<MetricRange> onChanged;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: SteadyColors.bgChip,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: SteadyColors.borderSubtle),
      ),
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: Row(
          children: [
            for (final r in MetricRange.values)
              Expanded(
                child: SizedBox(
                  height: 38,
                  child: Semantics(
                    selected: r == range,
                    child: Button(
                      key: Key('metricRange_${r.name}'),
                      style: r == range
                          ? const ButtonStyle.secondary()
                                .withBackgroundColor(
                                  color: SteadyColors.glassControlBorder,
                                )
                                .withBorder(
                                  border: Border.all(
                                    color: const Color(0x00000000),
                                  ),
                                )
                          : const ButtonStyle.ghost(),
                      alignment: Alignment.center,
                      onPressed: () => onChanged(r),
                      child: Text(
                        r == MetricRange.week ? 'Week' : 'Month',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: r == range
                              ? SteadyColors.textPrimary
                              : SteadyColors.textTertiary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// ‹ the period ›.
class _PeriodNav extends StatelessWidget {
  const _PeriodNav({
    required this.label,
    required this.onEarlier,
    required this.onLater,
  });

  final String label;
  final VoidCallback onEarlier;
  final VoidCallback? onLater;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Semantics(
          label: 'Earlier',
          button: true,
          child: IconButton.ghost(
            key: const Key('metricEarlier'),
            icon: const Icon(LucideIcons.chevronLeft, size: 18),
            onPressed: onEarlier,
          ),
        ),
        Expanded(
          child: Text(
            label,
            key: const Key('metricPeriodLabel'),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: SteadyColors.textSecondary,
            ),
          ),
        ),
        Semantics(
          label: 'Later',
          button: true,
          enabled: onLater != null,
          child: IconButton.ghost(
            key: const Key('metricLater'),
            icon: const Icon(LucideIcons.chevronRight, size: 18),
            onPressed: onLater,
          ),
        ),
      ],
    );
  }
}

/// The figure above the chart: the average, or the tapped day.
class _Readout extends StatelessWidget {
  const _Readout({
    required this.label,
    required this.value,
    required this.unit,
    required this.sub,
    required this.color,
  });

  final String label;
  final String value;
  final String unit;
  final String sub;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      container: true,
      label: value == '—' ? '$label, $sub' : '$label, $value $unit. $sub',
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              key: const Key('metricReadoutLabel'),
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: SteadyColors.textTertiary,
              ),
            ),
            const SizedBox(height: 2),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  value,
                  key: const Key('metricReadoutValue'),
                  style: SteadyType.metricValue.copyWith(
                    fontSize: 36,
                    color: color,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  unit,
                  style: const TextStyle(
                    fontSize: 15,
                    color: SteadyColors.textTertiary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              sub,
              key: const Key('metricReadoutSub'),
              style: const TextStyle(
                fontSize: 13,
                color: SteadyColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The bars, one per day, with the dashed average line. Burned stacks
/// active energy (full colour) on resting energy (dimmed).
class _MetricChart extends StatelessWidget {
  const _MetricChart({
    required this.metric,
    required this.range,
    required this.days,
    required this.rows,
    required this.values,
    required this.average,
    required this.selected,
    required this.todayIndex,
    required this.futureFrom,
    required this.onSelect,
    super.key,
  });

  static const double height = 150;

  final MetricKind metric;
  final MetricRange range;
  final List<DateTime> days;
  final List<DailyMetric?> rows;
  final List<int?> values;
  final int? average;
  final int? selected;
  final int todayIndex;

  /// The first day after today; from here on, no bar.
  final int futureFrom;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final color = metric.accent.color;
    final dimmed = metric.accent.dimmedColor;
    final peak = values.fold<int>(0, (p, v) => v == null ? p : math.max(p, v));
    final top = peak == 0 ? 1.0 : peak * 1.1;
    double px(num v) => math.max(2, height * v / top);
    final week = range == MetricRange.week;
    final radius = week ? 8.0 : 3.0;
    final gap = week ? 10.0 : 3.0;

    Widget bar(int i) {
      if (i >= futureFrom) {
        return Expanded(
          child: Container(
            key: Key('metricBar_$i'),
            height: 6,
            decoration: BoxDecoration(
              border: Border.all(color: SteadyColors.glassControlBorder),
              borderRadius: BorderRadius.circular(radius / 2),
            ),
          ),
        );
      }
      final v = values[i];
      final amount = v == null
          ? 'nothing'
          : '${formatThousands(v)} ${metric.unit}';
      final faded = selected != null && selected != i;
      final Widget body;
      if (v == null) {
        body = Container(
          height: 6,
          decoration: BoxDecoration(
            color: SteadyColors.glassControlBorder,
            borderRadius: BorderRadius.circular(radius / 2),
          ),
        );
      } else if (metric == MetricKind.burned) {
        final rest = rows[i]?.caloriesBurnedBasal ?? 0;
        body = Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: px(v - rest),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(radius),
                ),
              ),
            ),
            Container(
              height: px(rest),
              decoration: BoxDecoration(
                color: dimmed,
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(math.min(radius, 4)),
                ),
              ),
            ),
          ],
        );
      } else {
        body = Container(
          height: px(v),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(radius),
              bottom: Radius.circular(math.min(radius, 4)),
            ),
          ),
        );
      }
      return Expanded(
        child: Semantics(
          button: true,
          selected: selected == i,
          label: '${longDay(days[i])}, $amount',
          onTap: () => onSelect(i),
          child: GestureDetector(
            key: Key('metricBar_$i'),
            behavior: HitTestBehavior.opaque,
            onTap: () => onSelect(i),
            child: AnimatedOpacity(
              opacity: faded ? 0.35 : 1,
              duration: const Duration(milliseconds: 150),
              child: SizedBox(
                height: height,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [body],
                ),
              ),
            ),
          ),
        ),
      );
    }

    final avg = average;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: height + 1,
          decoration: const BoxDecoration(
            border: Border(
              bottom: BorderSide(color: SteadyColors.glassControlBorder),
            ),
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var i = 0; i < values.length; i++) ...[
                    if (i > 0) SizedBox(width: gap),
                    bar(i),
                  ],
                ],
              ),
              if (avg != null) ...[
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: height * avg / top,
                  child: IgnorePointer(
                    child: CustomPaint(
                      size: const Size.fromHeight(1.5),
                      painter: _DashedLine(color.withValues(alpha: 0.6)),
                    ),
                  ),
                ),
                Positioned(
                  right: 0,
                  bottom: height * avg / top + 4,
                  child: IgnorePointer(
                    child: ExcludeSemantics(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: SteadyColors.bgScreen,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1,
                          ),
                          child: Text(
                            'avg ${formatThousands(avg)}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: color,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 8),
        ExcludeSemantics(
          child: week
              ? Row(
                  children: [
                    for (var i = 0; i < days.length; i++) ...[
                      if (i > 0) SizedBox(width: gap),
                      Expanded(
                        child: Text(
                          '${_weekdays[days[i].weekday - 1][0]}\n'
                          '${days[i].day}',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            height: 1.25,
                            color: i == todayIndex
                                ? SteadyColors.accentTeal
                                : SteadyColors.textTertiary,
                          ),
                        ),
                      ),
                    ],
                  ],
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (final i in [0, 7, 14, 21, days.length - 1])
                      Text(
                        _shortDay(days[i]),
                        style: const TextStyle(
                          fontSize: 12,
                          color: SteadyColors.textTertiary,
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _DashedLine extends CustomPainter {
  _DashedLine(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5;
    for (var x = 0.0; x < size.width; x += 8) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(math.min(x + 4, size.width), 0),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_DashedLine old) => old.color != color;
}

/// Highest, Lowest and Total.
class _Stats extends StatelessWidget {
  const _Stats({
    required this.metric,
    required this.range,
    required this.days,
    required this.values,
    required this.summary,
  });

  final MetricKind metric;
  final MetricRange range;
  final List<DateTime> days;
  final List<int?> values;
  final MetricSummary summary;

  @override
  Widget build(BuildContext context) {
    String when(int i) => range == MetricRange.week
        ? _weekdays[days[i].weekday - 1]
        : _shortDay(days[i]);
    final hi = summary.highest!;
    final lo = summary.lowest!;
    return Row(
      spacing: 8,
      children: [
        _stat('Highest', formatThousands(values[hi]!), when(hi)),
        _stat('Lowest', formatThousands(values[lo]!), when(lo)),
        _stat('Total', formatThousands(summary.total), metric.unit),
      ],
    );
  }

  Widget _stat(String label, String value, String sub) => Expanded(
    child: Semantics(
      container: true,
      label: '$label, $value, $sub',
      child: ExcludeSemantics(
        child: GlassCard(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 3,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  color: SteadyColors.textTertiary,
                ),
              ),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.fade,
                softWrap: false,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: SteadyColors.textPrimary,
                ),
              ),
              Text(
                sub,
                style: const TextStyle(
                  fontSize: 12,
                  color: SteadyColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// The week view's "Week before" row.
class _WeekBefore extends StatelessWidget {
  const _WeekBefore({required this.window, required this.values});

  final MetricPeriod window;

  /// The week before's seven values, oldest first.
  final List<int?> values;

  @override
  Widget build(BuildContext context) {
    final average = summarizeMetric(values).average;
    final start = window.days.first;
    final end = window.days[6];
    final range = start.month == end.month
        ? '${_shortDay(start)} – ${end.day}'
        : '${_shortDay(start)} – ${_shortDay(end)}';
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Week before · $range',
              style: const TextStyle(
                fontSize: 14,
                color: SteadyColors.textSecondary,
              ),
            ),
          ),
          Text(
            average == null ? '—' : '${formatThousands(average)} a day',
            key: const Key('metricWeekBefore'),
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: SteadyColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

/// The month view's last four weeks, newest first.
class _WeekByWeek extends StatelessWidget {
  const _WeekByWeek({required this.weeks, required this.color});

  final List<({DateTime start, DateTime end, int? average})> weeks;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final top = weeks.fold<int>(
      0,
      (p, w) => w.average == null ? p : math.max(p, w.average!),
    );
    return GlassCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          Text(
            'Week by week · daily average'.toUpperCase(),
            style: SteadyType.eyebrow,
          ),
          for (final w in weeks)
            Row(
              children: [
                SizedBox(
                  width: 92,
                  child: Text(
                    w.start.month == w.end.month
                        ? '${_shortDay(w.start)} – ${w.end.day}'
                        : '${_shortDay(w.start)} – ${_shortDay(w.end)}',
                    style: const TextStyle(
                      fontSize: 13,
                      color: SteadyColors.textSecondary,
                    ),
                  ),
                ),
                Expanded(
                  child: ExcludeSemantics(
                    child: Container(
                      height: 8,
                      alignment: Alignment.centerLeft,
                      decoration: BoxDecoration(
                        color: SteadyColors.glassControlFill,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: FractionallySizedBox(
                        widthFactor: w.average == null || top == 0
                            ? 0
                            : w.average! / top,
                        child: Container(
                          decoration: BoxDecoration(
                            color: color,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  width: 60,
                  child: Text(
                    w.average == null ? '—' : formatThousands(w.average!),
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: SteadyColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          Text(message, style: SteadyType.body),
          SizedBox(
            height: 44,
            child: Button(
              key: const Key('metricDetailRetry'),
              style: const ButtonStyle.secondary(),
              alignment: Alignment.center,
              onPressed: onRetry,
              child: const Text('Retry'),
            ),
          ),
        ],
      ),
    );
  }
}

/// The readout, the chart and the figures' shapes, on a first read.
class _DetailSkeleton extends StatelessWidget {
  const _DetailSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Column(
      key: Key('metricDetailSkeleton'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SteadySkeleton.line(width: 90),
        SizedBox(height: 8),
        SteadySkeleton.line(width: 150, height: 30),
        SizedBox(height: 14),
        SteadySkeleton.box(height: _MetricChart.height),
        SizedBox(height: 16),
        Row(
          spacing: 8,
          children: [
            Expanded(child: SteadySkeleton.box(height: 70)),
            Expanded(child: SteadySkeleton.box(height: 70)),
            Expanded(child: SteadySkeleton.box(height: 70)),
          ],
        ),
      ],
    );
  }
}
