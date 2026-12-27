import 'package:daily_metrics_domain/daily_metrics_domain.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:metrics_presentation/src/metric_detail.dart';
import 'package:metrics_presentation/src/metric_detail_parts.dart';
import 'package:metrics_presentation/src/metric_format.dart';
import 'package:metrics_presentation/src/weekly_recap.dart';
import 'package:metrics_presentation/src/weight_detail.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// "Fri, Dec 18 – Thu, Dec 24": the recap's week in full.
String recapWeekLabel(MetricPeriod week) =>
    '${longDay(week.start)} – ${longDay(week.end)}';

/// The recap's three averages (#455), drawn like Today's tiles: the number
/// in its metric's colour, a chevron, no bars. A metric with no value on any
/// day of the week gets no tile, and with none at all this takes no space.
///
/// The recap page's tiles open their metric; the shared picture's (#458)
/// have no [onOpenMetric], so no chevron, and only the [kinds] left on.
class RecapAverageTiles extends StatelessWidget {
  /// Creates the tiles for [week] from [days] (stored rows merged with
  /// Apple Health, any order).
  const RecapAverageTiles({
    required this.week,
    required this.days,
    this.onOpenMetric,
    this.kinds = MetricKind.values,
    super.key,
  });

  /// The recap's week ([recapWeek]).
  final MetricPeriod week;

  /// The days to average; days outside [week] are ignored.
  final List<DailyMetric> days;

  /// A tile was tapped; `null` makes them plain tiles.
  final ValueChanged<MetricKind>? onOpenMetric;

  /// The metrics that may have a tile, in order.
  final List<MetricKind> kinds;

  @override
  Widget build(BuildContext context) {
    final onOpen = onOpenMetric;
    final averages = [
      for (final kind in kinds)
        if (averageOver(kind, week.days, days) case final average?)
          (kind: kind, average: average),
    ];
    if (averages.isEmpty) return const SizedBox.shrink();
    return Row(
      spacing: 8,
      children: [
        for (final (:kind, :average) in averages)
          Expanded(
            child: MetricTile(
              key: Key('recapAverage_${kind.name}'),
              label: 'Avg ${kind.title.toLowerCase()}',
              value: formatThousands(average.value),
              // "steps" would only repeat the label.
              unit: kind == MetricKind.steps ? null : kind.unit,
              accent: kind.accent,
              showSparkline: false,
              semanticLabel:
                  'Average ${kind.title.toLowerCase()}, '
                  '${formatThousands(average.value)} ${kind.unit} a day over '
                  '${average.days == 1 ? '1 day' : '${average.days} days'}.'
                  '${onOpen == null ? '' : ' Opens that week.'}',
              onPressed: onOpen == null ? null : () => onOpen(kind),
            ),
          ),
      ],
    );
  }
}

/// How weight moved over the recap (#455): both weigh-ins with their days,
/// and the change. Neutral: no colour for up or down, and no goal.
class RecapWeightCard extends StatelessWidget {
  /// Creates the card for [weight] as seen on [today].
  const RecapWeightCard({
    required this.weight,
    required this.today,
    required this.unit,
    this.onLogWeight,
    super.key,
  });

  /// The weigh-ins to show ([recapWeight]).
  final RecapWeight weight;

  /// Today, at local midnight.
  final DateTime today;

  /// The unit the Health app shows weight in.
  final WeightUnit unit;

  /// "Log today's weight" tapped. The button shows only with no weigh-in
  /// this Friday and none today; `null` never shows it.
  final VoidCallback? onLogWeight;

  @override
  Widget build(BuildContext context) {
    final from = weight.from;
    final delta = recapWeightDeltaKg(weight);
    final change = delta == null ? null : formatWeightChange(delta, unit);
    final canLog =
        onLogWeight != null && !weight.toIsFriday && weight.to.day != today;

    return GlassCard(
      key: const Key('recapWeightCard'),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MergeSemantics(
            child: Row(
              spacing: 8,
              children: [
                Icon(
                  LucideIcons.scale,
                  size: 16,
                  color: context.steadyColors.textSecondary,
                ),
                Expanded(child: Text('Weight', style: _labelStyle(context))),
                if (change != null)
                  Text(
                    change.zero ? 'Same' : '${change.value} ${change.unit}',
                    key: const Key('recapWeightChange'),
                    style: _labelStyle(context).copyWith(
                      fontWeight: FontWeight.w600,
                      color: context.steadyColors.textPrimary,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            spacing: 10,
            children: [
              if (from != null) ...[
                Expanded(
                  child: _weighIn(
                    context,
                    from,
                    weight.fromIsFriday
                        ? 'Last Friday'
                        : 'Closest to last Friday',
                  ),
                ),
                Icon(
                  LucideIcons.arrowRight,
                  size: 16,
                  color: context.steadyColors.textMuted,
                ),
              ],
              Expanded(
                child: _weighIn(
                  context,
                  weight.to,
                  weight.toIsFriday ? 'This Friday' : 'Last weigh-in',
                ),
              ),
            ],
          ),
          if (canLog) ...[
            const SizedBox(height: 14),
            // A least height, not a fixed one, so large text still fits.
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: OutlineButton(
                key: const Key('recapLogWeight'),
                onPressed: onLogWeight,
                child: const Center(child: Text("Log today's weight")),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _weighIn(BuildContext context, WeightReading reading, String label) {
    final shown = formatWeight(reading.kg, unit);
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 2,
        children: [
          Text(label, style: _labelStyle(context)),
          Text.rich(
            TextSpan(
              text: shown.value,
              style: context.steadyType.metricValue,
              children: [
                TextSpan(
                  text: ' ${shown.unit}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w400,
                    letterSpacing: 0,
                    color: context.steadyColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          Text(
            reading.day == today ? 'Today' : longDay(reading.day),
            style: _labelStyle(context)
                .copyWith(color: context.steadyColors.textMuted),
          ),
        ],
      ),
    );
  }

  static TextStyle _labelStyle(BuildContext context) => TextStyle(
    fontFamilyFallback: SteadyType.fontFamilyFallback,
    fontSize: 13,
    color: context.steadyColors.textSecondary,
  );
}
