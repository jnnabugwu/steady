import 'package:checkin_domain/checkin_domain.dart';
import 'package:cravings_domain/cravings_domain.dart';
import 'package:daily_metrics_domain/daily_metrics_domain.dart';
import 'package:failures/failures.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:metrics_domain/metrics_domain.dart';

/// Check-in statuses by local midnight.
class FakeCheckIns implements CheckInRepository {
  FakeCheckIns([Map<DateTime, CheckInStatus>? statuses])
    : statuses = statuses ?? {};

  final Map<DateTime, CheckInStatus> statuses;

  /// When set, every read fails.
  Failure? failure;

  /// Days (local midnight) whose read fails, the rest reading normally.
  final Set<DateTime> failingDays = {};

  @override
  ResultFuture<CheckInStatus?> getStatus(DateTime date) async {
    if (failure case final f?) return Err(f);
    if (failingDays.contains(DateTime(date.year, date.month, date.day))) {
      return const Err(UnknownFailure('this day could not be read'));
    }
    return Ok(statuses[DateTime(date.year, date.month, date.day)]);
  }

  @override
  ResultFuture<Unit> logCheckIn(DateTime date, CheckInStatus status) async {
    statuses[DateTime(date.year, date.month, date.day)] = status;
    return const Ok(unit);
  }
}

/// Calories eaten by local midnight.
class FakeMetrics implements MetricsRepository {
  FakeMetrics([Map<DateTime, int>? eaten]) : eaten = eaten ?? {};

  final Map<DateTime, int> eaten;

  /// When set, every read fails.
  Failure? failure;

  @override
  ResultFuture<List<DailyMetric>> getRange(DateTime start, DateTime end) async {
    if (failure case final f?) return Err(f);
    return Ok([
      for (final MapEntry(:key, :value) in eaten.entries)
        if (!key.isBefore(start) && !key.isAfter(end))
          DailyMetric(date: key, caloriesEaten: value),
    ]);
  }

  @override
  ResultFuture<List<WeeklyBucket>> getWeeks(
    DateTime start,
    DateTime end, {
    int anchorWeekday = DateTime.friday,
  }) async => const Ok([]);
}

/// Apple Health's totals by local calendar day.
///
/// Honours `HealthKitRepository`'s local-day contract like the real
/// channel: seeded keys and dates, and both range bounds, are reduced to
/// their local calendar day (a UTC `DateTime` converted to local first), so
/// a test using UTC or a time of day reads the days it means.
class FakeHealth implements HealthKitRepository {
  @override
  ResultFuture<List<HealthDayTotals>> dailyHistory(
    HealthHistoryKind kind, {
    required DateTime? start,
    required DateTime end,
  }) => throw UnimplementedError();

  @override
  ResultFuture<List<HealthWeighIn>> weighIns() => throw UnimplementedError();

  FakeHealth([Map<DateTime, HealthDayTotals>? totals])
    : totals = {
        for (final MapEntry(:key, :value) in (totals ?? {}).entries)
          _localDay(key): value.copyWith(date: _localDay(value.date)),
      };

  final Map<DateTime, HealthDayTotals> totals;

  /// When set, every read fails.
  Failure? failure;

  static DateTime _localDay(DateTime date) {
    final local = date.toLocal();
    return DateTime(local.year, local.month, local.day);
  }

  @override
  ResultFuture<List<HealthDayTotals>> dailyTotals(
    DateTime start,
    DateTime end,
  ) async {
    if (failure case final f?) return Err(f);
    final last = _localDay(end);
    return Ok([
      for (
        var d = _localDay(start);
        !d.isAfter(last);
        d = DateTime(d.year, d.month, d.day + 1)
      )
        totals[d] ?? HealthDayTotals(date: d),
    ]);
  }

  @override
  ResultFuture<HealthAuthorizationStatus> authorizationStatus() async =>
      const Ok(HealthAuthorizationStatus.requested);

  @override
  ResultFuture<bool> isAvailable() async => const Ok(true);

  @override
  ResultFuture<Unit> requestAuthorization() async => const Ok(unit);

  @override
  ResultFuture<WeightUnit> preferredWeightUnit() async =>
      const Ok(WeightUnit.kilograms);

  // The coach only reads Health.
  @override
  ResultFuture<HealthWriteStatus> weightWriteStatus() =>
      throw UnimplementedError();

  @override
  ResultFuture<Unit> requestWeightWriteAccess() => throw UnimplementedError();

  @override
  ResultFuture<Unit> saveWeight({
    required double kilograms,
    required DateTime at,
  }) => throw UnimplementedError();

  @override
  ResultFuture<HealthWriteStatus> foodWriteStatus() =>
      throw UnimplementedError();

  @override
  ResultFuture<Unit> requestFoodWriteAccess() => throw UnimplementedError();

  @override
  ResultFuture<Unit> saveFoodEntries(List<HealthFoodEntry> entries) =>
      throw UnimplementedError();

  @override
  ResultFuture<Unit> deleteFoodEntries(Set<String> entryIds) =>
      throw UnimplementedError();

  @override
  ResultFuture<List<HealthFoodEntry>> steadyFoodEntries(DateTime day) =>
      throw UnimplementedError();

  @override
  ResultFuture<List<HealthFoodEntry>> steadyFoodEntriesBetween(
    DateTime start,
    DateTime end,
  ) => throw UnimplementedError();

  @override
  ResultFuture<Unit> requestWorkoutAccess() => throw UnimplementedError();

  @override
  ResultFuture<List<HealthWorkout>> workoutsBetween(
    DateTime start,
    DateTime end,
  ) => throw UnimplementedError();

  @override
  ResultFuture<List<RecordedWorkoutType>> recordedWorkoutTypes({
    required DateTime since,
  }) => throw UnimplementedError();

  @override
  ResultFuture<bool> hasSteadyFoodEntries() => throw UnimplementedError();
}

/// Craving check-ins.
class FakeCravings implements CravingRepository {
  FakeCravings([List<CravingEvent>? events]) : events = events ?? [];

  final List<CravingEvent> events;

  /// When set, every read fails.
  Failure? failure;

  /// When set, every read waits for it: lets a test act while the coach's
  /// week is being read.
  Future<void>? hold;

  @override
  ResultFuture<List<CravingEvent>> getBetween(
    DateTime start,
    DateTime end,
  ) async {
    if (hold case final hold?) await hold;
    if (failure case final f?) return Err(f);
    return Ok([
      for (final e in events)
        if (!e.startedAt.isBefore(start) && e.startedAt.isBefore(end)) e,
    ]);
  }

  @override
  ResultFuture<Unit> save(CravingEvent event) async {
    events.add(event);
    return const Ok(unit);
  }

  @override
  ResultFuture<Unit> deleteAll() async {
    events.clear();
    return const Ok(unit);
  }
}

/// A craving check-in that started at [at].
CravingEvent craving(
  String id,
  DateTime at, {
  Set<CravingReason> reasons = const {},
}) => CravingEvent(
  id: id,
  startedAt: at,
  intensityBefore: 3,
  reasons: reasons,
  tookMinute: false,
  outcome: CravingOutcome.notSure,
);
