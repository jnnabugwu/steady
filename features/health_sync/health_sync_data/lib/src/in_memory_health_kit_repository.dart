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
class InMemoryHealthKitRepository implements HealthKitRepository {
  /// Creates the repository, starting at [status] with [days] of data.
  InMemoryHealthKitRepository({
    this.status = HealthAuthorizationStatus.notDetermined,
    this.weightUnit = WeightUnit.kilograms,
    this.writeStatus = HealthWriteStatus.notDetermined,
    this.allowWriteWhenAsked = true,
    Iterable<HealthDayTotals> days = const [],
  }) : days = {
         for (final d in days)
           healthLocalDay(d.date): d.copyWith(date: healthLocalDay(d.date)),
       };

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
        days[d] ?? HealthDayTotals(date: d),
    ]);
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
