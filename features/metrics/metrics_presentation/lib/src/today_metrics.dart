import 'package:daily_metrics_domain/daily_metrics_domain.dart';
import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:metrics_presentation/src/live_health.dart';
import 'package:metrics_presentation/src/metric_detail.dart';
import 'package:metrics_presentation/src/metric_format.dart';
import 'package:metrics_presentation/src/providers.dart';
import 'package:metrics_presentation/src/today_weight.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

part 'today_metrics.g.dart';

/// A [Failure] was already mapped at the `_data` boundary (CLAUDE.md §9):
/// surface it at once instead of retrying.
Duration? _retryUnlessFailure(int retryCount, Object error) =>
    error is Failure ? null : ProviderContainer.defaultRetry(retryCount, error);

/// The seven calendar days ending on [day], oldest first, each at local
/// midnight. Calendar arithmetic, so a DST change can't shift a day.
List<DateTime> todayMetricsDates(DateTime day) => [
  for (var i = 6; i >= 0; i--) DateTime(day.year, day.month, day.day - i),
];

/// The stored `DailyMetric` rows for the seven days ending on [day]: the
/// Today screen's metric tiles (today's value plus the week's sparkline).
///
/// An auto-dispose family keyed on [day] (CLAUDE.md §4); callers pass local
/// midnight. One `getRange` read. A repository error arrives as a typed
/// [Failure] in `AsyncError`, without retrying. To reload (e.g. after a Cal
/// AI import), `ref.invalidate(todayMetricsProvider)`.
///
/// Stored rows only: Apple Health is merged in by [TodayMetricTiles], live
/// and in memory (`live_health.dart`).
@Riverpod(retry: _retryUnlessFailure)
Future<List<DailyMetric>> todayMetrics(Ref ref, DateTime day) async {
  assert(
    day == DateTime(day.year, day.month, day.day),
    'Key todayMetricsProvider on local midnight, not on $day.',
  );
  final dates = todayMetricsDates(day);
  final result = await ref
      .watch(metricsRepositoryProvider)
      .getRange(dates.first, dates.last);
  return switch (result) {
    Ok(:final value) => value,
    Err(:final failure) => throw failure,
  };
}

/// What Today's empty-metrics card says, for how the person gets their
/// calories eaten into Steady. The app picks it (from onboarding's answer);
/// this feature only owns the words.
enum TodayMetricsEmptyHint {
  /// Cal AI, or not known: points at logging with the +.
  calAiImport(
    'No metrics this week yet. Log a meal with + to see what you’ve '
    'eaten.',
  ),

  /// Another food app that writes to Apple Health: no PDF.
  healthApp(
    'No metrics this week yet. Calories eaten show up here once your food '
    'app writes them to Apple Health.',
  ),

  /// Just starting: no PDF, nothing asked of them.
  justStarting(
    'Nothing here yet this week. What you log and your steps show up here.',
  );

  TodayMetricsEmptyHint(this.text);

  /// The card's text.
  final String text;
}

/// The Today screen's metrics (#492): "So far today", with a row per metric
/// and its value for [date].
///
/// Eaten comes from Apple Health on the iPhone when another app logged it
/// there (Cal AI, #138), else from the stored rows (Cal AI PDFs), plus the
/// food logged in Steady (#199, [mergeLiveHealth]); burned and
/// steps from Apple Health. Health is read live on the iPhone
/// ([healthDayTotalsProvider], the same window the history reads) and never
/// stored (App Store 5.1.3(ii)).
/// Like the history's tiles, a metric with no value anywhere in the seven
/// days gets no row, so the Mac, which has no Health, shows only what it
/// has. A metric with values this week but none on [date] shows "—".
///
/// Below the tiles, a [TodayWeightCard] when Health has a weight reading in
/// the window (iPhone only): the smoothed trend, and today's reading.
///
/// With no metric and no weight reading this week, a short glass card says
/// so, in [emptyHint]'s words; a weight reading alone shows just the weight
/// card. Lays
/// itself out at full width with no outer padding; the app's Today screen
/// places it.
///
/// With [onLogWeight], "Log weight" is always there: on the weight card,
/// or, with no reading to show, on a small card of its own
/// ([TodayLogWeightCard]).
///
/// With [onConnectHealth], a "Connect Apple Health" pill sits under them.
/// This feature doesn't know whether Health has been asked for: the app
/// passes the callback only while it hasn't (CLAUDE.md §5's callback
/// pattern), and the callback asks.
class TodayMetricTiles extends ConsumerWidget {
  /// Creates the tiles for [date] (normalized to midnight).
  const TodayMetricTiles({
    required this.date,
    this.onConnectHealth,
    this.onLogWeight,
    this.onOpenMetric,
    this.emptyHint = TodayMetricsEmptyHint.calAiImport,
    super.key,
  });

