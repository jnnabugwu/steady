/// One metric over a week, a month, a year or all time (#345, #529):
/// Eaten, Burned or Steps, opened from its tile on Today or the Week tab.
///
/// The pure parts (the periods, the averages, the totals) are here, apart
/// from the screen (`metric_detail_module.dart`), so they're tested
/// directly. The days come from the same places as the Week tab: stored
/// rows (`metricRowsProvider`) merged with Apple Health read live
/// (`healthDayTotalsProvider`, `mergeLiveHealth`), in memory only, never
/// written to the store (App Store 5.1.3(ii)).
library;

import 'package:daily_metrics_domain/daily_metrics_domain.dart';
import 'package:failures/failures.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:metrics_domain/metrics_domain.dart';
import 'package:metrics_presentation/src/metric_format.dart';
import 'package:metrics_presentation/src/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:ui_kit/ui_kit.dart';

part 'metric_detail.g.dart';

/// The metrics with a detail screen, in the tiles' order. The name is the
/// route's path segment (`/metrics/steps`), so don't rename one.
enum MetricKind {
  /// Calories eaten.
  eaten('Eaten', 'cal', MetricAccent.caloriesEaten),

  /// Calories burned: active plus resting.
  burned('Burned', 'cal', MetricAccent.caloriesBurned),

  /// Steps.
  steps('Steps', 'steps', MetricAccent.steps);

  MetricKind(this.title, this.unit, this.accent);

  /// The screen's title, e.g. "Steps".
  final String title;

  /// The unit after a value, e.g. "kcal".
  final String unit;

  /// The metric's colour.
  final MetricAccent accent;

  /// [day]'s value for this metric, or `null` when it has none.
  int? read(DailyMetric day) => switch (this) {
    MetricKind.eaten => day.caloriesEaten,
    MetricKind.burned => caloriesBurned(day),
    MetricKind.steps => day.steps,
  };

  /// What to read from Apple Health for its year and all-time views.
  HealthHistoryKind get history => switch (this) {
    MetricKind.eaten => HealthHistoryKind.eaten,
    MetricKind.burned => HealthHistoryKind.burned,
    MetricKind.steps => HealthHistoryKind.steps,
  };

  /// The [MetricKind] named [name] (a route's path segment), or `null`.
  static MetricKind? byName(String name) {
    for (final kind in values) {
      if (kind.name == name) return kind;
    }
    return null;
  }
}

/// The day-by-day periods of a detail screen.
enum MetricRange {
  /// Seven days, Friday to Thursday.
  week(7),

  /// Thirty days, the same span as the Health window the Week tab reads.
  month(30);

  MetricRange(this.days);

  /// How many days one period covers.
  final int days;
}

/// How much a detail screen shows at once: its switch.
enum DetailRange {
  /// Seven days, Friday to Thursday ([MetricRange.week]).
  week('Week'),

  /// Thirty days ending today ([MetricRange.month]).
  month('Month'),

  /// Twelve months, up to today.
  year('Year'),

  /// From the first day with a value to today.
  all('All');

  DetailRange(this.label);

  /// The switch's word for it.
  final String label;

  /// The day-by-day period this shows, or `null` for
  /// a year and all time.
  MetricRange? get days => switch (this) {
    week => MetricRange.week,
    month => MetricRange.month,
    year || all => null,
  };
}

/// The calendar month holding [today] and the eleven before it, or [back]
/// years before that: from the first of a month to [today], or to the end
/// of a month.
({DateTime start, DateTime end}) metricYear(DateTime today, {int back = 0}) => (
  start: DateTime(today.year - back, today.month - 11),
  end: back == 0 ? today : DateTime(today.year - back, today.month + 1, 0),
);

/// One bar of a year or all-time chart: a month's or a year's daily average
/// over the `days` with a value, or `null` with none. `resting` is the
/// resting part of a burned average.
typedef MetricBucket = ({DateTime start, int? average, int resting, int days});

/// Whether an all-time chart from [first] to [today] has a bar a year: over
/// 24 months, a bar a month is too thin to tap.
bool metricBarsAreYears(DateTime first, DateTime today) =>
    (today.year - first.year) * 12 + today.month - first.month >= 24;

/// [kind]'s daily average in each calendar month from [start] to [end], or
/// each calendar year when [byYear], oldest first. Days with no value are
/// left out, never counted as 0.
List<MetricBucket> metricBuckets(
  MetricKind kind,
  List<DailyMetric> rows, {
  required DateTime start,
  required DateTime end,
  required bool byYear,
}) {
  DateTime bucketOf(DateTime d) => DateTime(d.year, byYear ? 1 : d.month);
  final sums = <DateTime, ({int total, int resting, int days})>{};
  for (final row in rows) {
    final value = kind.read(row);
    if (value == null) continue;
    final at = bucketOf(row.date);
    final sum = sums[at] ?? (total: 0, resting: 0, days: 0);
    sums[at] = (
      total: sum.total + value,
      resting: sum.resting + (row.caloriesBurnedBasal ?? 0),
      days: sum.days + 1,
    );
  }
  return [
    for (
      var d = bucketOf(start);
      !d.isAfter(end);
      d = byYear ? DateTime(d.year + 1) : DateTime(d.year, d.month + 1)
    )
      switch (sums[d]) {
        null => (start: d, average: null, resting: 0, days: 0),
        final s => (
          start: d,
          average: (s.total / s.days).round(),
          resting: kind == MetricKind.burned ? (s.resting / s.days).round() : 0,
          days: s.days,
        ),
      },
  ];
}

