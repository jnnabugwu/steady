import 'package:failures/failures.dart';
import 'package:health_sync_data/src/health_kit_wire.dart';
import 'package:health_sync_domain/health_sync_domain.dart';

/// In-memory [HealthKitRepository] for tests and previews.
///
/// Answers [dailyTotals] from [days] (keyed by local midnight), filling the
/// rest of the range with empty days the way the native side does. Same
/// date contract as `MethodChannelHealthKitRepository`: local calendar days
/// (a UTC `DateTime` is converted first), years 0000 to 9999, and `start`
/// not after `end`, else `Err(ValidationFailure)`.
/// [requestAuthorization] moves [status] from `notDetermined` to
/// `requested`, like the real permission sheet. Counts calls, so tests can
/// assert the sheet was asked for once.
///
/// Food Steady saves ([saveFoodEntries]) is kept in [foodEntries] and shows
/// in [dailyTotals] as Steady's own (`caloriesEatenSteady` and the macros),
/// next to whatever other apps' values [days] was seeded with. Unlike the
/// real store it doesn't model a macro type being off while dietary energy
/// is on: [foodWriteStatus] covers all four.
class InMemoryHealthKitRepository implements HealthKitRepository {
  /// Creates the repository, starting at [status] with [days] of data.
  /// [clock] is "now" for a food entry's time check.
  InMemoryHealthKitRepository({
    this.status = HealthAuthorizationStatus.notDetermined,
    this.weightUnit = WeightUnit.kilograms,
    this.writeStatus = HealthWriteStatus.notDetermined,
    this.allowWriteWhenAsked = true,
    this.foodWritePermission = HealthWriteStatus.notDetermined,
    this.allowFoodWriteWhenAsked = true,
    bool? foodWriteSheetAnswered,
    DateTime Function()? clock,
    Iterable<HealthDayTotals> days = const [],
  }) : foodWriteSheetAnswered =
           foodWriteSheetAnswered ??
           foodWritePermission != HealthWriteStatus.notDetermined,
       _clock = clock ?? DateTime.now,
       days = {
         for (final d in days)
           healthLocalDay(d.date): d.copyWith(date: healthLocalDay(d.date)),
       };

  final DateTime Function() _clock;

  /// What [authorizationStatus] returns.
  HealthAuthorizationStatus status;

  /// What [preferredWeightUnit] returns once [status] is `requested`.
  WeightUnit weightUnit;

  /// What [weightWriteStatus] returns.
  HealthWriteStatus writeStatus;

  /// What the person picks on the write sheet: [requestWeightWriteAccess]
  /// moves a `notDetermined` [writeStatus] to `allowed` if true, else
  /// `denied`. Where Health is unavailable ([status]), writing is too:
  /// [weightWriteStatus] answers `unavailable`, and asking or saving fails
  /// with the native side's `unavailable` code.
  bool allowWriteWhenAsked;

  /// What [foodWriteStatus] returns (where Health is available).
  HealthWriteStatus foodWritePermission;

  /// What the person picks on the food write sheet: until
  /// [foodWriteSheetAnswered], [requestFoodWriteAccess] "shows the sheet"
  /// and moves [foodWritePermission] to `allowed` if true, else `denied`.
  bool allowFoodWriteWhenAsked;

  /// Whether the food write sheet was answered. Defaults to whether
  /// [foodWritePermission] is determined; pass `false` with `denied` for
  /// iOS 27, which answers `denied` before the sheet was ever shown.
  bool foodWriteSheetAnswered;

  /// The food Steady wrote, by entry id: what's in Health.
  final Map<String, HealthFoodEntry> foodEntries = {};

  /// Every list [saveFoodEntries] was called with, valid or not, so a test
  /// can assert nothing was written without a save.
  final List<List<HealthFoodEntry>> saveFoodEntriesCalls = [];

  /// How many times [requestFoodWriteAccess] has been called.
  int requestFoodWriteAccessCalls = 0;

  /// The weights [saveWeight] saved, oldest first. Each is also the latest
  /// reading on its day in [days], as Health would report it.
  final List<({double kilograms, DateTime at})> savedWeights = [];

  /// How many times [requestWeightWriteAccess] has been called.
  int requestWeightWriteAccessCalls = 0;

  /// Health's data, by local midnight.
  final Map<DateTime, HealthDayTotals> days;