  /// The day the tiles' values are for, normally today.
  final DateTime date;

  /// "Connect Apple Health" tapped, or `null` for no such action.
  final VoidCallback? onConnectHealth;

  /// The weight card's "Log weight" tapped, or `null` for no such button
  /// (the Mac, where nothing can be saved to Health).
  final VoidCallback? onLogWeight;

  /// A tile was tapped (#345): open that metric's week and month, or
  /// `null` for tiles that aren't buttons.
  final ValueChanged<MetricKind>? onOpenMetric;

  /// What the empty-week card says.
  final TodayMetricsEmptyHint emptyHint;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final day = DateTime(date.year, date.month, date.day);
    final stored = ref.watch(todayMetricsProvider(day));
    final window = healthHistoryWindow(day);
    // `.value` is null while loading and on error: the stored values show
    // without Health rather than waiting on, or failing with, it.
    final health =
        ref.watch(healthDayTotalsProvider(window.start, window.end)).value ??
        const <DateTime, HealthDayTotals>{};
    final weight = _weightCard(ref, day, health);

    // Three tiles' skeleton on the first read; a re-read (a resume, a new
    // day, a sync) keeps the tiles under the bar (docs/ux_practices.md,
    // "Loading").
    return SteadyLoading(
      loading: stored.isLoading,
      label: "Loading today's metrics",
      // In the gap above the title.
      barOffset: SteadyLoading.barOffsetInPadding(12),
      // With the "Connect Apple Health" pill's place under it when the pill
      // will show, so it doesn't push Today down when the read ends.
      skeleton: Column(
        key: const Key('todayMetricsSkeleton'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          const Padding(
            padding: EdgeInsets.only(bottom: 4),
            child: SteadySectionTitle(_title),
          ),
          for (var i = 0; i < _TodayMetric.values.length; i++)
            const SizedBox(
              height: _rowSkeletonHeight,
              child: Align(
                alignment: Alignment.centerLeft,
                child: SteadySkeleton.line(height: 14),
              ),
            ),
          if (onConnectHealth != null)
            const SteadySkeleton.box(
              height: _connectHealthHeight,
              radius: _connectHealthHeight / 2,
            ),
        ],
      ),
      child: _titled(switch (stored) {
        AsyncValue(:final error?) => _Message(
          key: const Key('todayMetricsError'),
          text: error is Failure
              ? "Couldn't load today's metrics: ${error.message}"
              : "Couldn't load today's metrics.",
          // A Failure isn't retried automatically, so a transient store
          // error would otherwise stay up until something else invalidates.
          onRetry: () => ref.invalidate(todayMetricsProvider(day)),
        ),
        AsyncValue(:final value?) => _withConnectHealth(
          context,
          _withLogWeight(switch ((
            _rows(context, day, mergeLiveHealth(value, health)),
            weight,
          )) {
            // A weight reading is a metric too: no "No metrics" card above it.
            (null, null) => _Message(
              key: const Key('todayMetricsEmpty'),
              text: emptyHint.text,
            ),
            (final tiles?, null) => tiles,
            (null, final weight?) => weight,
            (final tiles?, final weight?) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [tiles, weight],
            ),
          }, hasWeightCard: weight != null),
        ),
        _ => null,
      }),
    );
  }

  static const _title = 'So far today';

  static Widget? _titled(Widget? content) => content == null
      ? null
      : Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 4,
          children: [const SteadySectionTitle(_title), content],
        );

  /// A [SteadyRow]'s height less the skeleton's spacing.
  static const double _rowSkeletonHeight = 36;

  /// A row per metric with a value this week, or `null` with none.
  Widget? _rows(BuildContext context, DateTime day, List<DailyMetric> metrics) {
    final week = _weekOf(day, metrics);
    final shown = [
      for (final metric in _TodayMetric.values)
        if (metric.hasAny(week)) metric,
    ];
    if (shown.isEmpty) return null;
    final open = onOpenMetric;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final metric in shown)
          _row(
            context,
            metric,
            switch (week.last) {
              final today? => metric.read(today),
              null => null,
            },
            onPressed: open == null ? null : () => open(metric.kind),
            divider: metric != shown.last,
          ),
      ],
    );
  }

  static Widget _row(
    BuildContext context,
    _TodayMetric metric,
    int? today, {
    required VoidCallback? onPressed,
    required bool divider,
  }) {
    final unit = metric.unit == null ? '' : ' cal';
    final value = today == null ? '—' : '${formatThousands(today)}$unit';
    return SteadyRow(
      key: Key('todayTile_${metric.name}'),
      label: metric.label,
      value: value,
      valueColor: metric.accent.colorIn(context.steadyColors),
      onPressed: onPressed,
      divider: divider,
      semanticsLabel: today == null
          ? '${metric.label}, nothing today'
          : '${metric.label}, $value',
    );
  }

  /// The "Connect Apple Health" pill's height.
  static const double _connectHealthHeight = 44;

  /// The weight card, or `null` with no reading in [health] or while the
  /// unit is still loading. A unit that fails to load (e.g. before the
  /// permission sheet) falls back to kilograms rather than hiding weight.
  Widget? _weightCard(
    WidgetRef ref,
    DateTime day,
    Map<DateTime, HealthDayTotals> health,
  ) {
    // Only with a reading somewhere in the window, which shows weight access
    // was granted: then a `null` today really is "No reading today", not
    // access withheld (see `HealthKitRepository.dailyTotals`).
    final trendKg = weightTrendKg(health.values);
    if (trendKg == null) return null;
    final unit = ref.watch(healthWeightUnitProvider);
    final resolved = unit.hasError ? WeightUnit.kilograms : unit.value;
    if (resolved == null) return null;
    return TodayWeightCard(
      trendKg: trendKg,
      todayKg: health[day]?.weightKg,
      unit: resolved,
      onLogWeight: onLogWeight,
    );
  }

  /// [content], with a "Log weight" card under it when [onLogWeight] is set
  /// and there's no weight card to carry the button: no reading in the
  /// last 30 days, or none ever. So a weight can be logged every day.
  Widget _withLogWeight(Widget content, {required bool hasWeightCard}) {
    final onLog = onLogWeight;
    if (hasWeightCard || onLog == null) return content;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        content,
        TodayLogWeightCard(onLogWeight: onLog),
      ],
    );
  }

  /// [content], with the "Connect Apple Health" pill under it when
  /// [onConnectHealth] is set.
  Widget _withConnectHealth(BuildContext context, Widget content) {
    final onConnect = onConnectHealth;
    if (onConnect == null) return content;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        content,
        SizedBox(
          height: _connectHealthHeight,
          child: Button(
            key: const Key('todayConnectHealth'),
            style: _Message._glassPillStyle(context),
            alignment: Alignment.center,
            leading: const Icon(LucideIcons.heartPulse, size: 16),
            onPressed: onConnect,
            child: const Text(
              'Connect Apple Health',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ],
    );
  }
}

