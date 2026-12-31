import 'package:failures/failures.dart';
import 'package:flutter/services.dart';
import 'package:health_sync_data/src/health_kit_wire.dart';
import 'package:health_sync_domain/health_sync_domain.dart';

/// [HealthKitRepository] backed by the `steady/healthkit` platform channel
/// ([HealthKitChannel]), iOS only.
///
/// The native side lives runner-adjacent, not in a separate plugin
/// (CLAUDE.md §8): `app/ios/Runner/HealthKitChannel.swift`. macOS has no
/// handler, so every call there would be a [MissingPluginException]; the
/// app doesn't bind this repository on macOS at all.
///
/// Every platform error becomes a typed [Failure] here, so the UI never
/// sees a raw [PlatformException] (CLAUDE.md §9): a write that isn't
/// allowed is a [HealthWriteDeniedFailure], a save or delete Health refused
/// a [HealthWriteFailure], any other [PlatformException] and
/// [MissingPluginException] become a [PlatformChannelFailure], a reply in
/// the wrong shape (a [FormatException], or a [TypeError] from a cast) and
/// any other exception an [UnknownFailure].
class MethodChannelHealthKitRepository implements HealthKitRepository {
  /// Creates the repository. [channel] and [clock] are for tests; the
  /// defaults are the real `steady/healthkit` channel and the device clock
  /// (what "now" is when a food entry's time is checked).
  MethodChannelHealthKitRepository({
    MethodChannel? channel,
    DateTime Function()? clock,
  }) : _channel = channel ?? const MethodChannel(HealthKitChannel.name),
       _clock = clock ?? DateTime.now;

  final MethodChannel _channel;
  final DateTime Function() _clock;

  @override
  ResultFuture<bool> isAvailable() =>
      _call('Could not check whether Apple Health is available', () async {
        final raw = await _channel.invokeMethod<Object?>(
          HealthKitChannel.isAvailableMethod,
        );
        if (raw is! bool) throw FormatException('Expected a bool', raw);
        return raw;
      });

  @override
  ResultFuture<HealthAuthorizationStatus> authorizationStatus() => _call(
    'Could not read the Apple Health permission status',
    () async => healthAuthorizationStatusFromWire(
      await _channel.invokeMethod<Object?>(
        HealthKitChannel.authorizationStatusMethod,
      ),
    ),
  );

  @override
  ResultFuture<Unit> requestAuthorization() =>
      _call('Could not ask for Apple Health access', () async {
        await _channel.invokeMethod<void>(
          HealthKitChannel.requestAuthorizationMethod,
        );
        return unit;
      });

  @override
  ResultFuture<Unit> requestWorkoutAccess() =>
      _call('Could not ask for workout access to Apple Health', () async {
        await _channel.invokeMethod<void>(
          HealthKitChannel.requestWorkoutAccessMethod,
        );
        return unit;
      });

  @override
  ResultFuture<List<HealthWorkout>> workoutsBetween(
    DateTime start,
    DateTime end,
  ) async {
    if (start.isAfter(end)) {
      return const Err(ValidationFailure('start must not be after end'));
    }
    return await _call(
      'Could not read workouts from Apple Health',
      () async => healthWorkoutsFromWire(
        await _channel.invokeMethod<Object?>(
          HealthKitChannel.workoutsBetweenMethod,
          {
            'start': start.millisecondsSinceEpoch,
            'end': end.millisecondsSinceEpoch,
          },
        ),
      ),
    );
  }

  @override
  Future<Result<List<RecordedWorkoutType>>> recordedWorkoutTypes({
    required DateTime since,
  }) async {
    // Counted here from the same read, so there's one native query shape.
    final now = _clock();
    if (since.isAfter(now)) return const Ok([]);
    return switch (await workoutsBetween(since, now)) {
      Ok(:final value) => Ok(recordedWorkoutTypesOf(value)),
      Err(:final failure) => Err(failure),
    };
  }

  @override
  ResultFuture<List<HealthDayTotals>> dailyTotals(
    DateTime start,
    DateTime end,
  ) async {
    // Local calendar days, even for a UTC DateTime (the wire contract).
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
    return await _call(
      'Could not read daily totals from Apple Health',
      () async => healthDayTotalsFromWire(
        await _channel.invokeMethod<Object?>(
          HealthKitChannel.dailyTotalsMethod,
          {'start': formatHealthDate(first), 'end': formatHealthDate(last)},
        ),
      ),
    );
  }

  @override
  ResultFuture<List<HealthDayTotals>> dailyHistory(
    HealthHistoryKind kind, {
    required DateTime? start,
    required DateTime end,
  }) async {
    final first = start == null ? null : healthLocalDay(start);
    final last = healthLocalDay(end);
    if ((first != null && !isSupportedHealthDate(first)) ||
        !isSupportedHealthDate(last)) {
      return const Err(
        ValidationFailure('start and end must be in the years 0000 to 9999'),
      );
    }
    if (first != null && first.isAfter(last)) {
      return const Err(ValidationFailure('start must not be after end'));
    }
    return await _call(
      'Could not read past days from Apple Health',
      () async => healthDayTotalsFromWire(
        await _channel.invokeMethod<Object?>(
          HealthKitChannel.dailyHistoryMethod,
          {
            'kind': kind.name,
            if (first != null) 'start': formatHealthDate(first),
            'end': formatHealthDate(last),
          },
        ),
      ),
    );
  }

  @override
  ResultFuture<List<HealthWeighIn>> weighIns() => _call(
    'Could not read weigh-ins from Apple Health',
    () async => healthWeighInsFromWire(
      await _channel.invokeMethod<Object?>(HealthKitChannel.weighInsMethod),
    ),
  );

