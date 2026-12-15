import 'package:failures/failures.dart';
import 'package:health_sync_domain/health_sync_domain.dart';

/// Hand-written fake for `HealthKitRepository` (this package can't use
/// `health_sync_data`'s in-memory one: CLAUDE.md §3).
///
/// [dailyTotals] answers from [days], one row per day of the range like the
/// native side, or `Err(failure)` when [failure] is set. Records each call.
/// [preferredWeightUnit] answers [weightUnit], or `Err(weightUnitFailure)`.
/// Like the real repository, days are local calendar days: bounds and seeded
/// dates are normalized to local midnight (a UTC `DateTime` converted
/// first), mirroring `health_sync_data`'s `healthLocalDay`.
class FakeHealthKitRepository implements HealthKitRepository {
  FakeHealthKitRepository({
    List<HealthDayTotals> days = const [],
    this.weightUnit = WeightUnit.kilograms,
    this.writeStatus = HealthWriteStatus.allowed,
    this.allowWriteWhenAsked = true,
    bool? writeSheetAnswered,
  }) : writeSheetAnswered =
           writeSheetAnswered ?? writeStatus != HealthWriteStatus.notDetermined,
       days = {
         for (final d in days)
           _localDay(d.date): d.copyWith(date: _localDay(d.date)),
       };

  final Map<DateTime, HealthDayTotals> days;

  Failure? failure;

  WeightUnit weightUnit;

  /// When set, [preferredWeightUnit] returns `Err` with it ([failure]
  /// doesn't apply there, so a test can fail the unit alone).
  Failure? weightUnitFailure;

  int preferredWeightUnitCalls = 0;

  /// What [weightWriteStatus] answers. Until [writeSheetAnswered],
  /// [requestWeightWriteAccess] "shows the sheet": it becomes `allowed`, or
  /// `denied` when [allowWriteWhenAsked] is false.
  HealthWriteStatus writeStatus;

  bool allowWriteWhenAsked;

  /// Whether the write sheet was answered. Defaults to whether
  /// [writeStatus] is determined; pass `false` with `denied` for iOS 27,
  /// which answers `denied` before the sheet was ever shown (seen on an
  /// iPhone on 27.2.1, where asking then showed the sheet).
  bool writeSheetAnswered;

  int requestWeightWriteAccessCalls = 0;

  /// When set, [saveWeight] returns `Err` with it.
  Failure? saveFailure;

  /// Completes [saveWeight] when set, so a test can see the saving state.
  Future<void>? saveGate;

  /// What [saveWeight] saved. Each also becomes its day's reading.
  final List<({double kilograms, DateTime at})> savedWeights = [];

  final List<(DateTime, DateTime)> dailyTotalsCalls = [];

  @override
  ResultFuture<bool> isAvailable() async => const Ok(true);

  @override
  ResultFuture<HealthAuthorizationStatus> authorizationStatus() async =>
      const Ok(HealthAuthorizationStatus.requested);

  @override
  ResultFuture<Unit> requestAuthorization() async => const Ok(unit);

  @override
  ResultFuture<WeightUnit> preferredWeightUnit() async {
    preferredWeightUnitCalls++;
    final failure = weightUnitFailure;
    return failure == null ? Ok(weightUnit) : Err(failure);
  }

  @override
  ResultFuture<HealthWriteStatus> weightWriteStatus() async => Ok(writeStatus);

  @override
  ResultFuture<Unit> requestWeightWriteAccess() async {
    requestWeightWriteAccessCalls++;
    if (!writeSheetAnswered) {
      writeSheetAnswered = true;
      writeStatus = allowWriteWhenAsked
          ? HealthWriteStatus.allowed
          : HealthWriteStatus.denied;
    }
    return const Ok(unit);
  }

  @override
  ResultFuture<Unit> saveWeight({
    required double kilograms,
    required DateTime at,
  }) async {
    await saveGate;
    final failure = saveFailure;
    if (failure != null) return Err(failure);
    if (writeStatus != HealthWriteStatus.allowed) {
      return const Err(HealthWriteDeniedFailure());
    }
    savedWeights.add((kilograms: kilograms, at: at));
    final day = _localDay(at);
    days[day] = (days[day] ?? HealthDayTotals(date: day)).copyWith(
      weightKg: kilograms,
    );
    return const Ok(unit);
  }

  @override
  ResultFuture<List<HealthDayTotals>> dailyTotals(
    DateTime start,
    DateTime end,
  ) async {
    dailyTotalsCalls.add((start, end));
    final failure = this.failure;
    if (failure != null) return Err(failure);
    final last = _localDay(end);
    return Ok([
      for (
        var d = _localDay(start);
        !d.isAfter(last);
        d = DateTime(d.year, d.month, d.day + 1)
      )
        days[d] ?? HealthDayTotals(date: d),
    ]);
  }

  // Nothing in metrics writes food (that's the food log, #200).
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

DateTime _localDay(DateTime date) {
  final local = date.toLocal();
  return DateTime(local.year, local.month, local.day);
}
