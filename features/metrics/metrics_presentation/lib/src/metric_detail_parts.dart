/// The pieces the metric detail screens share (#345, #351): the Week |
/// Month switch, the period navigation, the readout above the chart, the
/// error card and the day labels. Used by `MetricDetailModule` and
/// `WeightDetailModule`.
// ignore_for_file: public_member_api_docs
// Internal to the two detail screens and not exported, so the fields and
// constructors of these small widgets go undocumented.
library;

import 'dart:math' as math;

import 'package:metrics_presentation/src/metric_detail.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

const weekdayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const monthNames = [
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
String longDay(DateTime d) =>
    '${weekdayNames[d.weekday - 1]}, ${monthNames[d.month - 1]} ${d.day}';

/// "Dec 12".
String shortDay(DateTime d) => '${monthNames[d.month - 1]} ${d.day}';

/// The period's label: "Dec 8 – 14", "Nov 29 – Dec 5", "Nov 15 – Dec 14",
/// with the year when it isn't [today]'s ("Dec 26 2025 – Jan 1 2026").
String periodLabel(MetricPeriod period, DateTime today) {
  final s = period.start;
  final e = period.end;
  if (s.year != today.year || e.year != today.year) {
    return '${shortDay(s)} ${s.year} – ${shortDay(e)} ${e.year}';
  }
  if (s.month == e.month) return '${shortDay(s)} – ${e.day}';
  return '${shortDay(s)} – ${shortDay(e)}';
}

/// "Sat, Dec 12", or "Dec 12 2025" when it isn't in [today]'s year.
String dayWithYear(DateTime d, DateTime today) =>
    d.year == today.year ? longDay(d) : '${shortDay(d)} ${d.year}';

/// Whether text is large enough that four dates don't fit under a chart.
bool largeText(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(12) > 12 * 1.3;

/// The Week | Month | Year | All switch.
class RangeSwitch extends StatelessWidget {
  const RangeSwitch({required this.range, required this.onChanged, super.key});

  final DetailRange range;
  final ValueChanged<DetailRange> onChanged;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.steadyColors.bgChip,
        borderRadius: BorderRadius.circular(SteadyRadii.pill),
        border: Border.all(color: context.steadyColors.borderSubtle),
      ),
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: Row(
          children: [
            for (final r in DetailRange.values)
              Expanded(
                child: SizedBox(
                  height: largeText(context) ? 48 : 38,
                  child: Semantics(
                    selected: r == range,
                    child: Button(
                      key: Key('metricRange_${r.name}'),
                      style:
                          (r == range
                                  ? const ButtonStyle.secondary()
                                        .withBackgroundColor(
                                          color: context
                                              .steadyColors
                                              .glassControlBorder,
                                        )
                                        .withBorder(
                                          border: Border.all(
                                            color: const Color(0x00000000),
                                          ),
                                        )
                                  : const ButtonStyle.ghost())
                              .withPadding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                ),
                              ),
                      alignment: Alignment.center,
                      onPressed: () => onChanged(r),
                      // Four words side by side: larger text shrinks to fit.
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          r.label,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: r == range
                                ? context.steadyColors.textPrimary
                                : context.steadyColors.textTertiary,
                          ),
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
class PeriodNav extends StatelessWidget {
  const PeriodNav({
    required this.label,
    required this.onEarlier,
    required this.onLater,
    super.key,
  });

  final String label;
  final VoidCallback? onEarlier;
  final VoidCallback? onLater;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Semantics(
          label: 'Earlier',
          button: true,
          enabled: onEarlier != null,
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
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: context.steadyColors.textSecondary,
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

/// "Since Nov 1 2024", where the other views have ‹ the period ›.
class AllTimeLabel extends StatelessWidget {
  const AllTimeLabel({required this.since, super.key});

  /// The first day with a value, or `null` with none (or not read yet).
  final DateTime? since;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Text(
      switch (since) {
        null => 'All time',
        final d => 'Since ${shortDay(d)} ${d.year}',
      },
      key: const Key('metricPeriodLabel'),
      textAlign: TextAlign.center,
      style: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: context.steadyColors.textSecondary,
      ),
    ),
  );
}

/// The figure above the chart: the average, or the tapped day.
class Readout extends StatelessWidget {
  const Readout({
    required this.label,
    required this.value,
    required this.unit,
    required this.sub,
    required this.color,
    super.key,
  });

  final String label;
  final String value;
  final String unit;
  final String? sub;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      container: true,
      label: value == '—'
          ? '$label, ${sub ?? 'nothing'}'
          : '$label, $value $unit.${sub == null ? '' : ' $sub'}',
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              key: const Key('metricReadoutLabel'),
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: context.steadyColors.textTertiary,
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
                  style: context.steadyType.metricValue.copyWith(
                    fontSize: 36,
                    color: color,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  unit,
                  style: TextStyle(
                    fontSize: 15,
                    color: context.steadyColors.textTertiary,
                  ),
                ),
              ],
            ),
            // Its line is kept while it's empty, so the chart doesn't move.
            const SizedBox(height: 2),
            Text(
              sub ?? '',
              key: const Key('metricReadoutSub'),
              style: TextStyle(
                fontSize: 13,
                color: context.steadyColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class DetailDashedLine extends CustomPainter {
  DetailDashedLine(this.color);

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
  bool shouldRepaint(DetailDashedLine old) => old.color != color;
}

class DetailErrorCard extends StatelessWidget {
  const DetailErrorCard({
    required this.message,
    required this.onRetry,
    super.key,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          Text(message, style: context.steadyType.body),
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

/// One of the three figures under a chart: a label, a value and a line of
/// context, read as one.
class DetailStatCard extends StatelessWidget {
  const DetailStatCard({
    required this.label,
    required this.value,
    required this.sub,
    super.key,
  });

  final String label;
  final String value;
  final String sub;

  @override
  Widget build(BuildContext context) {
    return Semantics(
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
                style: TextStyle(
                  fontSize: 12,
                  color: context.steadyColors.textTertiary,
                ),
              ),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.fade,
                softWrap: false,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: context.steadyColors.textPrimary,
                ),
              ),
              Text(
                sub,
                style: TextStyle(
                  fontSize: 12,
                  color: context.steadyColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The labels under a chart: a letter and date under each day of a week, or
/// five dates across a month. [gap] is the chart's space between days, so a
/// label sits under its bar; [todayIndex] is lit.
class DayAxis extends StatelessWidget {
  const DayAxis({
    required this.days,
    required this.week,
    required this.todayIndex,
    this.gap = 0,
    super.key,
  });

  final List<DateTime> days;
  final bool week;
  final int todayIndex;
  final double gap;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: week
          ? Row(
              children: [
                for (var i = 0; i < days.length; i++) ...[
                  if (i > 0) SizedBox(width: gap),
                  Expanded(
                    child: Text(
                      '${weekdayNames[days[i].weekday - 1][0]}\n'
                      '${days[i].day}',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.25,
                        color: i == todayIndex
                            ? context.steadyColors.accentTeal
                            : context.steadyColors.textTertiary,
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
                    shortDay(days[i]),
                    style: TextStyle(
                      fontSize: 12,
                      color: context.steadyColors.textTertiary,
                    ),
                  ),
              ],
            ),
    );
  }
}