  @override
  ResultFuture<WeightUnit> preferredWeightUnit() => _call(
    'Could not read the weight unit from Apple Health',
    () async => weightUnitFromWire(
      await _channel.invokeMethod<Object?>(
        HealthKitChannel.preferredWeightUnitMethod,
      ),
    ),
  );

  @override
  ResultFuture<HealthWriteStatus> weightWriteStatus() => _call(
    'Could not read whether Steady may write to Apple Health',
    () async => healthWriteStatusFromWire(
      await _channel.invokeMethod<Object?>(
        HealthKitChannel.weightWriteStatusMethod,
      ),
    ),
  );

  @override
  ResultFuture<Unit> requestWeightWriteAccess() =>
      _call('Could not ask to write weight to Apple Health', () async {
        await _channel.invokeMethod<void>(
          HealthKitChannel.requestWeightWriteAccessMethod,
        );
        return unit;
      });

  @override
  ResultFuture<Unit> saveWeight({
    required double kilograms,
    required DateTime at,
  }) async {
    if (!kilograms.isFinite ||
        kilograms <= 0 ||
        kilograms >= maxSavedWeightKg) {
      return const Err(
        ValidationFailure('A weight must be above 0 and below 1,000 kg'),
      );
    }
    return await _call('Could not save the weight to Apple Health', () async {
      await _channel.invokeMethod<void>(HealthKitChannel.saveWeightMethod, {
        'kg': kilograms,
        'at': at.millisecondsSinceEpoch,
      });
      return unit;
    });
  }

  @override
  ResultFuture<HealthWriteStatus> foodWriteStatus() => _call(
    'Could not read whether Steady may write food to Apple Health',
    () async => healthWriteStatusFromWire(
      await _channel.invokeMethod<Object?>(
        HealthKitChannel.foodWriteStatusMethod,
      ),
    ),
  );

  @override
  ResultFuture<Unit> requestFoodWriteAccess() =>
      _call('Could not ask to write food to Apple Health', () async {
        await _channel.invokeMethod<void>(
          HealthKitChannel.requestFoodWriteAccessMethod,
        );
        return unit;
      });

  @override
  ResultFuture<Unit> saveFoodEntries(List<HealthFoodEntry> entries) async {
    // Checked here, before the channel, so nothing is sent (let alone
    // written) for a value 5.1.3(ii) says not to write. The native side
    // checks again.
    if (validateHealthFoodEntries(entries, now: _clock()) case final invalid?) {
      return Err(invalid);
    }
    return await _call('Could not save the food to Apple Health', () async {
      await _channel.invokeMethod<void>(
        HealthKitChannel.saveFoodEntriesMethod,
        healthFoodEntriesToWire(entries),
      );
      return unit;
    });
  }

  @override
  ResultFuture<Unit> deleteFoodEntries(Set<String> entryIds) async {
    if (entryIds.isEmpty) return const Ok(unit);
    return await _call('Could not delete the food from Apple Health', () async {
      await _channel.invokeMethod<void>(
        HealthKitChannel.deleteFoodEntriesMethod,
        {'entryIds': entryIds.toList()},
      );
      return unit;
    });
  }

  @override
  ResultFuture<List<HealthFoodEntry>> steadyFoodEntries(DateTime day) async {
    if (!isSupportedHealthDate(day)) {
      return const Err(
        ValidationFailure('day must be in the years 0000 to 9999'),
      );
    }
    return await _call(
      'Could not read the food Steady saved to Apple Health',
      () async => healthFoodEntriesFromWire(
        await _channel.invokeMethod<Object?>(
          HealthKitChannel.steadyFoodEntriesMethod,
          {'date': formatHealthDate(day)},
        ),
      ),
    );
  }

  @override
  ResultFuture<List<HealthFoodEntry>> steadyFoodEntriesBetween(
    DateTime start,
    DateTime end,
  ) async {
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
    return await _call(
      'Could not read the food Steady saved to Apple Health',
      () async => healthFoodEntriesFromWire(
        await _channel.invokeMethod<Object?>(
          HealthKitChannel.steadyFoodEntriesBetweenMethod,
          {'start': formatHealthDate(first), 'end': formatHealthDate(last)},
        ),
      ),
    );
  }

  @override
  ResultFuture<bool> hasSteadyFoodEntries() => _call(
    'Could not read whether Steady has saved food to Apple Health',
    () async {
      final raw = await _channel.invokeMethod<Object?>(
        HealthKitChannel.hasSteadyFoodEntriesMethod,
      );
      if (raw is! bool) throw FormatException('Expected a bool', raw);
      return raw;
    },
  );

  /// Runs [body], mapping every exception to a [Failure] described by
  /// [what].
  Future<Result<T>> _call<T>(String what, Future<T> Function() body) async {
    try {
      return Ok(await body());
    } on PlatformException catch (e) {
      // Only the writes (weight and food) answer with these codes.
      switch (e.code) {
        case HealthKitChannel.writeDeniedCode:
          return Err(HealthWriteDeniedFailure(e.message ?? what));
        case HealthKitChannel.saveFailedCode ||
            HealthKitChannel.deleteFailedCode:
          return Err(HealthWriteFailure(e.message ?? what, cause: e));
      }
      return Err(
        PlatformChannelFailure(e.message ?? what, code: e.code, cause: e),
      );
    } on MissingPluginException catch (e) {
      return Err(
        PlatformChannelFailure(
          'Apple Health is not available on this platform',
          code: 'missingPlugin',
          cause: e,
        ),
      );
    } on FormatException catch (e) {
      return Err(UnknownFailure('$what: unexpected reply', cause: e));
    } on Object catch (e) {
      // A `TypeError` from a cast in the reply's shape, or anything else
      // the channel throws: never let it escape the `Result`.
      return Err(UnknownFailure(what, cause: e));
    }
  }
}