/// One period of a [MetricRange]: `days` calendar days from `start` to
/// `end`, both local midnight, oldest first.
typedef MetricPeriod = ({DateTime start, DateTime end, List<DateTime> days});

/// The period of [range] that holds [today], [back] periods before it (0
/// is the current one). A week is Friday to Thursday, the same week as
/// Today's week card (`weekStartFor`), so it can end after [today]; a month
/// is the 30 days ending on [today]. Calendar arithmetic, so a DST change
/// can't move a day.
MetricPeriod metricPeriod(MetricRange range, DateTime today, {int back = 0}) {
  final first = switch (range) {
    MetricRange.week => () {
      final start = weekStartFor(today);
      return DateTime(start.year, start.month, start.day - back * 7);
    }(),
    MetricRange.month => DateTime(
      today.year,
      today.month,
      today.day - back * 30 - 29,
    ),
  };
  final days = [
    for (var i = 0; i < range.days; i++)
      DateTime(first.year, first.month, first.day + i),
  ];
  return (start: days.first, end: days.last, days: days);
}

/// How many periods of [range] before the current one hold [day]: the
/// `back` that makes [metricPeriod] hold it. 0 for a [day] in the current
/// period, or after it. A week is the Friday–Thursday week holding [day]; a
/// month is a 30-day block ending [today]. Counted in calendar days (UTC
/// midnights), so a DST change can't move a day into the next period.
int metricPeriodsBack(MetricRange range, DateTime today, DateTime day) {
  int daysBetween(DateTime from, DateTime to) => DateTime.utc(
    to.year,
    to.month,
    to.day,
  ).difference(DateTime.utc(from.year, from.month, from.day)).inDays;
  final back = switch (range) {
    MetricRange.week =>
      daysBetween(weekStartFor(day), weekStartFor(today)) ~/ 7,
    MetricRange.month => daysBetween(day, today) ~/ 30,
  };
  return back < 0 ? 0 : back;
}

/// What a detail screen reads for [period]: the period itself, plus the
/// week before it on the week view (for "Week before"). Oldest first.
MetricPeriod metricReadWindow(MetricRange range, MetricPeriod period) {
  if (range == MetricRange.month) return period;
  final start = DateTime(
    period.start.year,
    period.start.month,
    period.start.day - 7,
  );
  final days = [
    for (var i = 0; i < 14; i++)
      DateTime(start.year, start.month, start.day + i),
  ];
  return (start: start, end: period.end, days: days);
}

/// The figures under a detail screen's chart, over the days that have a
/// value: a day with none (nothing logged) is left out, never counted as 0.
typedef MetricSummary = ({
  int? average,
  int total,
  int? highest,
  int? lowest,
  int daysWithValue,
});

/// The [MetricSummary] of [values] (one per day, `null` for none). Highest
/// and lowest are indexes into [values]; the first wins a tie.
MetricSummary summarizeMetric(List<int?> values) {
  var total = 0;
  var count = 0;
  int? highest;
  int? lowest;
  for (var i = 0; i < values.length; i++) {
    final v = values[i];
    if (v == null) continue;
    total += v;
    count++;
    if (highest == null || v > values[highest]!) highest = i;
    if (lowest == null || v < values[lowest]!) lowest = i;
  }
  return (
    average: count == 0 ? null : (total / count).round(),
    total: total,
    highest: highest,
    lowest: lowest,
    daysWithValue: count,
  );
}

/// The daily average of each of the last four weeks in [values] (one per
/// day, oldest first, at least 28), newest week first: each week's first
/// and last day and its average, `null` for a week with no value.
List<({DateTime start, DateTime end, int? average})> weekByWeek(
  List<DateTime> days,
  List<int?> values,
) {
  assert(days.length == values.length, 'One value per day.');
  assert(days.length >= 28, 'Four weeks need 28 days.');
  return [
    for (var w = 0; w < 4; w++)
      () {
        final end = days.length - w * 7;
        final start = end - 7;
        return (
          start: days[start],
          end: days[end - 1],
          average: summarizeMetric(values.sublist(start, end)).average,
        );
      }(),
  ];
}

/// The stored `DailyMetric` rows from [start] to [end] (local midnights,
/// inclusive), for a detail screen. The screen merges Apple Health in
/// itself, live, as the Week tab does.
///
/// An auto-dispose family (CLAUDE.md §4). A repository error arrives as a
/// typed [Failure] in `AsyncError`, without retrying.
@Riverpod(retry: _retryUnlessFailure)
Future<List<DailyMetric>> metricRows(
  Ref ref,
  DateTime start,
  DateTime end,
) async {
  final result = await ref
      .watch(metricsRepositoryProvider)
      .getRange(start, end);
  return switch (result) {
    Ok(:final value) => value,
    Err(:final failure) => throw failure,
  };
}

Duration? _retryUnlessFailure(int retryCount, Object error) =>
    error is Failure ? null : ProviderContainer.defaultRetry(retryCount, error);
