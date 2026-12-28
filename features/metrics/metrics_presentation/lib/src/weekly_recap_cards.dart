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
    // On the recap itself, rows like Today's and the Week tab's.
    if (onOpen != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SteadySectionTitle('A usual day'),
          for (final (:kind, :average) in averages)
            SteadyRow(
              key: Key('recapAverage_${kind.name}'),
              label: kind.title,
              value: kind == MetricKind.steps
                  ? formatThousands(average.value)
                  : '${formatThousands(average.value)} ${kind.unit}',
              valueColor: kind.accent.colorIn(context.steadyColors),
              onPressed: () => onOpen(kind),
              divider: kind != averages.last.kind,
              semanticsLabel:
                  'Average ${kind.title.toLowerCase()}, '
                  '${formatThousands(average.value)} ${kind.unit} a day over '
                  '${average.days == 1 ? '1 day' : '${average.days} days'}. '
                  'Opens that week.',
            ),
        ],
      );
    }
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

    SteadyRow weighIn(WeightReading reading, String label) {
      final shown = formatWeight(reading.kg, unit);
      return SteadyRow(
        label: label,
        detail: reading.day == today ? 'Today' : longDay(reading.day),
        value: '${shown.value} ${shown.unit}',
        divider: change != null || reading != weight.to,
      );
    }

    return GlassCard(
      key: const Key('recapWeightCard'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SteadySectionTitle('Weight'),
          if (from != null)
            weighIn(
              from,
              weight.fromIsFriday ? 'Last Friday' : 'Closest to last Friday',
            ),
          weighIn(
            weight.to,
            weight.toIsFriday ? 'This Friday' : 'Last weigh-in',
          ),
          if (change != null)
            SteadyRow(
              key: const Key('recapWeightChange'),
              label: 'Change',
              value: change.zero ? 'Same' : '${change.value} ${change.unit}',
              divider: false,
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
}
