/// Weight over a week, a month, a year or all time (#351, #529): the pure
/// parts of the Weight screen and of the Week tab's weight row and chips.
///
/// Weight is Apple Health's, read live and never stored (App Store
/// 5.1.3(ii)): a day's `HealthDayTotals.weightKg`, its latest reading.
/// Everything here works in kilograms and the screens convert for display
/// (`formatWeight`), so the same numbers give the same shape in any unit.
///
/// No targets, no "up is bad": a change is a signed number and nothing else
/// (product overview, "Explicit non-goals").
library;

import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:metrics_presentation/src/metric_detail.dart';
import 'package:metrics_presentation/src/metric_format.dart';
import 'package:metrics_presentation/src/weekly_recap.dart';

/// How many days before a period the Weight screen looks for the weigh-in
/// its change is measured from.
const int weightLookbackDays = 30;

/// One day's latest weigh-in, in kilograms.
typedef WeightReading = HealthWeighIn;

/// The first and last day a year or all-time chart covers.
typedef WeightSpan = ({DateTime start, DateTime end});

/// The twelve months ending on [today], or [back] years before that. One
/// starts the day after the one before it ends.
WeightSpan weightYear(DateTime today, {int back = 0}) => (
  start: DateTime(today.year - back - 1, today.month, today.day + 1),
  end: DateTime(today.year - back, today.month, today.day),
);

/// The weigh-ins in [readings] from [span]'s first day to its last.
List<WeightReading> weighInsIn(List<WeightReading> readings, WeightSpan span) =>
    [
      for (final r in readings)
        if (!r.day.isBefore(span.start) && !r.day.isAfter(span.end)) r,
    ];

/// A month's or a year's average weigh-in, by its first day.
typedef WeightAverage = ({DateTime start, double averageKg});

/// The average weigh-in of each calendar month in [readings], or of each
/// calendar year when [byYear], newest first. One with no weigh-ins is left
/// out.
List<WeightAverage> weightAverages(
  List<WeightReading> readings, {
  required bool byYear,
}) {
  final groups = <DateTime, List<double>>{};
  for (final r in readings) {
    final start = DateTime(r.day.year, byYear ? 1 : r.day.month);
    (groups[start] ??= []).add(r.kg);
  }
  return [
    for (final MapEntry(:key, :value) in groups.entries)
      (start: key, averageKg: value.reduce((a, b) => a + b) / value.length),
  ]..sort((a, b) => b.start.compareTo(a.start));
}

/// The weigh-ins in [health], oldest first. A day without a weight reading
/// is left out.
List<WeightReading> weightReadings(Map<DateTime, HealthDayTotals> health) {
  final readings = <WeightReading>[
    for (final MapEntry(:key, :value) in health.entries)
      if (value.weightKg case final kg?)
        (day: DateTime(key.year, key.month, key.day), kg: kg),
  ]..sort((a, b) => a.day.compareTo(b.day));
  return readings;
}

/// What the Weight screen reads for [period]: the period, with
/// [weightLookbackDays] before it for its change and, on the week view, the
/// week before's average. Oldest first.
({DateTime start, DateTime end}) weightReadWindow(MetricPeriod period) => (
  start: DateTime(
    period.start.year,
    period.start.month,
    period.start.day - weightLookbackDays,
  ),
  end: period.end,
);

/// One value per day of [days]: that day's weigh-in in kilograms, or `null`
/// for a day with none.
List<double?> weightsOn(List<DateTime> days, List<WeightReading> readings) {
  final byDay = {for (final r in readings) r.day: r.kg};
  return [for (final d in days) byDay[DateTime(d.year, d.month, d.day)]];
}

/// The figures under the Weight chart, over the days with a weigh-in.
/// Indexes are into the period's days; the first wins a tie, and
/// `latest` is the last day with a weigh-in.
typedef WeightSummary = ({int count, int? latest, int? highest, int? lowest});

