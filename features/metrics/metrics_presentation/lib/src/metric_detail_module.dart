import 'dart:math' as math;

import 'package:daily_metrics_domain/daily_metrics_domain.dart';
import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:metrics_presentation/src/live_health.dart';
import 'package:metrics_presentation/src/metric_detail.dart';
import 'package:metrics_presentation/src/metric_detail_parts.dart';
import 'package:metrics_presentation/src/metric_format.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

export 'package:metrics_presentation/src/metric_detail_parts.dart'
    show longDay, periodLabel;

/// One metric over a week, a month, a year or all time (#345, #529): the
/// switch, the period with ‹ › to page back, the daily average (or
/// one day, once its bar is tapped), a bar chart with a dashed average line,
/// then the highest,
/// lowest and total days. The week adds the week before's average; the
/// month, the last four weeks' averages.
///
/// A year has a bar a month and all time a bar a month, or a year once
/// there are over two of them. Each bar is that month's or year's daily
/// average ([metricBuckets]), listed again underneath.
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
    this.initialRange = DetailRange.week,
    this.initialDay,
    this.pickInitialDay = true,
    super.key,
  });

  /// The metric to show.
  final MetricKind metric;

  /// Today, at local midnight: the last day of the newest period.
  final DateTime today;

  /// The back button was tapped.
  final VoidCallback onClosed;

  /// What it shows when the screen opens.
  final DetailRange initialRange;

  /// A day to open on (#351): the period holding it shows, with its bar
  /// picked. A day after [today] is ignored, and `null` opens on the
  /// current period with nothing picked.
  final DateTime? initialDay;

  /// Whether [initialDay]'s bar is picked. `false` opens its period on the
  /// average instead (the weekly recap's tiles, #455).
  final bool pickInitialDay;

  @override
  ConsumerState<MetricDetailModule> createState() => _MetricDetailState();
}

class _MetricDetailState extends ConsumerState<MetricDetailModule> {
  late DetailRange _range = widget.initialRange;

  /// How many periods back from the newest, 0 being the newest.
  int _back = 0;

  /// The tapped bar's index into the period, or `null` for the average.
  int? _selected;

  @override
  void initState() {
    super.initState();
    final day = widget.initialDay;
    final range = _range.days;
    if (day == null || range == null) return;
    final midnight = DateTime(day.year, day.month, day.day);
    if (midnight.isAfter(widget.today)) return;
    _back = metricPeriodsBack(range, widget.today, midnight);
    if (!widget.pickInitialDay) return;
    final index = metricPeriod(
      range,
      widget.today,
      back: _back,
    ).days.indexOf(midnight);
    _selected = index < 0 ? null : index;
  }