/// The Story card's tile row for [day], from the seven days of [metrics]
/// ending on it (stored rows already merged with Apple Health, `mergeLiveHealth`), or
/// `null` when no included metric has a value that week.
///
/// [eaten] and [health] (burned and steps) choose which tiles may show:
/// the Story share card leaves out what the person switched off. With
/// [keepSlots], the row keeps three equal slots whatever shows, as on Today,
/// so a tile keeps its width; without it, the tiles share the row.
///
Widget? todayMetricTileRow(
  DateTime day,
  List<DailyMetric> metrics, {
  bool eaten = true,
  bool health = true,
  bool keepSlots = true,
}) {
  final week = _weekOf(day, metrics);
  final tiles = [
    for (final metric in _TodayMetric.values)
      if (metric == _TodayMetric.eaten ? eaten : health)
        if (metric.hasAny(week)) _tile(metric, week),
  ];
  if (tiles.isEmpty) return null;
  final slots = keepSlots ? 3 : tiles.length;
  return Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 8,
    children: [
      for (var i = 0; i < slots; i++)
        Expanded(child: i < tiles.length ? tiles[i] : const SizedBox()),
    ],
  );
}

/// The seven days ending on [day], oldest first, each its row or `null`.
List<DailyMetric?> _weekOf(DateTime day, List<DailyMetric> metrics) {
  final byDay = {
    for (final d in metrics) DateTime(d.date.year, d.date.month, d.date.day): d,
  };
  return [for (final d in todayMetricsDates(day)) byDay[d]];
}

