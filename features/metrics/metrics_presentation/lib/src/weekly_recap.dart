/// The weekly recap's numbers (#453): the last finished Friday–Thursday
/// week's averages, and how weight moved from Friday to Friday.
///
/// Pure, so the recap page and the shared picture can't disagree: both read
/// these. The days are stored rows merged with Apple Health read live
/// (`mergeLiveHealth`) and the weigh-ins are Apple Health's
/// (`weightReadings`), in memory only, never written to the store (App Store
/// 5.1.3(ii)).
library;

import 'package:daily_metrics_domain/daily_metrics_domain.dart';
import 'package:metrics_domain/metrics_domain.dart';
import 'package:metrics_presentation/src/metric_detail.dart';
import 'package:metrics_presentation/src/weight_detail.dart';

/// The week the recap on [today] looks back on: the last Friday–Thursday
/// week that has finished, the one before `weekStartFor(today)`. Seven local
/// midnights, oldest first.
MetricPeriod recapWeek(DateTime today) =>
    metricPeriod(MetricRange.week, today, back: 1);

/// The days of [today]'s Friday–Thursday week that have finished, oldest
/// first: Friday up to yesterday, none on a Friday. [today] is left out of
/// the Week tab's averages, since half a day pulls them down.
List<DateTime> finishedDaysThisWeek(DateTime today) => [
  for (final day in metricPeriod(MetricRange.week, today).days)
    if (day.isBefore(_midnight(today))) day,
];

/// Whether [today] is a day the recap shows: Friday or Saturday, the first
/// two days of the new week. After that the new week matters more.
bool isRecapDay(DateTime today) =>
    today.weekday == DateTime.friday || today.weekday == DateTime.saturday;

/// Whether [days] (any order) say anything about [week]: a check-in, or
/// calories eaten, burned or steps on one of its days. A week with nothing
/// has no recap.
bool hasRecap(MetricPeriod week, List<DailyMetric> days) => _within(
  week.days,
  days,
).any((d) => d.loggingStatus != null || _hasMetric(d));

bool _hasMetric(DailyMetric day) =>
    MetricKind.values.any((kind) => kind.read(day) != null);

/// An average, and how many days it covers.
typedef MetricAverage = ({int value, int days});

/// [kind]'s average over the days of [week] in [days] that have a value, or
/// `null` when none has: a missing day is never a zero.
MetricAverage? averageOver(
  MetricKind kind,
  List<DateTime> week,
  List<DailyMetric> days,
) {
  final values = [for (final d in _within(week, days)) ?kind.read(d)];
  if (values.isEmpty) return null;
  final sum = values.reduce((a, b) => a + b);
  return (value: (sum / values.length).round(), days: values.length);
}

Iterable<DailyMetric> _within(List<DateTime> week, List<DailyMetric> days) {
  final wanted = {for (final d in week) _midnight(d)};
  return days.where((d) => wanted.contains(_midnight(d.date)));
}

/// How weight moved over the recap: from last Friday to this Friday, or the
/// nearest there is to that.
typedef RecapWeight = ({
  /// The first Friday's weigh-in, or the closest to it; `null` when the only
  /// weigh-in there is to show is [to], so there's no change to give.
  WeightReading? from,

  /// The second Friday's weigh-in, or the latest.
  WeightReading to,

  /// Whether [from] is from the first Friday itself.
  bool fromIsFriday,

  /// Whether [to] is from the second Friday itself.
  bool toIsFriday,
});

/// The [RecapWeight] for the recap on [today], from [readings] (any order),
/// or `null` with no weigh-in. Weigh-ins after [today] are ignored.
///
/// - **To:** this Friday's weigh-in, else the latest.
/// - **From:** last Friday's weigh-in, else the closest to it
///   ([recapStartWeighIn]). `null` when there's none, or when that's the same
///   weigh-in as `to`: there's nothing to compare.
RecapWeight? recapWeight(List<WeightReading> readings, DateTime today) {
  final now = _midnight(today);
  final known = [
    for (final r in readings)
      if (!_midnight(r.day).isAfter(now)) r,
  ]..sort((a, b) => a.day.compareTo(b.day));
  if (known.isEmpty) return null;

  final thisFriday = weekStartFor(now);
  final lastFriday = recapWeek(now).start;
  final from = recapStartWeighIn(known, now);
  var to = known.last;
  for (final r in known) {
    if (_midnight(r.day) == thisFriday) to = r;
  }
  return (
    from: from?.day == to.day ? null : from,
    to: to,
    fromIsFriday: from != null && _midnight(from.day) == lastFriday,
    toIsFriday: _midnight(to.day) == thisFriday,
  );
}

/// Where the recap on [today] measures weight from: last Friday's weigh-in in
/// [readings] (oldest first), else the closest to it on either side, the
/// earlier one on a tie. Never one from this week, which is where the change
/// ends: with only older weigh-ins and today's, it's the newest older one.
WeightReading? recapStartWeighIn(List<WeightReading> readings, DateTime today) {
  final thisFriday = weekStartFor(today);
  final lastFriday = recapWeek(today).start;
  WeightReading? closest;
  for (final r in readings) {
    if (!_midnight(r.day).isBefore(thisFriday)) continue;
    // Oldest first and strictly closer, so the earlier one wins a tie.
    if (closest == null ||
        _daysApart(r.day, lastFriday) < _daysApart(closest.day, lastFriday)) {
      closest = r;
    }
  }
  return closest;
}

/// How much [weight] changed, in kilograms, or `null` with one weigh-in.
double? recapWeightDeltaKg(RecapWeight weight) => switch (weight.from) {
  final from? => weight.to.kg - from.kg,
  null => null,
};

/// How much [weight] changed as a percentage of where it started, to one
/// decimal, or `null` with one weigh-in. What a shared picture shows, so it
/// never says what anyone weighs.
double? recapWeightPercent(RecapWeight weight) => switch (weight.from) {
  final from? => ((weight.to.kg - from.kg) / from.kg * 100 * 10).round() / 10,
  null => null,
};

/// Calendar days between [a] and [b], whichever is first. In UTC, so a day
/// the clocks change still counts as one.
int _daysApart(DateTime a, DateTime b) => DateTime.utc(
  a.year,
  a.month,
  a.day,
).difference(DateTime.utc(b.year, b.month, b.day)).inDays.abs();

DateTime _midnight(DateTime d) => DateTime(d.year, d.month, d.day);