  /// When set, every method returns `Err(failure)`.
  Failure? failure;

  /// How many times [requestAuthorization] has been called.
  int requestAuthorizationCalls = 0;

  /// How many times [dailyTotals] has been called.
  int dailyTotalsCalls = 0;

  /// The workouts in Health, as [workoutsBetween] reads them.
  final List<HealthWorkout> workouts = [];

  /// How many times [requestWorkoutAccess] has been called.
  int requestWorkoutAccessCalls = 0;

  @override
  ResultFuture<Unit> requestWorkoutAccess() async {
    requestWorkoutAccessCalls++;
    return _or(() => unit);
  }

  @override
  ResultFuture<List<HealthWorkout>> workoutsBetween(
    DateTime start,
    DateTime end,
  ) async {
    final failure = this.failure;
    if (failure != null) return Err(failure);
    if (start.isAfter(end)) {
      return const Err(ValidationFailure('start must not be after end'));
    }
    return Ok(
      workouts
          .where((w) => !w.start.isBefore(start) && !w.start.isAfter(end))
          .toList()
        ..sort((a, b) => a.start.compareTo(b.start)),
    );
  }

  @override
  ResultFuture<List<RecordedWorkoutType>> recordedWorkoutTypes({
    required DateTime since,
  }) async {
    final failure = this.failure;
    if (failure != null) return Err(failure);
    final now = _clock();
    if (since.isAfter(now)) return const Ok([]);
    return switch (await workoutsBetween(since, now)) {
      Ok(:final value) => Ok(recordedWorkoutTypesOf(value)),
      Err(:final failure) => Err(failure),
    };
  }

  @override
  ResultFuture<bool> isAvailable() async =>
      _or(() => status != HealthAuthorizationStatus.unavailable);

  @override
  ResultFuture<HealthAuthorizationStatus> authorizationStatus() async =>
      _or(() => status);

  @override
  ResultFuture<Unit> requestAuthorization() async {
    requestAuthorizationCalls++;
    return _or(() {
      if (status == HealthAuthorizationStatus.notDetermined) {
        status = HealthAuthorizationStatus.requested;
      }
      return unit;
    });
  }

  @override
  ResultFuture<List<HealthDayTotals>> dailyTotals(
    DateTime start,
    DateTime end,
  ) async {
    dailyTotalsCalls++;
    final failure = this.failure;
    if (failure != null) return Err(failure);
    final first = healthLocalDay(start);
    final last = healthLocalDay(end);
    if (!isSupportedHealthDate(first) || !isSupportedHealthDate(last)) {
      return const Err(
        ValidationFailure('start and end must be in the years 0000 to 9999'),
      );
    }
    if (first.isAfter(last)) {
      return const Err(ValidationFailure('start must not be after end'));
    }
    return Ok([
      for (
        var d = first;
        !d.isAfter(last);
        d = DateTime(d.year, d.month, d.day + 1)
      )
        _withSteadyFood(days[d] ?? HealthDayTotals(date: d)),
    ]);
  }

  @override
  ResultFuture<List<HealthDayTotals>> dailyHistory(
    HealthHistoryKind kind, {
    required DateTime? start,
    required DateTime end,
  }) async {
    final last = healthLocalDay(end);
    final first = start == null ? DateTime(0) : healthLocalDay(start);
    if (first.isAfter(last)) {
      return const Err(ValidationFailure('start must not be after end'));
    }
    // Days with only Steady's own food have no row in [days].
    final dates = {
      ...days.keys,
      for (final e in foodEntries.values) healthLocalDay(e.at),
    };
    final all = [
      for (final date in dates)
        _withSteadyFood(days[date] ?? HealthDayTotals(date: date)),
    ];
    return _or(
      () => [
        for (final day in all)
          if (!day.date.isBefore(first) && !day.date.isAfter(last))
            if (switch (kind) {
                  HealthHistoryKind.steps => HealthDayTotals(
                    date: day.date,
                    steps: day.steps,
                  ),
                  HealthHistoryKind.burned => HealthDayTotals(
                    date: day.date,
                    caloriesBurnedActive: day.caloriesBurnedActive,
                    caloriesBurnedBasal: day.caloriesBurnedBasal,
                  ),
                  HealthHistoryKind.eaten => HealthDayTotals(
                    date: day.date,
                    caloriesEatenOther: day.caloriesEatenOther,
                    caloriesEatenSteady: day.caloriesEatenSteady,
                  ),
                }
                case final only when only.hasMetricValue)
              only,
      ]..sort((a, b) => a.date.compareTo(b.date)),
    );
  }

