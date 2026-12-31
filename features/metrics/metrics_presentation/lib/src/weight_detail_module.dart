import 'dart:math' as math;

import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:metrics_presentation/src/live_health.dart';
import 'package:metrics_presentation/src/metric_detail.dart';
import 'package:metrics_presentation/src/metric_detail_parts.dart';
import 'package:metrics_presentation/src/metric_format.dart';
import 'package:metrics_presentation/src/weight_detail.dart';
import 'package:metrics_presentation/src/weight_long_chart.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// Weight over a week, a month, a year or all time (#351): the same shape as
/// `MetricDetailModule` (a switch, ‹ › to page back, a readout, a chart, its
/// highest and lowest, and the week before or week by week), with a line
/// through the days that have a weigh-in instead of bars.
///
/// Year is the twelve months ending today and All starts at the first
/// weigh-in. Both draw every weigh-in by its date ([WeightLongChart]), show
/// the change since the first one drawn, and average by month (All by year,
/// once there's more than one).
///
/// A day without a weigh-in is skipped and the line joins the ones either
/// side; days still to come in the current Friday–Thursday week are empty
/// slots. The readout is the latest weigh-in and its change since the last
/// one before the period, a signed number and nothing else: no goal, no
/// colour for up or down (CLAUDE.md §11's guardrails).
///
/// Apple Health's weight, read live in memory and never stored (App Store
/// 5.1.3(ii)): [healthDayTotalsProvider] over the period and the 30 days
/// before it, or [healthWeighInsProvider] for a year and all time, shown in
/// the unit the Health app uses
/// ([healthWeightUnitProvider]).
///
/// Knows nothing about routing (CLAUDE.md §5): [onClosed] is the back
/// button and [onLogWeight] the "Log weight" button, and the app decides
/// what each does.
class WeightDetailModule extends ConsumerStatefulWidget {
  /// Creates the Weight screen.
  const WeightDetailModule({
    required this.today,
    required this.onClosed,
    this.onLogWeight,
    this.initialRange = DetailRange.week,
    this.initialDay,
    super.key,
  });

  /// Today, at local midnight: the last day of the newest period.
  final DateTime today;

  /// The back button was tapped.
  final VoidCallback onClosed;

  /// "Log weight" was tapped, or `null` for no such button.
  final VoidCallback? onLogWeight;

  /// What it shows when the screen opens.
  final DetailRange initialRange;

  /// A day to open on: the period holding it shows, with its point picked.
  /// A day after [today] is ignored, and `null` opens on the current period
  /// showing the latest weigh-in.
  final DateTime? initialDay;

  @override
  ConsumerState<WeightDetailModule> createState() => _WeightDetailState();
}

class _WeightDetailState extends ConsumerState<WeightDetailModule> {
  late DetailRange _range = widget.initialRange;
  int _back = 0;