Widget _tile(_TodayMetric metric, List<DailyMetric?> week) {
  final values = [
    for (final d in week)
      if (d == null) null else metric.read(d),
  ];
  final today = values.last;
  return MetricTile(
    key: Key('todayTile_${metric.name}'),
    label: metric.label,
    value: today == null ? '—' : formatThousands(today),
    unit: today == null ? null : metric.unit,
    accent: metric.accent,
    showSparkline: false,
    semanticLabel: today == null ? '${metric.label}, nothing today' : null,
  );
}

/// The Today tiles' metrics, in the artboard's order.
enum _TodayMetric {
  eaten('Eaten', 'kcal', MetricAccent.caloriesEaten),
  burned('Burned', 'kcal', MetricAccent.caloriesBurned),
  steps('Steps', null, MetricAccent.steps);

  _TodayMetric(this.label, this.unit, this.accent);

  final String label;
  final String? unit;
  final MetricAccent accent;

  int? read(DailyMetric day) => kind.read(day);

  /// Whether any of [week]'s days has a value.
  bool hasAny(List<DailyMetric?> week) =>
      week.any((d) => d != null && read(d) != null);

  /// The detail screen this tile opens.
  MetricKind get kind => switch (this) {
    _TodayMetric.eaten => MetricKind.eaten,
    _TodayMetric.burned => MetricKind.burned,
    _TodayMetric.steps => MetricKind.steps,
  };
}

/// A short glass card in place of the tiles, with a Retry pill when
/// [onRetry] is given.
class _Message extends StatelessWidget {
  const _Message({required this.text, this.onRetry, super.key});

  final String text;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => GlassCard(
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        Text(text, style: context.steadyType.body),
        if (onRetry case final onRetry?)
          SizedBox(
            height: 44,
            child: Button(
              key: const Key('todayMetricsRetry'),
              style: _glassPillStyle(context),
              alignment: Alignment.center,
              onPressed: onRetry,
              child: const Text(
                'Retry',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              ),
            ),
          ),
      ],
    ),
  );

  /// The Pass 02 secondary pill, as on the history's error state.
  static AbstractButtonStyle _glassPillStyle(BuildContext context) =>
      const ButtonStyle.secondary()
          .withBackgroundColor(
            color: context.steadyColors.glassControlFill,
            hoverColor: context.steadyColors.glassControlBorder,
          )
          .withBorder(
            border: Border.all(color: context.steadyColors.glassControlBorder),
          );
}
