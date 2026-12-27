import 'dart:math' as math;

import 'package:failures/failures.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:metrics_presentation/src/live_health.dart';
import 'package:metrics_presentation/src/metric_detail.dart';
import 'package:metrics_presentation/src/metric_detail_parts.dart';
import 'package:metrics_presentation/src/metric_format.dart';
import 'package:metrics_presentation/src/weight_detail.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// Weight over a week or a month (#351): the same shape as
/// `MetricDetailModule` (a Week | Month switch, ‹ › to page back, a readout,
/// a chart, three figures, and the week before or week by week), with a line
/// through the days that have a weigh-in instead of bars.
///
/// A day without a weigh-in is skipped and the line joins the ones either
/// side; days still to come in the current Friday–Thursday week are empty
/// slots. The readout is the latest weigh-in and its change since the last
/// one before the period, a signed number and nothing else: no goal, no
/// colour for up or down (CLAUDE.md §11's guardrails).
///
/// Apple Health's weight, read live in memory and never stored (App Store
/// 5.1.3(ii)): [healthDayTotalsProvider] over the period and the 30 days
/// before it, shown in the unit the Health app uses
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
    this.initialRange = MetricRange.week,
    this.initialDay,
    super.key,
  });

  /// Today, at local midnight: the last day of the newest period.
  final DateTime today;

  /// The back button was tapped.
  final VoidCallback onClosed;

  /// "Log weight" was tapped, or `null` for no such button.
  final VoidCallback? onLogWeight;

  /// Week or month, when the screen opens.
  final MetricRange initialRange;

  /// A day to open on: the period holding it shows, with its point picked.
  /// A day after [today] is ignored, and `null` opens on the current period
  /// showing the latest weigh-in.
  final DateTime? initialDay;

  @override
  ConsumerState<WeightDetailModule> createState() => _WeightDetailState();
}

class _WeightDetailState extends ConsumerState<WeightDetailModule> {
  late MetricRange _range = widget.initialRange;
  int _back = 0;

  /// The tapped point's index into the period, or `null` for the latest.
  int? _selected;

  @override
  void initState() {
    super.initState();
    final day = widget.initialDay;
    if (day == null) return;
    final midnight = DateTime(day.year, day.month, day.day);
    if (midnight.isAfter(widget.today)) return;
    _back = metricPeriodsBack(_range, widget.today, midnight);
    final index = metricPeriod(
      _range,
      widget.today,
      back: _back,
    ).days.indexOf(midnight);
    _selected = index < 0 ? null : index;
  }

