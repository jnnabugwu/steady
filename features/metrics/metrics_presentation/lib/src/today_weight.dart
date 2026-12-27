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
    final row = SteadyRow(
      label: 'Weight trend',
      detail:
          '$todayLine. The trend smooths out the last '
          '$healthHistoryDays days.',
      value: '${trend.value} ${trend.unit}',
      semanticsLabel: 'Weight trend, ${trend.value} ${trend.unit}. $todayLine.',
      divider: false,
    );
    return Column(
      key: const Key('todayWeightCard'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        row,
        if (onLog != null) _LogWeight(onPressed: onLog),
      ],
    );
  }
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
    return SteadyRow(
      key: const Key('todayLogWeightCard'),
      label: 'Weight',
      detail: 'Log a weigh-in. It’s saved to Apple Health.',
      trailing: _LogWeight(onPressed: onLogWeight),
      divider: false,
    );
  }
}

class _LogWeight extends StatelessWidget {
  const _LogWeight({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => SteadyLink(
    'Log weight',
    key: const Key('todayLogWeight'),
    onPressed: onPressed,
  );
}
