/// The weekly recap (#453, #455): how last week went, on its own page over
/// the tabs, on Friday and Saturday only (`WeeklyRecapRoute`). Last week's
/// stack and promise, its averages, and weight from Friday to Friday.
///
/// It composes what the features already own (CLAUDE.md §2–3), so it lives
/// in the app layer, like the Today screen: checkin's [CairnWeekSummary] and
/// the promise, and metrics' [RecapAverageTiles] and [RecapWeightCard].
/// Apple Health is read live, over the window Today reads, and never stored
/// (App Store 5.1.3(ii)).
library;

import 'package:checkin_presentation/checkin_presentation.dart';
import 'package:daily_metrics_domain/daily_metrics_domain.dart';
import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:metrics_presentation/metrics_presentation.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// The recap page. Knows nothing about routes: the callbacks say what was
/// tapped, and `app_router.dart` decides where that goes.
class WeeklyRecapPage extends ConsumerWidget {
  /// Creates the page.
  const WeeklyRecapPage({
    required this.onClosed,
    required this.onOpenMetric,
    required this.onLogWeight,
    super.key,
  });

  /// The back button was tapped.
  final VoidCallback onClosed;

  /// An average's tile was tapped: the metric, and the recap's first day.
  final void Function(MetricKind metric, DateTime week) onOpenMetric;

  /// "Log today's weight" was tapped.
  final VoidCallback onLogWeight;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(checkInTodayProvider);
    final week = recapWeek(today);
    final window = healthHistoryWindow(today);

    final stack = ref.watch(weekCardControllerProvider(week.start));
    final rows = ref.watch(metricRowsProvider(week.start, week.end));
    final health = ref.watch(healthDayTotalsProvider(window.start, window.end));
    final unit = ref.watch(healthWeightUnitProvider);
    final promises = ref.watch(promiseSupportAvailableProvider)
        ? ref.watch(weekPromiseControllerProvider(week.start))
        : null;
    // Only the first read waits for everything, so the page arrives whole. A
    // failed read counts as an answer: the rest still shows.
    final waiting = [
      stack,
      rows,
      health,
      unit,
      ?promises,
    ].any((read) => !read.hasValue && !read.hasError);
    final loading =
        waiting || stack.isLoading || rows.isLoading || health.isLoading;

    return Scaffold(
      child: SafeArea(
        child: ListView(
          key: const Key('weeklyRecapScroll'),
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
          children: [
            _Header(week: week, onClosed: onClosed),
            const SizedBox(height: 18),
            SteadyLoading(
              loading: loading,
              label: 'Loading your recap',
              skeleton: const _RecapSkeleton(),
              child: waiting
                  ? null
                  : switch (stack) {
                      AsyncValue(:final error?) => _RecapError(
                        message: error is Failure
                            ? "Couldn't load last week: ${error.message}"
                            : "Couldn't load last week.",
                        onRetry: () => ref
                          ..invalidate(weekCardControllerProvider(week.start))
                          ..invalidate(
                            metricRowsProvider(week.start, week.end),
                          ),
                      ),
                      AsyncValue(:final value?) => _content(
                        today: today,
                        week: week,
                        stack: value,
                        promise: promises?.value?.current?.text,
                        // Without the stored days an average could leave out
                        // an import, so there are no tiles rather than wrong
                        // ones.
                        days: rows.hasError
                            ? const []
                            : mergeLiveHealth(
                                rows.value ?? const [],
                                health.value ?? const {},
                              ),
                        health: health.value ?? const {},
                        unit: unit.value,
                      ),
                      _ => null,
                    },
            ),
          ],
        ),
      ),
    );
  }

  Widget _content({
    required DateTime today,
    required MetricPeriod week,
    required WeekCardData stack,
    required String? promise,
    required List<DailyMetric> days,
    required Map<DateTime, HealthDayTotals> health,
    required WeightUnit? unit,
  }) {
    final weight = recapWeight(weightReadings(health), today);
    final hasAverages = MetricKind.values.any(
      (kind) => averageOver(kind, week.days, days) != null,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        GlassCard(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (promise != null) ...[
                MergeSemantics(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 4,
                    children: [
                      Text(
                        'Last week I promised'.toUpperCase(),
                        semanticsLabel: 'Last week I promised',
                        style: SteadyType.eyebrow,
                      ),
                      Text(
                        promise,
                        key: const Key('recapPromise'),
                        style: SteadyType.cardTitle,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
              ],
              CairnWeekSummary(
                data: stack,
                today: today,
                promised: promise != null,
                showHeading: false,
                // The calories-eaten rule (#199), as on Today's stack.
                liveCaloriesEaten: {
                  for (final MapEntry(key: day, value: totals)
                      in health.entries)
                    day: ?totals.caloriesEatenOther,
                },
                addedCaloriesEaten: {
                  for (final MapEntry(key: day, value: totals)
                      in health.entries)
                    day: ?totals.caloriesEatenSteady,
                },
              ),
            ],
          ),
        ),
        if (hasAverages)
          RecapAverageTiles(
            week: week,
            days: days,
            onOpenMetric: (metric) => onOpenMetric(metric, week.start),
          ),
        // Never a weight in a unit that isn't the person's.
        if (weight != null && unit != null)
          RecapWeightCard(
            weight: weight,
            today: today,
            unit: unit,
            onLogWeight: onLogWeight,
          ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            spacing: 4,
            children: [
              Text(
                'That was last week. This one matters more.',
                textAlign: TextAlign.center,
                style: SteadyType.body.copyWith(
                  fontWeight: FontWeight.w600,
                  color: SteadyColors.accentTeal,
                ),
              ),
              Text(
                'This recap is here through Saturday.',
                textAlign: TextAlign.center,
                style: SteadyType.body.copyWith(
                  fontSize: 13,
                  color: SteadyColors.textTertiary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.week, required this.onClosed});

  final MetricPeriod week;
  final VoidCallback onClosed;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 14,
    children: [
      GlassIconButton(
        key: const Key('recapBack'),
        icon: LucideIcons.chevronLeft,
        semanticLabel: 'Back',
        onPressed: onClosed,
      ),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 2,
          children: [
            Semantics(
              header: true,
              child: Text(
                'Weekly recap',
                style: SteadyType.headline.copyWith(fontSize: 26),
              ),
            ),
            Text(
              recapWeekLabel(week),
              key: const Key('recapWeek'),
              style: SteadyType.body.copyWith(
                fontSize: 13,
                height: 1.3,
                color: SteadyColors.accentTeal,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

class _RecapError extends StatelessWidget {
  const _RecapError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => GlassCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        Text(message, style: SteadyType.body),
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: OutlineButton(
            key: const Key('recapRetry'),
            onPressed: onRetry,
            child: const Center(child: Text('Try again')),
          ),
        ),
      ],
    ),
  );
}

/// The page's shape while it's first read: the stack's card, three tiles
/// and the weight card.
class _RecapSkeleton extends StatelessWidget {
  const _RecapSkeleton();

  @override
  Widget build(BuildContext context) => const Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 12,
    children: [
      SteadySkeleton.box(height: 220, radius: SteadyRadii.card),
      Row(
        spacing: 8,
        children: [
          Expanded(child: SteadySkeleton.box(height: 76)),
          Expanded(child: SteadySkeleton.box(height: 76)),
          Expanded(child: SteadySkeleton.box(height: 76)),
        ],
      ),
      SteadySkeleton.box(height: 130, radius: SteadyRadii.card),
    ],
  );
}