  /// Domain event: WeightRangeChosen.
  void _chooseRange(MetricRange range) => setState(() {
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
    final period = metricPeriod(_range, widget.today, back: _back);
    final window = weightReadWindow(period);
    final health = ref.watch(healthDayTotalsProvider(window.start, window.end));
    // Until the Health sheet has been shown the unit read fails, and so
    // does everything else: kilograms is never shown with a reading.
    final unit = ref.watch(healthWeightUnitProvider);
    final loading = health.isLoading || unit.isLoading;

    return Scaffold(
      headers: [
        AppBar(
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
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            RangeSwitch(range: _range, onChanged: _chooseRange),
            const SizedBox(height: 14),
            PeriodNav(
              label: periodLabel(period, widget.today),
              onEarlier: () => _page(1),
              onLater: _back == 0 ? null : () => _page(-1),
            ),
            const SizedBox(height: 10),
            SteadyLoading(
              loading: loading,
              label: 'Loading weight',
              skeleton: const _WeightSkeleton(),
              child: switch (health) {
                AsyncValue(:final error?) => DetailErrorCard(
                  message: error is Failure
                      ? "Couldn't load weight: ${error.message}"
                      : "Couldn't load weight.",
                  onRetry: () => ref.invalidate(
                    healthDayTotalsProvider(window.start, window.end),
                  ),
                ),
                AsyncValue(:final value?) => _content(
                  period,
                  weightReadings(value),
                  unit.value ?? WeightUnit.kilograms,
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
    final week = _range == MetricRange.week;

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
        'Latest · ${longDay(days[latest!])}',
        show(values[latest]!),
        _changeLine(readings, period, values[latest]!, unit),
      ),
      final i => (
        longDay(days[i]),
        values[i] == null ? '—' : show(values[i]!),
        values[i] == null ? 'No weigh-in this day' : 'Tap again for the latest',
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
          Row(
            spacing: 8,
            children: [
              Expanded(
                child: DetailStatCard(
                  label: 'Highest',
                  value: show(values[summary.highest!]!),
                  sub: _when(days[summary.highest!], week),
                ),
              ),
              Expanded(
                child: DetailStatCard(
                  label: 'Lowest',
                  value: show(values[summary.lowest!]!),
                  sub: _when(days[summary.lowest!], week),
                ),
              ),
              Expanded(
                child: DetailStatCard(
                  label: 'Weigh-ins',
                  value: '${summary.count}',
                  sub: 'of $futureFrom days',
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 12),
        if (week)
          _WeekBeforeCard(
            period: metricPeriod(_range, widget.today, back: _back + 1),
            averageKg: averageWeight(
              weightsOn(
                metricPeriod(_range, widget.today, back: _back + 1).days,
                readings,
              ),
            ),
            unit: unit,
          )
        else
          _WeightWeekByWeek(weeks: weightWeekByWeek(days, values), unit: unit),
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
        const SizedBox(height: 14),
        Text(
          'From Apple Health, read on this iPhone. Days without a weigh-in '
          'are skipped, and the line joins the ones you have.',
          style: context.steadyType.body.copyWith(
            fontSize: 12,
            color: context.steadyColors.textTertiary,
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
    if (change == null) return 'Tap a day to see it';
    final f = formatWeightChange(change.deltaKg, unit);
    return f.zero
        ? 'Same as ${longDay(change.since)}'
        : '${f.value} ${f.unit} since ${longDay(change.since)}';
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
                  for (var i = futureFrom; i < n; i++)
                    Positioned(
                      key: Key('weightSlot_$i'),
                      left: i * slot + 4,
                      width: slot - 8,
                      top: 34,
                      bottom: 0,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: context.steadyColors.glassControlBorder,
                          ),
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(SteadyRadii.sm),
                          ),
                        ),
                      ),
                    ),
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _LinePainter([
                          for (final p in points) Offset(p.x, height - p.y),
                        ], context.steadyColors.textPrimary),
                      ),
                    ),
                  ),
                  if (present.isNotEmpty) ...[
                    Positioned(
                      right: 0,
                      top: 0,
                      child: _axisLabel(context, formatWeight(hi, unit).value),
                    ),
                    Positioned(
                      right: 0,
                      bottom: 2,
                      child: _axisLabel(context, formatWeight(lo, unit).value),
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

  static Widget _axisLabel(BuildContext context, String text) => IgnorePointer(
    child: ExcludeSemantics(
      child: Text(
        text,
        style: TextStyle(fontSize: 11, color: context.steadyColors.textMuted),
      ),
    ),
  );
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

class _LinePainter extends CustomPainter {
  _LinePainter(this.points, this.color);

  final List<Offset> points;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final p in points.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_LinePainter old) =>
      old.color != color || !listEquals(old.points, points);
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
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Week before · ${_range(period)}',
              style: TextStyle(
                fontSize: 14,
                color: context.steadyColors.textSecondary,
              ),
            ),
          ),
          Text(
            f == null ? '—' : '${f.value} ${f.unit} average',
            key: const Key('weightWeekBefore'),
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: context.steadyColors.textPrimary,
            ),
          ),
        ],
      ),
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
    return GlassCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          Text(
            'Week by week · average'.toUpperCase(),
            style: context.steadyType.eyebrow,
          ),
          for (final w in weeks)
            Row(
              children: [
                Expanded(
                  child: Text(
                    _range((start: w.start, end: w.end, days: const [])),
                    style: TextStyle(
                      fontSize: 13,
                      color: context.steadyColors.textSecondary,
                    ),
                  ),
                ),
                Text(
                  w.averageKg == null
                      ? 'No weigh-ins'
                      : '${formatWeight(w.averageKg!, unit).value} '
                            '${formatWeight(w.averageKg!, unit).unit}'
                            ' · ${w.count} '
                            '${w.count == 1 ? 'weigh-in' : 'weigh-ins'}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: context.steadyColors.textPrimary,
                  ),
                ),
              ],
            ),
        ],
      ),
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
