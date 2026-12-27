/// How weight changed over the past week, as a percentage: what the Story
/// share card can show in place of a weight (never pounds or kilograms, so
/// a shared picture doesn't say what anyone weighs).
///
/// **From the real weigh-ins, not the smoothed trend** (decided 2026-12-08):
/// the latest reading against the reading from about a week ago. The trend
/// (`weightTrendKg`) moves a tenth of the way each day, so over a week it
/// shows only about half of a real change, and a post would not match the
/// scale. A day's water swing shows here; that's accepted.
///
/// From Apple Health, read live and never stored (App Store 5.1.3(ii)), like
/// Today's weight card. Neutral either way: the same words and colours
/// whether weight went up or down (product overview, "Explicit
/// non-goals").
library;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:metrics_presentation/src/weekly_recap.dart';
import 'package:metrics_presentation/src/weight_detail.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// How many days back the change is measured from: the latest weigh-in
/// against the latest one on or before 7 days ago.
const int weeklyWeightChangeDays = 7;

/// The oldest the weigh-in compared against may be, in days, for the card
/// to say "this week". Older (no weigh-in from about a week ago), the card
/// names its date instead: "since Nov 20", so a change over three weeks is
/// never labelled as one week's.
const int weeklyWeightChangeThisWeekMaxDays = 10;

/// A change smaller than this, in percent (after rounding to one decimal),
/// reads as [WeightHoldingSteady].
const double weightSteadyBelowPercent = 0.2;

/// The change in weight over [weeklyWeightChangeDays] days.
sealed class WeeklyWeightChange {
  const WeeklyWeightChange();
}

/// Not enough weigh-ins to say: none on or before the day a week ago, or
/// none since it.
final class WeightChangeUnavailable extends WeeklyWeightChange {
  /// Creates the unavailable change.
  const WeightChangeUnavailable();
}

/// A change that can be shown, with the week's weigh-ins for its line
/// ([readingsKg]).
sealed class WeightChangeKnown extends WeeklyWeightChange {
  const WeightChangeKnown({
    required this.readingsKg,
    this.period = 'this week',
  });

  /// The span the change covers, for the card: `this week` when the weigh-in
  /// compared against is at most [weeklyWeightChangeThisWeekMaxDays] days
  /// old, else its date, `since Nov 20`. Last week's picture says `Friday to
  /// Friday` or the date ([recapWeightChange]).
  final String period;

  /// One slot per day, oldest first: that day's reading, or `null` for a day
  /// without one. From [weeklyWeightChange], the [weeklyWeightChangeDays] + 1
  /// days from a week ago to today, where the first slot holds the reading
  /// compared against, even when it was taken earlier than a week ago. From
  /// [recapWeightChange], the days between its two weigh-ins.
  final List<double?> readingsKg;
}

/// Weight moved less than [weightSteadyBelowPercent] either way.
final class WeightHoldingSteady extends WeightChangeKnown {
  /// Creates the steady change.
  const WeightHoldingSteady({required super.readingsKg, super.period});
}

/// Weight moved by [percent], rounded to one decimal: negative is down.
final class WeightChanged extends WeightChangeKnown {
  /// Creates a change of [percent].
  const WeightChanged({
    required this.percent,
    required super.readingsKg,
    super.period,
  });

  /// The change in percent, one decimal, e.g. `-0.8`.
  final double percent;

  /// [percent] for the card, with a real minus sign: `−0.8%`, `+0.4%`.
  String get label {
    final magnitude = percent.abs().toStringAsFixed(1);
    return '${percent < 0 ? '−' : '+'}$magnitude%';
  }
}

/// How the latest weigh-in on or before [day] compares with the latest one
/// on or before [weeklyWeightChangeDays] days earlier, from the Health days
/// in [health] (keyed by local midnight, as `healthDayTotalsProvider` gives
/// them: each day's latest reading).
///
/// Unavailable without a reading on or before the day a week ago (nothing
/// to compare with) or one after it (nothing new this week). Readings after
/// [day] are ignored.
WeeklyWeightChange weeklyWeightChange(
  Map<DateTime, HealthDayTotals> health,
  DateTime day,
) {
  final today = DateTime(day.year, day.month, day.day);
  final weekAgo = DateTime(
    today.year,
    today.month,
    today.day - weeklyWeightChangeDays,
  );
  final readings = [
    for (final d in health.values)
      if (d.weightKg case final kg? when !d.date.isAfter(today))
        (date: DateTime(d.date.year, d.date.month, d.date.day), kg: kg),
  ]..sort((a, b) => a.date.compareTo(b.date));
  final before = readings.where((r) => !r.date.isAfter(weekAgo));
  if (before.isEmpty || readings.isEmpty) {
    return const WeightChangeUnavailable();
  }
  final baseline = before.last;
  final latest = readings.last;
  if (!latest.date.isAfter(weekAgo)) return const WeightChangeUnavailable();

  final byDay = {for (final r in readings) r.date: r.kg};
  final line = <double?>[
    baseline.kg,
    for (var i = 1; i <= weeklyWeightChangeDays; i++)
      byDay[DateTime(weekAgo.year, weekAgo.month, weekAgo.day + i)],
  ];
  final percent =
      ((latest.kg - baseline.kg) / baseline.kg * 100 * 10).round() / 10;
  final oldestThisWeek = DateTime(
    today.year,
    today.month,
    today.day - weeklyWeightChangeThisWeekMaxDays,
  );
  final period = baseline.date.isBefore(oldestThisWeek)
      ? 'since ${_months[baseline.date.month - 1]} ${baseline.date.day}'
      : 'this week';
  if (percent.abs() < weightSteadyBelowPercent) {
    return WeightHoldingSteady(readingsKg: line, period: period);
  }
  return WeightChanged(percent: percent, readingsKg: line, period: period);
}