  /// Domain event: MetricRangeChosen.
  void _chooseRange(DetailRange range) => setState(() {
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
    final days = _range.days;
    final body = days == null ? _long() : _byDate(days);

    return SteadyFlatSections(
      child: Scaffold(
        headers: [
          AppBar(
            backgroundColor: context.steadyColors.bgScreen,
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
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            children: [
              RangeSwitch(range: _range, onChanged: _chooseRange),
              const SizedBox(height: 14),
              ...body,
            ],
          ),
        ),
      ),
    );
  }

  /// The week and month views, a bar a day.
  List<Widget> _byDate(MetricRange range) {
    final period = metricPeriod(range, widget.today, back: _back);
    final window = metricReadWindow(range, period);
    final provider = metricRowsProvider(window.start, window.end);
    final rows = ref.watch(provider);
    // `.value` is null while loading and on error: stored days show without
    // Health rather than waiting on, or failing with, it (as the Week tab).
    final health =
        ref.watch(healthDayTotalsProvider(window.start, window.end)).value ??
        const <DateTime, HealthDayTotals>{};
    return [
      PeriodNav(
        label: periodLabel(period, widget.today),
        onEarlier: () => _page(1),
        onLater: _back == 0 ? null : () => _page(-1),
      ),
      const SizedBox(height: 10),
      _loaded(
        loading: rows.isLoading,
        error: rows.error,
        retry: () => ref.invalidate(provider),
        child: switch (rows.value) {
          final value? => _content(
            range,
            period,
            window,
            _byDay(mergeLiveHealth(value, health)),
          ),
          null => null,
        },
      ),
    ];
  }

  /// The year and all-time views, a bar a month or a year. These wait for
  /// Health and say when it fails: an average over part of the days would
  /// look like a real one. Today is left out: it isn't over, so its part of
  /// a day would pull an average down (#531).
  List<Widget> _long() {
    final metric = widget.metric;
    final today = widget.today;
    final year = _range == DetailRange.year
        ? metricYear(today, back: _back)
        : null;
    final end = year?.end ?? today;
    final storedProvider = metricRowsProvider(
      year?.start ?? DateTime(2000),
      end,
    );
    final healthProvider = healthHistoryProvider(
      metric.history,
      year?.start,
      end,
    );
    final stored = ref.watch(storedProvider);
    final health = ref.watch(healthProvider);
    final withToday = switch ((stored.value, health.value)) {
      (final stored?, final health?) => [
        for (final d in mergeLiveHealth(stored, health).reversed)
          if (metric.read(d) != null) d,
      ],
      _ => null,
    };
    final rows = withToday?.where((d) => d.date != today).toList();
    final todayLeftOut = withToday?.length != rows?.length;
    final start = year?.start ?? rows?.firstOrNull?.date ?? today;
    return [
      if (year != null)
        PeriodNav(
          label: '${_monthYear(year.start)} – ${_monthYear(year.end)}',
          onEarlier: () => _page(1),
          onLater: _back == 0 ? null : () => _page(-1),
        )
      else
        AllTimeLabel(since: rows == null || rows.isEmpty ? null : start),
      const SizedBox(height: 10),
      _loaded(
        loading: stored.isLoading || health.isLoading,
        error: stored.error ?? health.error,
        retry: () => ref
          ..invalidate(storedProvider)
          ..invalidate(healthProvider),
        child: rows == null
            ? null
            : _longContent(rows, start, end, todayLeftOut: todayLeftOut),
      ),
    ];
  }

  Widget _loaded({
    required bool loading,
    required Object? error,
    required VoidCallback retry,
    required Widget? child,
  }) {
    final name = widget.metric.title.toLowerCase();
    return SteadyLoading(
      loading: loading,
      label: 'Loading $name',
      skeleton: const _DetailSkeleton(),
      child: error == null
          ? child
          : DetailErrorCard(
              message: error is Failure
                  ? "Couldn't load $name: ${error.message}"
                  : "Couldn't load $name.",
              onRetry: retry,
            ),
    );
  }

  /// [rows] are the finished days with a value, oldest first.
  /// [todayLeftOut] is whether today has a value too, which isn't in them.
  Widget _longContent(
    List<DailyMetric> rows,
    DateTime start,
    DateTime end, {
    required bool todayLeftOut,
  }) {
    final metric = widget.metric;
    final today = widget.today;
    final byYear =
        _range == DetailRange.all && metricBarsAreYears(start, today);
    final bars = metricBuckets(
      metric,
      rows,
      start: start,
      end: end,
      byYear: byYear,
    );
    String name(MetricBucket b) =>
        byYear ? '${b.start.year}' : _monthYear(b.start);
    String amount(int v) => metric == MetricKind.steps
        ? formatThousands(v)
        : '${formatThousands(v)} ${metric.unit}';
    final values = [for (final r in rows) metric.read(r)];
    final summary = summarizeMetric(values);
    final picked = _selected;
    final selected = picked != null && picked < bars.length ? picked : null;

    final (label, value, sub) = switch (selected) {
      null => (
        'Daily average',
        summary.average,
        rows.isNotEmpty
            ? null
            : todayLeftOut
            ? _startsTomorrow
            : _range == DetailRange.year
            ? 'Nothing for these months'
            : 'Nothing yet',
      ),
      final i => (
        name(bars[i]),
        bars[i].average,
        switch (bars[i]) {
          (average: null, start: _, resting: _, days: _)
              when todayLeftOut && i == bars.length - 1 =>
            _startsTomorrow,
          (average: null, start: _, resting: _, days: _) =>
            byYear ? 'Nothing for this year' : 'Nothing for this month',
          (:final average?, :final resting, days: _, start: _)
              when metric == MetricKind.burned =>
            'Active ${formatThousands(average - resting)}, resting '
                '${formatThousands(resting)} a day',
          (:final days, average: _, resting: _, start: _) =>
            'Daily average over $days ${days == 1 ? 'day' : 'days'}',
        },
      ),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Readout(
          label: label,
          value: value == null ? '—' : formatThousands(value),
          unit: metric.unit,
          sub: sub,
          color: metric.accent.colorIn(context.steadyColors),
        ),
        const SizedBox(height: 12),
        _MetricChart(
          key: Key('metricChart_${_range.name}'),
          metric: metric,
          names: [for (final b in bars) '${name(b)}, daily average'],
          resting: [for (final b in bars) b.resting],
          values: [for (final b in bars) b.average],
          average: summary.average,
          selected: selected,
          futureFrom: bars.length,
          onSelect: _select,
          radius: SteadyRadii.xs,
          gap: bars.length > 12 ? 3 : 6,
          axis: _BucketAxis(
            starts: [for (final b in bars) b.start],
            byYear: byYear,
            gap: bars.length > 12 ? 3 : 6,
          ),
        ),
        if (rows.isNotEmpty) ...[
          const SizedBox(height: 16),
          for (final (label, i) in [
            ('Highest day', summary.highest!),
            ('Lowest day', summary.lowest!),
          ])
            SteadyRow(
              label: label,
              detail: dayWithYear(rows[i].date, today),
              value: amount(values[i]!),
            ),
          const SizedBox(height: 20),
          SteadySectionTitle(
            byYear ? 'Daily average by year' : 'Daily average by month',
          ),
          for (final b in bars.reversed)
            if (b.average case final average?)
              SteadyRow(
                label: name(b),
                value: amount(average),
                divider: b != bars.firstWhere((b) => b.average != null),
              ),
        ],
        if (metric == MetricKind.burned) const _BurnedNote(),
      ],
    );
  }

