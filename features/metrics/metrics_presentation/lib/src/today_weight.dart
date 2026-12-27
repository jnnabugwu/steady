import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:metrics_presentation/src/live_health.dart';
import 'package:metrics_presentation/src/metric_format.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// Today's weight card (#128), under `TodayMetricTiles`' tiles on the
/// iPhone: the smoothed trend as the headline, and today's raw reading
/// beneath it.
///
/// The trend ([weightTrendKg]) is the number to trust, not the morning's
/// scale reading (product overview §6), so it's the big one. Both come
/// from Apple Health, read live and never stored (App Store 5.1.3(ii)).
///
/// Neutral colours only: a weight going up or down gets no red, green or
/// praise (product overview, "Explicit non-goals").
///
/// Callers show it only when [trendKg] exists; the Mac never does, since it
/// has no Health data.
class TodayWeightCard extends StatelessWidget {
  /// Creates the card.
  const TodayWeightCard({
    required this.trendKg,
    required this.todayKg,
    required this.unit,
    this.onLogWeight,
    super.key,
  });

  /// The smoothed trend, in kilograms.
  final double trendKg;

  /// Today's latest reading in kilograms, or `null` with none yet today.
  final double? todayKg;

  /// The unit the Health app shows weight in.
  final WeightUnit unit;

  /// "Log weight" tapped, or `null` for no such button. The app passes it
  /// on the iPhone, where a weight can be saved to Health.
  final VoidCallback? onLogWeight;

  @override
  Widget build(BuildContext context) {
    final trend = formatWeight(trendKg, unit);
    final today = switch (todayKg) {
      final kg? => formatWeight(kg, unit),
      null => null,
    };
    final todayLine = today == null
        ? 'No reading today'
        : "Today's reading: ${today.value} ${today.unit}";
    final onLog = onLogWeight;
    return GlassCard(
      key: const Key('todayWeightCard'),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            container: true,
            label: 'Weight trend, ${trend.value} ${trend.unit}. $todayLine.',
            child: ExcludeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Weight trend', style: _labelStyle(context)),
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    spacing: 4,
                    children: [
                      Text(
                        trend.value,
                        key: const Key('todayWeightTrend'),
                        style: context.steadyType.metricValue,
                      ),
                      Text(trend.unit, style: _unitStyle(context)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    todayLine,
                    key: const Key('todayWeightReading'),
                    style: context.steadyType.body,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Smoothed over your last $healthHistoryDays days of '
                    'weigh-ins, so one day’s swing barely moves it.',
                    style: _captionStyle(context),
                  ),
                ],
              ),
            ),
          ),
          if (onLog != null) ...[
            const SizedBox(height: 12),
            SizedBox(
              height: 40,
              child: OutlineButton(
                key: const Key('todayLogWeight'),
                onPressed: onLog,
                child: const Center(child: Text('Log weight')),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// `MetricTile`'s label style, so the card reads as one of the metrics.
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
    fontSize: 12,
    color: context.steadyColors.textMuted,
  );
}

/// "Log weight" on Today when there's no [TodayWeightCard] to carry it (no
/// weight reading in the last 30 days, or none ever), so a weight can be
/// logged any day. iPhone only, like the weight card.
class TodayLogWeightCard extends StatelessWidget {
  /// Creates the card.
  const TodayLogWeightCard({required this.onLogWeight, super.key});

  /// "Log weight" tapped.
  final VoidCallback onLogWeight;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      key: const Key('todayLogWeightCard'),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      child: Row(
        spacing: 12,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              spacing: 4,
              children: [
                Text('Weight', style: TodayWeightCard._labelStyle(context)),
                Text(
                  'Log a weigh-in. It’s saved to Apple Health.',
                  style: TodayWeightCard._captionStyle(context),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 40,
            child: OutlineButton(
              key: const Key('todayLogWeight'),
              onPressed: onLogWeight,
              child: const Text('Log weight'),
            ),
          ),
        ],
      ),
    );
  }
}
