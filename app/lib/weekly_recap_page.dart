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

/// The recap's days: [stack]'s stored days with Apple Health's values
/// ([mergeLiveHealth], which takes burned energy and steps from Health
/// alone). From the week card's own read, so whatever refreshes the stack (a
/// check-in, an import, a sync) refreshes the averages too. In memory only.
List<DailyMetric> recapDays(
  WeekCardData stack,
  Map<DateTime, HealthDayTotals> health,
) => mergeLiveHealth([
  for (final day in stack.days)
    DailyMetric(
      date: day.date,
      caloriesEaten: day.caloriesEaten,
      loggingStatus: day.status,
    ),
], health);

/// The recap page. Knows nothing about routes: the callbacks say what was
/// tapped, and `app_router.dart` decides where that goes.
class WeeklyRecapPage extends ConsumerWidget {
  /// Creates the page.
  const WeeklyRecapPage({
    required this.onClosed,
    required this.onOpenMetric,
    required this.onLogWeight,
    required this.onShareLastWeek,
    super.key,
  });

  /// The back button was tapped.
  final VoidCallback onClosed;

  /// An average's tile was tapped: the metric, and the recap's first day.
  final void Function(MetricKind metric, DateTime week) onOpenMetric;

  /// "Log today's weight" was tapped.
  final VoidCallback onLogWeight;

  /// "Share last week" was tapped, with the recap's last day: the same call
  /// Today's "Share last week" makes, so both open the same picture.
  final ValueChanged<DateTime> onShareLastWeek;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(checkInTodayProvider);
    final week = recapWeek(today);
    final window = healthHistoryWindow(today);

    final stack = ref.watch(weekCardControllerProvider(week.start));
    final health = ref.watch(healthDayTotalsProvider(window.start, window.end));
    final unit = ref.watch(healthWeightUnitProvider);
    final promises = ref.watch(promiseSupportAvailableProvider)
        ? ref.watch(weekPromiseControllerProvider(week.start))
        : null;
    // Only the first read waits for everything, so the page arrives whole. A
    // failed read counts as an answer: the rest still shows.
    final waiting = [
      stack,
      health,
      unit,
      ?promises,
    ].any((read) => !read.hasValue && !read.hasError);
    final loading = waiting || stack.isLoading || health.isLoading;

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
                        onRetry: () => ref.invalidate(
                          weekCardControllerProvider(week.start),
                        ),
                      ),
                      AsyncValue(:final value?) => _content(
                        context,
                        today: today,
                        week: week,
                        stack: value,
                        promise: promises?.value?.current?.text,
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

  Widget _content(
    BuildContext context, {
    required DateTime today,
    required MetricPeriod week,
    required WeekCardData stack,
    required String? promise,
    required Map<DateTime, HealthDayTotals> health,
    required WeightUnit? unit,
  }) {
    final weight = recapWeight(weightReadings(health), today);
    final days = recapDays(stack, health);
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
                        style: context.steadyType.eyebrow,
                      ),
                      Text(
                        promise,
                        key: const Key('recapPromise'),
                        style: context.steadyType.cardTitle,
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
                style: context.steadyType.body.copyWith(
                  fontWeight: FontWeight.w600,
                  color: context.steadyColors.accentTeal,
                ),
              ),
              Text(
                'This recap is here through Saturday.',
                textAlign: TextAlign.center,
                style: context.steadyType.body.copyWith(
                  fontSize: 13,
                  color: context.steadyColors.textTertiary,
                ),
              ),
            ],
          ),
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: PrimaryButton(
            key: const Key('recapShareLastWeek'),
            onPressed: () => onShareLastWeek(week.end),
            alignment: Alignment.center,
            // Beside the words: `leading` would sit at the far edge.
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 8,
              children: [
                Icon(LucideIcons.share, size: 16),
                Flexible(child: Text('Share last week')),
              ],
            ),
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
                style: context.steadyType.headline.copyWith(fontSize: 26),
              ),
            ),
            Text(
              recapWeekLabel(week),
              key: const Key('recapWeek'),
              style: context.steadyType.body.copyWith(
                fontSize: 13,
                height: 1.3,
                color: context.steadyColors.accentTeal,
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
        Text(message, style: context.steadyType.body),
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