  @override
  ResultFuture<List<HealthWeighIn>> weighIns() async => _or(
    () => [
      for (final MapEntry(:key, :value) in days.entries)
        if (value.weightKg case final kg?) (day: key, kg: kg),
    ]..sort((a, b) => a.day.compareTo(b.day)),
  );

  /// [day] with Steady's own food from [foodEntries], when it has any, as
  /// the native side sums Steady's source.
  HealthDayTotals _withSteadyFood(HealthDayTotals day) {
    final eaten = [
      for (final e in foodEntries.values)
        if (healthLocalDay(e.at) == day.date) e,
    ];
    if (eaten.isEmpty) return day;
    double? sum(double? Function(HealthFoodEntry) grams) {
      final values = [for (final e in eaten) ?grams(e)];
      return values.isEmpty ? null : values.reduce((a, b) => a + b);
    }

    return day.copyWith(
      caloriesEatenSteady: eaten.fold<int>(0, (n, e) => n + e.kcal),
      proteinGramsSteady: sum((e) => e.proteinGrams),
      carbsGramsSteady: sum((e) => e.carbsGrams),
      fatGramsSteady: sum((e) => e.fatGrams),
    );
  }

  /// Like the native side, fails before the permission sheet was shown
  /// (`authorizationNotDetermined`) and where Health isn't available
  /// (`unavailable`), so a test can't read a unit the iPhone wouldn't give.
  @override
  ResultFuture<WeightUnit> preferredWeightUnit() async {
    final failure = this.failure;
    if (failure != null) return Err(failure);
    return switch (status) {
      HealthAuthorizationStatus.notDetermined => const Err(
        PlatformChannelFailure(
          'Weight access has not been requested yet',
          code: HealthKitChannel.authorizationNotDeterminedCode,
        ),
      ),
      HealthAuthorizationStatus.unavailable => const Err(
        PlatformChannelFailure(
          'Health data is not available on this device',
          code: HealthKitChannel.unavailableCode,
        ),
      ),
      HealthAuthorizationStatus.requested => Ok(weightUnit),
    };
  }

  /// [writeStatus], or `unavailable` where Health isn't available
  /// ([status] `unavailable`), as the native side answers.
  @override
  ResultFuture<HealthWriteStatus> weightWriteStatus() async => _or(
    () => status == HealthAuthorizationStatus.unavailable
        ? HealthWriteStatus.unavailable
        : writeStatus,
  );

  @override
  ResultFuture<Unit> requestWeightWriteAccess() async {
    requestWeightWriteAccessCalls++;
    if (status == HealthAuthorizationStatus.unavailable) return _unavailable();
    return _or(() {
      // Reading weight is asked on the same sheet, but not the other types,
      // so [status] (every type Steady reads) doesn't move.
      if (writeStatus == HealthWriteStatus.notDetermined) {
        writeStatus = allowWriteWhenAsked
            ? HealthWriteStatus.allowed
            : HealthWriteStatus.denied;
      }
      return unit;
    });
  }

  @override
  ResultFuture<Unit> saveWeight({
    required double kilograms,
    required DateTime at,
  }) async {
    final failure = this.failure;
    if (failure != null) return Err(failure);
    if (!kilograms.isFinite ||
        kilograms <= 0 ||
        kilograms >= maxSavedWeightKg) {
      return const Err(
        ValidationFailure('A weight must be above 0 and below 1,000 kg'),
      );
    }
    if (status == HealthAuthorizationStatus.unavailable) return _unavailable();
    if (writeStatus != HealthWriteStatus.allowed) {
      return const Err(HealthWriteDeniedFailure());
    }
    savedWeights.add((kilograms: kilograms, at: at));
    final day = healthLocalDay(at);
    days[day] = (days[day] ?? HealthDayTotals(date: day)).copyWith(
      weightKg: kilograms,
    );
    return const Ok(unit);
  }