  /// The tapped point's index into the period's days (or, for a year and
  /// all time, into the weigh-ins drawn), or `null` for the latest.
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
    final index = metricPeriod(
      range,
      widget.today,
      back: _back,
    ).days.indexOf(midnight);
    _selected = index < 0 ? null : index;
  }

  /// Domain event: DetailRangeChosen.
  void _chooseRange(DetailRange range) => setState(() {
    _range = range;
    _back = 0;
    _selected = null;
  });

  /// Domain event: WeightPeriodPaged.
  void _page(int by) => setState(() {
    _back = math.max(0, _back + by);
    _selected = null;
  });

  /// Domain event: WeightDaySelected (or cleared, tapped again).
  void _select(int index) =>
      setState(() => _selected = _selected == index ? null : index);

  @override
  Widget build(BuildContext context) {
    final days = _range.days;
    final body = days == null ? _long() : _byDay(days);

    return SteadyFlatSections(
      child: Scaffold(
        headers: [
          AppBar(
            backgroundColor: context.steadyColors.bgScreen,
            title: const Text('Weight'),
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
              if (widget.onLogWeight case final onLog?) ...[
                const SizedBox(height: 14),
                SizedBox(
                  height: 48,
                  child: OutlineButton(
                    key: const Key('weightDetailLogWeight'),
                    onPressed: onLog,
                    child: const Center(child: Text('Log weight')),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// The week and month views, a slot a day.
  List<Widget> _byDay(MetricRange range) {
    final period = metricPeriod(range, widget.today, back: _back);
    final window = weightReadWindow(period);
    final provider = healthDayTotalsProvider(window.start, window.end);
    return [
      PeriodNav(
        label: periodLabel(period, widget.today),
        onEarlier: () => _page(1),
        onLater: _back == 0 ? null : () => _page(-1),
      ),
      const SizedBox(height: 10),
      _loaded(
        ref.watch(provider),
        retry: () => ref.invalidate(provider),
        content: (health, unit) =>
            _content(range, period, weightReadings(health), unit),
      ),
    ];
  }

  /// The year and all-time views, every weigh-in by its date.
  List<Widget> _long() {
    final today = widget.today;
    final read = ref.watch(healthWeighInsProvider);
    final readings = read.value ?? const <WeightReading>[];
    final year = _range == DetailRange.year;
    final span = year
        ? weightYear(today, back: _back)
        : (start: readings.firstOrNull?.day ?? today, end: today);
    return [
      if (year)
        PeriodNav(
          label: periodLabel((
            start: span.start,
            end: span.end,
            days: const [],
          ), today),
          onEarlier: readings.any((r) => r.day.isBefore(span.start))
              ? () => _page(1)
              : null,
          onLater: _back == 0 ? null : () => _page(-1),
        )
      else
        AllTimeLabel(since: readings.firstOrNull?.day),
      const SizedBox(height: 10),
      _loaded(
        read,
        retry: () => ref.invalidate(healthWeighInsProvider),
        content: (all, unit) => _longContent(span, weighInsIn(all, span), unit),
      ),
    ];
  }

  /// [content] once [read] and the unit are in, the skeleton until then, or
  /// what went wrong.
  Widget _loaded<T extends Object>(
    AsyncValue<T> read, {
    required VoidCallback retry,
    required Widget Function(T value, WeightUnit unit) content,
  }) {
    // Until the Health sheet has been shown the unit read fails, and so
    // does everything else: kilograms is never shown with a reading.
    final unit = ref.watch(healthWeightUnitProvider);
    return SteadyLoading(
      loading: read.isLoading || unit.isLoading,
      label: 'Loading weight',
      skeleton: const _WeightSkeleton(),
      child: switch (read) {
        AsyncValue(:final error?) => DetailErrorCard(
          message: error is Failure
              ? "Couldn't load weight: ${error.message}"
              : "Couldn't load weight.",
          onRetry: retry,
        ),
        AsyncValue(:final value?) => content(
          value,
          unit.value ?? WeightUnit.kilograms,
        ),
        _ => null,
      },
    );
  }

  Widget _longContent(
    WeightSpan span,
    List<WeightReading> readings,
    WeightUnit unit,
  ) {
    final today = widget.today;
    final year = _range == DetailRange.year;
    final summary = summarizeWeight([for (final r in readings) r.kg]);
    final picked = _selected;
    final selected = picked != null && picked < readings.length ? picked : null;
    String show(double kg) => formatWeight(kg, unit).value;
    final unitLabel = formatWeight(0, unit).unit;

    final (label, value, sub) = switch (selected) {
      null when readings.isEmpty => (
        'Latest weigh-in',
        '—',
        year ? 'No weigh-ins in these 12 months' : 'No weigh-ins yet',
      ),
      null => (
        'Latest, ${dayWithYear(readings.last.day, today)}',
        show(readings.last.kg),
        readings.length == 1
            ? 'The only weigh-in here'
            : _changeText((
                deltaKg: readings.last.kg - readings.first.kg,
                since: readings.first.day,
              ), unit),
      ),
      final i => (
        dayWithYear(readings[i].day, today),
        show(readings[i].kg),
        null,
      ),
    };
    final byYear =
        !year &&
        readings.isNotEmpty &&
        readings.first.day.year != readings.last.day.year;
    final averages = weightAverages(readings, byYear: byYear);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Readout(
          label: label,
          value: value,
          unit: unitLabel,
          sub: sub,
          color: context.steadyColors.textPrimary,
        ),
        const SizedBox(height: 12),
        WeightLongChart(
          key: Key('weightChart_${_range.name}'),
          span: span,
          readings: readings,
          unit: unit,
          today: today,
          selected: selected ?? summary.latest,
          onSelect: (i) => setState(() => _selected = i),
        ),
        if (readings.isNotEmpty) ...[
          const SizedBox(height: 16),
          for (final (label, i) in [
            ('Highest', summary.highest!),
            ('Lowest', summary.lowest!),
          ])
            SteadyRow(
              label: label,
              detail: dayWithYear(readings[i].day, today),
              value: '${show(readings[i].kg)} $unitLabel',
            ),
          const SizedBox(height: 20),
          SteadySectionTitle(byYear ? 'Average by year' : 'Average by month'),
          for (final a in averages)
            SteadyRow(
              label: byYear
                  ? '${a.start.year}'
                  : '${monthNames[a.start.month - 1]} ${a.start.year}',
              value: '${show(a.averageKg)} $unitLabel',
              divider: a != averages.last,
            ),
        ],
      ],
    );
  }

  Widget _content(
    MetricRange range,
    MetricPeriod period,
    List<WeightReading> readings,
    WeightUnit unit,
  ) {
    final days = period.days;
    final values = weightsOn(days, readings);
    final summary = summarizeWeight(values);
    final selected = _selected;
    final todayIndex = days.indexOf(widget.today);
    final futureIndex = days.indexWhere((d) => d.isAfter(widget.today));
    final futureFrom = futureIndex < 0 ? days.length : futureIndex;
    final week = range == MetricRange.week;

    String show(double kg) {
      final f = formatWeight(kg, unit);
      return f.value;
    }

    final unitLabel = formatWeight(0, unit).unit;
    final latest = summary.latest;
    final (label, value, sub) = switch (selected) {
      null when latest == null => (
        'Latest weigh-in',
        '—',
        'No weigh-ins in these days yet',
      ),
      null => (
        'Latest, ${longDay(days[latest!])}',
        show(values[latest]!),
        _changeLine(readings, period, values[latest]!, unit),
      ),
      final i => (
        longDay(days[i]),
        values[i] == null ? '—' : show(values[i]!),
        values[i] == null ? 'No weigh-in this day' : null,
      ),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Readout(
          label: label,
          value: value,
          unit: unitLabel,
          sub: sub,
          color: context.steadyColors.textPrimary,
        ),
        const SizedBox(height: 12),
        _WeightChart(
          key: Key('weightChart_${_range.name}'),
          days: days,
          values: values,
          unit: unit,
          week: week,
          selected: selected ?? latest,
          todayIndex: todayIndex,
          futureFrom: futureFrom,
          onSelect: _select,
        ),
        if (summary.count > 0) ...[
          const SizedBox(height: 16),
          for (final (label, i) in [
            ('Highest', summary.highest!),
            ('Lowest', summary.lowest!),
          ])
            SteadyRow(
              label: label,
              detail: _when(days[i], week),
              value: '${show(values[i]!)} $unitLabel',
            ),
        ],
        if (week)
          _WeekBeforeCard(
            period: metricPeriod(range, widget.today, back: _back + 1),
            averageKg: averageWeight(
              weightsOn(
                metricPeriod(range, widget.today, back: _back + 1).days,
                readings,
              ),
            ),
            unit: unit,
          )
        else
          Padding(
            padding: const EdgeInsets.only(top: 20),
            child: _WeightWeekByWeek(
              weeks: weightWeekByWeek(days, values),
              unit: unit,
            ),
          ),
      ],
    );
  }

  /// "−1.2 lb since Wed, Dec 9", or "Same as Wed, Dec 9", or a prompt when
  /// there's no earlier weigh-in to measure from.
  String _changeLine(
    List<WeightReading> readings,
    MetricPeriod period,
    double latestKg,
    WeightUnit unit,
  ) {
    final change = weightChangeBefore(
      readings,
      period.start,
      latestKg: latestKg,
    );
    return change == null ? 'Tap a day to see it' : _changeText(change, unit);
  }

  String _changeText(WeightChange change, WeightUnit unit) {
    final since = dayWithYear(change.since, widget.today);
    final f = formatWeightChange(change.deltaKg, unit);
    return f.zero ? 'Same as $since' : '${f.value} ${f.unit} since $since';
  }

  static String _when(DateTime day, bool week) =>
      week ? weekdayNames[day.weekday - 1] : shortDay(day);
}

/// The line, one point a weigh-in. Days without one are skipped, and days
/// after today in the current week are empty slots.
class _WeightChart extends StatelessWidget {
  const _WeightChart({
    required this.days,
    required this.values,
    required this.unit,
    required this.week,
    required this.selected,
    required this.todayIndex,
    required this.futureFrom,
    required this.onSelect,
    super.key,
  });

  static const double height = 150;
  static const double _pad = 14;

  final List<DateTime> days;
  final List<double?> values;
  final WeightUnit unit;
  final bool week;
  final int? selected;
  final int todayIndex;
  final int futureFrom;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final present = values.whereType<double>().toList();
    var lo = 0.0;
    var hi = 1.0;
    if (present.isNotEmpty) {
      final min = present.reduce(math.min);
      final max = present.reduce(math.max);
      final pad = math.max(0.2, (max - min) * 0.2);
      lo = min - pad;
      hi = max + pad;
    }
    final n = values.length;
    double yOf(double kg) => _pad + (kg - lo) / (hi - lo) * (height - 2 * _pad);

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
          child: LayoutBuilder(
            builder: (context, box) {
              final slot = box.maxWidth / n;
              double xOf(int i) => (i + 0.5) * slot;
              final points = [
                for (var i = 0; i < n; i++)
                  if (values[i] != null)
                    (index: i, x: xOf(i), y: yOf(values[i]!)),
              ];
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: WeightLinePainter([
                          for (final p in points) Offset(p.x, height - p.y),
                        ], context.steadyColors.textPrimary),
                      ),
                    ),
                  ),
                  if (present.isNotEmpty) ...[
                    Positioned(
                      right: 0,
                      top: 0,
                      child: WeightAxisLabel(formatWeight(hi, unit).value),
                    ),
                    Positioned(
                      right: 0,
                      bottom: 2,
                      child: WeightAxisLabel(formatWeight(lo, unit).value),
                    ),
                  ],
                  for (final p in points)
                    Positioned(
                      left: p.x - 13,
                      bottom: p.y - 13,
                      width: 26,
                      height: 26,
                      child: _Point(
                        key: Key('weightPoint_${p.index}'),
                        label:
                            '${longDay(days[p.index])}, '
                            '${formatWeight(values[p.index]!, unit).value} '
                            '${formatWeight(0, unit).unit}',
                        on: selected == p.index,
                        onTap: () => onSelect(p.index),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        DayAxis(days: days, week: week, todayIndex: todayIndex),
      ],
    );
  }
}

class _Point extends StatelessWidget {
  const _Point({
    required this.label,
    required this.on,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final size = on ? 10.0 : 7.0;
    return Semantics(
      button: true,
      selected: on,
      label: label,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Center(
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: context.steadyColors.textPrimary.withValues(
                alpha: on ? 1 : 0.7,
              ),
              border: Border.all(
                color: context.steadyColors.bgScreen,
                width: 2,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The week view's "Week before" row: its average weigh-in.
class _WeekBeforeCard extends StatelessWidget {
  const _WeekBeforeCard({
    required this.period,
    required this.averageKg,
    required this.unit,
  });

  final MetricPeriod period;
  final double? averageKg;
  final WeightUnit unit;

  @override
  Widget build(BuildContext context) {
    final f = averageKg == null ? null : formatWeight(averageKg!, unit);
    return SteadyRow(
      key: const Key('weightWeekBefore'),
      label: 'Week before, on average',
      detail: _range(period),
      value: f == null ? '—' : '${f.value} ${f.unit}',
      divider: false,
    );
  }
}

String _range(MetricPeriod p) => p.start.month == p.end.month
    ? '${shortDay(p.start)} – ${p.end.day}'
    : '${shortDay(p.start)} – ${shortDay(p.end)}';

/// The month view's last four weeks, newest first, each with its average
/// weigh-in and how many it's from.
class _WeightWeekByWeek extends StatelessWidget {
  const _WeightWeekByWeek({required this.weeks, required this.unit});

  final List<WeightWeek> weeks;
  final WeightUnit unit;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SteadySectionTitle('Average by week'),
        for (final w in weeks)
          SteadyRow(
            label: _range((start: w.start, end: w.end, days: const [])),
            value: w.averageKg == null
                ? 'No weigh-ins'
                : '${formatWeight(w.averageKg!, unit).value} '
                      '${formatWeight(w.averageKg!, unit).unit}',
            divider: w != weeks.last,
          ),
      ],
    );
  }
}

/// The readout, the chart and the figures' shapes, on a first read.
class _WeightSkeleton extends StatelessWidget {
  const _WeightSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Column(
      key: Key('weightDetailSkeleton'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SteadySkeleton.line(width: 90),
        SizedBox(height: 8),
        SteadySkeleton.line(width: 150, height: 30),
        SizedBox(height: 14),
        SteadySkeleton.box(height: _WeightChart.height),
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