  /// Only today has a value, and today isn't over.
  static const _startsTomorrow = 'Starts tomorrow, once today is done';

  static String _monthYear(DateTime d) =>
      '${monthNames[d.month - 1]} ${d.year}';

  Widget _content(
    MetricRange range,
    MetricPeriod period,
    MetricPeriod window,
    Map<DateTime, DailyMetric> byDay,
  ) {
    final metric = widget.metric;
    final days = [for (final d in period.days) byDay[d]];
    final values = [for (final d in days) d?.let(metric.read)];
    final summary = summarizeMetric(values);
    final selected = _selected;
    final week = range == MetricRange.week;
    final gap = week ? 10.0 : 3.0;
    final todayIndex = period.days.indexOf(widget.today);
    // The current Friday–Thursday week runs past today: those days are
    // drawn as empty slots, not as days with nothing logged.
    final futureFrom = period.days.indexWhere((d) => d.isAfter(widget.today));

    final (label, value, sub) = switch (selected) {
      null => (
        'Daily average',
        summary.average == null ? '—' : formatThousands(summary.average!),
        summary.daysWithValue == 0 ? 'Nothing for these days yet' : null,
      ),
      final i => (
        longDay(period.days[i]),
        values[i] == null ? '—' : formatThousands(values[i]!),
        values[i] == null
            ? 'Nothing for this day'
            : metric == MetricKind.burned
            ? 'Active ${formatThousands(days[i]!.caloriesBurnedActive ?? 0)}'
                  ', resting '
                  '${formatThousands(days[i]!.caloriesBurnedBasal ?? 0)}'
            : i == todayIndex
            ? 'Today so far'
            : null,
      ),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Readout(
          label: label,
          value: value,
          unit: metric.unit,
          sub: sub,
          color: metric.accent.colorIn(context.steadyColors),
        ),
        const SizedBox(height: 12),
        _MetricChart(
          key: Key('metricChart_${_range.name}'),
          metric: metric,
          names: [for (final d in period.days) longDay(d)],
          resting: [for (final d in days) d?.caloriesBurnedBasal ?? 0],
          values: values,
          average: summary.average,
          selected: selected,
          futureFrom: futureFrom < 0 ? values.length : futureFrom,
          onSelect: _select,
          radius: week ? SteadyRadii.sm : SteadyRadii.xs,
          gap: gap,
          axis: DayAxis(
            days: period.days,
            week: week,
            todayIndex: todayIndex,
            gap: gap,
          ),
        ),
        if (summary.daysWithValue > 0) ...[
          const SizedBox(height: 16),
          _Stats(
            metric: metric,
            range: range,
            days: period.days,
            values: values,
            summary: summary,
          ),
        ],
        if (week)
          _WeekBefore(
            window: window,
            values: [
              for (final d in window.days.take(7)) byDay[d]?.let(metric.read),
            ],
          )
        else
          Padding(
            padding: const EdgeInsets.only(top: 20),
            child: _WeekByWeek(weeks: weekByWeek(period.days, values)),
          ),
        // The only bars with two parts say which is which.
        if (metric == MetricKind.burned) const _BurnedNote(),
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

/// Which of a burned bar's two parts is which.
class _BurnedNote extends StatelessWidget {
  const _BurnedNote();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 14),
    child: Text(
      'Bright is active energy, faded is resting energy.',
      style: context.steadyType.body.copyWith(
        fontSize: 12,
        color: context.steadyColors.textTertiary,
      ),
    ),
  );
}

/// The labels under a year or all-time chart: each month's letter or each
/// year under its bar, or four months across a longer one.
class _BucketAxis extends StatelessWidget {
  const _BucketAxis({
    required this.starts,
    required this.byYear,
    required this.gap,
  });