/// The recap's weight change on [today] as the shared picture shows it
/// (#458): the very weigh-ins the recap compares ([recapWeight]), as a
/// percentage. `Friday to Friday` when both are Fridays', else the date it
/// starts from, `since Dec 19`. Unavailable with nothing to compare.
WeeklyWeightChange recapWeightChange(
  List<WeightReading> readings,
  DateTime today,
) {
  final weight = recapWeight(readings, today);
  final percent = weight == null ? null : recapWeightPercent(weight);
  if (weight == null || percent == null) {
    return const WeightChangeUnavailable();
  }
  final start = weight.from!.day;
  final end = weight.to.day;
  final byDay = {for (final r in readings) r.day: r.kg};
  final line = [
    for (
      var day = start;
      !day.isAfter(end);
      day = DateTime(day.year, day.month, day.day + 1)
    )
      byDay[day],
  ];
  final period = weight.fromIsFriday && weight.toIsFriday
      ? 'Friday to Friday'
      : 'since ${_months[start.month - 1]} ${start.day}';
  if (percent.abs() < weightSteadyBelowPercent) {
    return WeightHoldingSteady(readingsKg: line, period: period);
  }
  return WeightChanged(percent: percent, readingsKg: line, period: period);
}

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

/// The Story share card's weight card: the [change] in weight as a
/// percentage, with the week's weigh-ins as a line. Never a weight.
class WeeklyWeightCard extends StatelessWidget {
  /// Creates the card for a [change] that can be shown.
  const WeeklyWeightCard({required this.change, super.key});

  /// The change to show.
  final WeightChangeKnown change;

  @override
  Widget build(BuildContext context) {
    final period = change.period;
    final (headline, suffix, caption) = switch (change) {
      WeightChanged(:final label) => (label, period, 'From your weigh-ins'),
      WeightHoldingSteady() => (
        'Holding steady',
        '',
        '${period[0].toUpperCase()}${period.substring(1)}, '
            'from your weigh-ins',
      ),
    };
    final spoken = switch (change) {
      WeightChanged(:final percent) =>
        'Weight ${percent < 0 ? 'down' : 'up'} '
            '${percent.abs().toStringAsFixed(1)} percent $period',
      WeightHoldingSteady() => 'Weight holding steady $period',
    };
    return Semantics(
      container: true,
      label: spoken,
      child: ExcludeSemantics(
        child: GlassCard(
          key: const Key('weeklyWeightCard'),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          child: Row(
            spacing: 14,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Weight', style: _labelStyle(context)),
                    const SizedBox(height: 4),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      spacing: 5,
                      children: [
                        Flexible(
                          child: Text(
                            headline,
                            key: const Key('weeklyWeightChange'),
                            style: context.steadyType.metricValue,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (suffix.isNotEmpty)
                          Text(suffix, style: _unitStyle(context)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(caption, style: _captionStyle(context)),
                  ],
                ),
              ),
              SizedBox(
                width: 84,
                height: 40,
                child: CustomPaint(
                  painter: _WeighInLinePainter(
                    change.readingsKg,
                    context.steadyColors.accentTeal,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static TextStyle _labelStyle(BuildContext context) => TextStyle(
    fontFamilyFallback: SteadyType.fontFamilyFallback,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: context.steadyColors.textSecondary,
  );

  static TextStyle _unitStyle(BuildContext context) => TextStyle(
    fontFamilyFallback: SteadyType.fontFamilyFallback,
    fontSize: 11,
    color: context.steadyColors.textMuted,
  );

  static TextStyle _captionStyle(BuildContext context) => TextStyle(
    fontFamilyFallback: SteadyType.fontFamilyFallback,
    fontSize: 11,
    color: context.steadyColors.textMuted,
  );
}

/// The week's weigh-ins as a teal line, ending in a dot on the latest. Days
/// without a reading are skipped, never drawn as zero; the scale fits the
/// week's own range, so a flat week draws a flat line in the middle.
class _WeighInLinePainter extends CustomPainter {
  _WeighInLinePainter(this.readingsKg, this.color);

  final List<double?> readingsKg;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final points = [
      for (final (i, kg) in readingsKg.indexed)
        if (kg != null) (i, kg),
    ];
    if (points.isEmpty) return;
    final values = points.map((p) => p.$2);
    final low = values.reduce((a, b) => a < b ? a : b);
    final high = values.reduce((a, b) => a > b ? a : b);
    const inset = 4.0;
    final span = high - low;
    final steps = readingsKg.length - 1;
    Offset at((int, double) p) {
      final x = steps == 0
          ? size.width / 2
          : inset + (size.width - 2 * inset) * p.$1 / steps;
      final y = span == 0
          ? size.height / 2
          : inset + (size.height - 2 * inset) * (high - p.$2) / span;
      return Offset(x, y);
    }

    final paint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    final path = Path()..moveTo(at(points.first).dx, at(points.first).dy);
    for (final p in points.skip(1)) {
      path.lineTo(at(p).dx, at(p).dy);
    }
    canvas
      ..drawPath(path, paint)
      ..drawCircle(at(points.last), 3.5, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_WeighInLinePainter oldDelegate) =>
      oldDelegate.color != color ||
      !listEquals(oldDelegate.readingsKg, readingsKg);
}