/// The [WeightSummary] of [values] (one per day, `null` for no weigh-in).
WeightSummary summarizeWeight(List<double?> values) {
  var count = 0;
  int? latest;
  int? highest;
  int? lowest;
  for (var i = 0; i < values.length; i++) {
    final v = values[i];
    if (v == null) continue;
    count++;
    latest = i;
    if (highest == null || v > values[highest]!) highest = i;
    if (lowest == null || v < values[lowest]!) lowest = i;
  }
  return (count: count, latest: latest, highest: highest, lowest: lowest);
}

/// How much weight changed: the latest reading against an earlier one.
typedef WeightChange = ({double deltaKg, DateTime since});

/// [latestKg] against the last weigh-in in [readings] strictly before
/// [before], or `null` when there is none. [readings] oldest first.
WeightChange? weightChangeBefore(
  List<WeightReading> readings,
  DateTime before, {
  required double latestKg,
}) {
  final start = DateTime(before.year, before.month, before.day);
  WeightReading? earlier;
  for (final r in readings) {
    if (r.day.isBefore(start)) earlier = r;
  }
  if (earlier == null) return null;
  return (deltaKg: latestKg - earlier.kg, since: earlier.day);
}

/// The average of the weigh-ins in [values], or `null` with none.
double? averageWeight(List<double?> values) {
  final present = values.whereType<double>().toList();
  if (present.isEmpty) return null;
  return present.reduce((a, b) => a + b) / present.length;
}

/// One of the last four weeks on the month view: its first and last day,
/// its average weigh-in and how many days had one.
typedef WeightWeek = ({
  DateTime start,
  DateTime end,
  double? averageKg,
  int count,
});

/// The last four weeks of [values] (one per day of [days], oldest first, at
/// least 28), newest week first.
List<WeightWeek> weightWeekByWeek(List<DateTime> days, List<double?> values) {
  assert(days.length == values.length, 'One value per day.');
  assert(days.length >= 28, 'Four weeks need 28 days.');
  return [
    for (var w = 0; w < 4; w++)
      () {
        final end = days.length - w * 7;
        final slice = values.sublist(end - 7, end);
        return (
          start: days[end - 7],
          end: days[end - 1],
          averageKg: averageWeight(slice),
          count: slice.whereType<double>().length,
        );
      }(),
  ];
}

/// The Week tab's weight row: the latest weigh-in, and its change since last
/// Friday's, or the closest to it.
typedef WeightRowFigures = ({WeightReading latest, WeightChange? change});

/// The figures for the Week tab's weight row on [today], from [readings]
/// (oldest first), or `null` with no weigh-in. The change is measured from
/// where the weekly recap measures it ([recapStartWeighIn]), so the two
/// agree; `null` when there's none, or it's the latest weigh-in itself.
WeightRowFigures? weightRowFigures(
  List<WeightReading> readings,
  DateTime today,
) {
  if (readings.isEmpty) return null;
  final latest = readings.last;
  final from = recapStartWeighIn(readings, today);
  return (
    latest: latest,
    change: from == null || from.day == latest.day
        ? null
        : (deltaKg: latest.kg - from.kg, since: from.day),
  );
}

/// [deltaKg] as a signed change in [unit]'s terms, one decimal: `−1.2` and
/// `+0.4`, in kilograms for [WeightUnit.kilograms] and pounds otherwise
/// (stones show a change in pounds). A change that rounds to nothing is
/// `0.0` with no sign, and the caller says "Same".
({String value, String unit, bool zero}) formatWeightChange(
  double deltaKg,
  WeightUnit unit,
) {
  final inKg = unit == WeightUnit.kilograms;
  final amount = inKg ? deltaKg : deltaKg * poundsPerKilogram;
  final text = amount.abs().toStringAsFixed(1);
  final zero = text == '0.0';
  final sign = zero ? '' : (amount < 0 ? '−' : '+');
  return (value: '$sign$text', unit: inKg ? 'kg' : 'lb', zero: zero);
}