  final List<DateTime> starts;
  final bool byYear;
  final double gap;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: 12,
      color: context.steadyColors.textTertiary,
    );
    final n = starts.length;
    if (!byYear && n > 12) {
      return ExcludeSemantics(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (final i in largeText(context) ? [0, 3] : [0, 1, 2, 3])
              Text(
                _MetricDetailState._monthYear(starts[(n - 1) * i ~/ 3]),
                style: style,
              ),
          ],
        ),
      );
    }
    String label(DateTime d) => !byYear
        ? monthNames[d.month - 1][0]
        : n > 6 || largeText(context)
        ? "'${'${d.year}'.substring(2)}"
        : '${d.year}';
    return ExcludeSemantics(
      child: Row(
        children: [
          for (var i = 0; i < n; i++) ...[
            if (i > 0) SizedBox(width: gap),
            Expanded(
              child: Text(
                label(starts[i]),
                textAlign: TextAlign.center,
                maxLines: 1,
                softWrap: false,
                style: style,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The bars, one per day (or per month or year), with the dashed
/// average line. Burned stacks active energy (full colour) on resting energy
/// (dimmed).
class _MetricChart extends StatelessWidget {
  const _MetricChart({
    required this.metric,
    required this.names,
    required this.resting,
    required this.values,
    required this.average,
    required this.selected,
    required this.futureFrom,
    required this.onSelect,
    required this.radius,
    required this.gap,
    required this.axis,
    super.key,
  });

  static const double height = 150;

  final MetricKind metric;

  /// What VoiceOver calls each bar.
  final List<String> names;

  /// The resting part of each burned bar.
  final List<int> resting;
  final List<int?> values;
  final int? average;
  final int? selected;

  /// The first day after today; from here on, no bar.
  final int futureFrom;
  final ValueChanged<int> onSelect;
  final double radius;
  final double gap;

  /// The labels under the bars.
  final Widget axis;

  @override
  Widget build(BuildContext context) {
    final color = metric.accent.colorIn(context.steadyColors);
    final dimmed = metric.accent.dimmedColorIn(context.steadyColors);
    final peak = values.fold<int>(0, (p, v) => v == null ? p : math.max(p, v));
    final top = peak == 0 ? 1.0 : peak * 1.1;
    double px(num v) => math.max(2, height * v / top);

    Widget bar(int i) {
      if (i >= futureFrom) {
        return Expanded(child: SizedBox(key: Key('metricBar_$i'), height: 6));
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
            color: context.steadyColors.glassControlBorder,
            borderRadius: BorderRadius.circular(SteadyRadii.xs),
          ),
        );
      } else if (metric == MetricKind.burned) {
        final rest = resting[i];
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
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(SteadyRadii.xs),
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
              bottom: const Radius.circular(SteadyRadii.xs),
            ),
          ),
        );
      }
      return Expanded(
        child: Semantics(
          button: true,
          selected: selected == i,
          label: '${names[i]}, $amount',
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
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: context.steadyColors.glassControlBorder,
              ),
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
                      painter: DetailDashedLine(color.withValues(alpha: 0.6)),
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
                          color: context.steadyColors.bgScreen,
                          borderRadius: BorderRadius.circular(SteadyRadii.sm),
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
        axis,
      ],
    );
  }
}

/// Highest and Lowest.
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
    String when(int i) =>
        range == MetricRange.week ? longDay(days[i]) : shortDay(days[i]);
    final hi = summary.highest!;
    final lo = summary.lowest!;
    SteadyRow row(String label, int i) => SteadyRow(
      label: label,
      detail: when(i),
      value: metric == MetricKind.steps
          ? formatThousands(values[i]!)
          : '${formatThousands(values[i]!)} ${metric.unit}',
    );
    return Column(children: [row('Highest', hi), row('Lowest', lo)]);
  }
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
        ? '${shortDay(start)} – ${end.day}'
        : '${shortDay(start)} – ${shortDay(end)}';
    return SteadyRow(
      key: const Key('metricWeekBefore'),
      label: 'Week before',
      detail: range,
      value: average == null ? '—' : '${formatThousands(average)} a day',
      divider: false,
    );
  }
}

/// The month view's last four weeks, newest first.
class _WeekByWeek extends StatelessWidget {
  const _WeekByWeek({required this.weeks});

  final List<({DateTime start, DateTime end, int? average})> weeks;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SteadySectionTitle('Daily average by week'),
        for (final w in weeks)
          SteadyRow(
            label: w.start.month == w.end.month
                ? '${shortDay(w.start)} – ${w.end.day}'
                : '${shortDay(w.start)} – ${shortDay(w.end)}',
            value: w.average == null ? '—' : formatThousands(w.average!),
            divider: w != weeks.last,
          ),
      ],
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