  /// [foodWritePermission], or `unavailable` where Health isn't available.
  @override
  ResultFuture<HealthWriteStatus> foodWriteStatus() => Future.value(
    _or(
      () => status == HealthAuthorizationStatus.unavailable
          ? HealthWriteStatus.unavailable
          : foodWritePermission,
    ),
  );

  @override
  ResultFuture<Unit> requestFoodWriteAccess() async {
    requestFoodWriteAccessCalls++;
    if (status == HealthAuthorizationStatus.unavailable) return _unavailable();
    return _or(() {
      if (!foodWriteSheetAnswered) {
        foodWriteSheetAnswered = true;
        foodWritePermission = allowFoodWriteWhenAsked
            ? HealthWriteStatus.allowed
            : HealthWriteStatus.denied;
      }
      return unit;
    });
  }

  /// Validates like the channel repository, then keeps [entries] in
  /// [foodEntries], replacing any with the same id.
  @override
  ResultFuture<Unit> saveFoodEntries(List<HealthFoodEntry> entries) async {
    saveFoodEntriesCalls.add(List.unmodifiable(entries));
    final failure = this.failure;
    if (failure != null) return Err(failure);
    if (validateHealthFoodEntries(entries, now: _clock()) case final invalid?) {
      return Err(invalid);
    }
    if (status == HealthAuthorizationStatus.unavailable) return _unavailable();
    if (foodWritePermission != HealthWriteStatus.allowed) {
      return const Err(HealthWriteDeniedFailure());
    }
    for (final entry in entries) {
      foodEntries[entry.entryId] = entry;
    }
    return const Ok(unit);
  }

  @override
  ResultFuture<Unit> deleteFoodEntries(Set<String> entryIds) async {
    final failure = this.failure;
    if (failure != null) return Err(failure);
    if (entryIds.isEmpty) return const Ok(unit);
    if (status == HealthAuthorizationStatus.unavailable) return _unavailable();
    if (foodWritePermission != HealthWriteStatus.allowed) {
      return const Err(HealthWriteDeniedFailure());
    }
    entryIds.forEach(foodEntries.remove);
    return const Ok(unit);
  }

  @override
  ResultFuture<List<HealthFoodEntry>> steadyFoodEntries(DateTime day) async {
    final failure = this.failure;
    if (failure != null) return Err(failure);
    if (!isSupportedHealthDate(day)) {
      return const Err(
        ValidationFailure('day must be in the years 0000 to 9999'),
      );
    }
    final local = healthLocalDay(day);
    return Ok(
      [
        for (final e in foodEntries.values)
          if (healthLocalDay(e.at) == local) e,
      ]..sort((a, b) {
        final byTime = a.at.compareTo(b.at);
        return byTime != 0 ? byTime : a.entryId.compareTo(b.entryId);
      }),
    );
  }

  @override
  ResultFuture<List<HealthFoodEntry>> steadyFoodEntriesBetween(
    DateTime start,
    DateTime end,
  ) async {
    final failure = this.failure;
    if (failure != null) return Err(failure);
    final first = healthLocalDay(start);
    final last = healthLocalDay(end);
    if (!isSupportedHealthDate(first) || !isSupportedHealthDate(last)) {
      return const Err(
        ValidationFailure('start and end must be in the years 0000 to 9999'),
      );
    }
    if (first.isAfter(last)) {
      return const Err(ValidationFailure('start must not be after end'));
    }
    return Ok(
      [
        for (final e in foodEntries.values)
          if (!healthLocalDay(e.at).isBefore(first) &&
              !healthLocalDay(e.at).isAfter(last))
            e,
      ]..sort((a, b) {
        final byTime = a.at.compareTo(b.at);
        return byTime != 0 ? byTime : a.entryId.compareTo(b.entryId);
      }),
    );
  }

  @override
  ResultFuture<bool> hasSteadyFoodEntries() async {
    final failure = this.failure;
    if (failure != null) return Err(failure);
    if (status == HealthAuthorizationStatus.unavailable) return _unavailable();
    return Ok(foodEntries.isNotEmpty);
  }

  /// What the native side answers where Health isn't available.
  Result<T> _unavailable<T>() => const Err(
    PlatformChannelFailure(
      'Health data is not available on this device',
      code: HealthKitChannel.unavailableCode,
    ),
  );

  Result<T> _or<T>(T Function() value) {
    final failure = this.failure;
    return failure == null ? Ok(value()) : Err(failure);
  }
}
