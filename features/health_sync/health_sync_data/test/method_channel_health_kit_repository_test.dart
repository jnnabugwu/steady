import 'package:failures/failures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_sync_data/health_sync_data.dart';
import 'package:health_sync_domain/health_sync_domain.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel(HealthKitChannel.name);
  late List<MethodCall> calls;
  late MethodChannelHealthKitRepository repository;

  TestDefaultBinaryMessenger messenger() =>
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  void answer(Object? Function(MethodCall call) handler) {
    messenger().setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return handler(call);
    });
  }

  void throwPlatform(String code, [String? message]) =>
      answer((_) => throw PlatformException(code: code, message: message));

  T okValue<T>(Result<T> result) => switch (result) {
    Ok(:final value) => value,
    Err(:final failure) => fail('Expected Ok, got $failure'),
  };

  Failure errFailure<T>(Result<T> result) => switch (result) {
    Ok(:final value) => fail('Expected Err, got Ok($value)'),
    Err(:final failure) => failure,
  };

  setUp(() {
    calls = [];
    repository = MethodChannelHealthKitRepository();
  });

  tearDown(() => messenger().setMockMethodCallHandler(channel, null));

  group('isAvailable', () {
    test('passes the bool through', () async {
      answer((_) => true);
      expect(okValue(await repository.isAvailable()), isTrue);
      answer((_) => false);
      expect(okValue(await repository.isAvailable()), isFalse);
      expect(calls.map((c) => c.method), everyElement('isAvailable'));
    });

    test('a non-bool reply is an UnknownFailure', () async {
      answer((_) => 'yes');
      expect(errFailure(await repository.isAvailable()), isA<UnknownFailure>());
    });
  });

  group('authorizationStatus', () {
    const expected = {
      'unavailable': HealthAuthorizationStatus.unavailable,
      'notDetermined': HealthAuthorizationStatus.notDetermined,
      'requested': HealthAuthorizationStatus.requested,
      'somethingNew': HealthAuthorizationStatus.notDetermined,
    };
    for (final MapEntry(key: wire, value: status) in expected.entries) {
      test('maps "$wire" to $status', () async {
        answer((_) => wire);
        expect(okValue(await repository.authorizationStatus()), status);
        expect(calls.single.method, 'authorizationStatus');
      });
    }
  });

  // These tests check our side of the wire format. The replies are written
  // from our reading of what HealthKitChannel.swift sends, not recorded from
  // a device: a fake that mirrors our assumption. Real Watch workouts are the
  // device check in app/integration_test/healthkit_channel_test.dart.
  group('workouts', () {
    final start = DateTime.utc(2026, 12, 11, 10);
    final end = DateTime.utc(2026, 12, 18, 10);

    Map<String, Object?> row({
      Object? type = 'tennis',
      int at = 1000,
      Object? activeKcal = 320.4,
      Object? source = 'Apple Watch',
    }) => {
      'type': type,
      'start': at,
      'end': at + 3600000,
      'durationSeconds': 3500,
      'activeKcal': activeKcal,
      'source': source,
    };

    test(
      'requestWorkoutAccess calls its own method, with no arguments',
      () async {
        answer((_) => null);
        expect(okValue(await repository.requestWorkoutAccess()), unit);
        expect(calls.single.method, 'requestWorkoutAccess');
        expect(calls.single.arguments, isNull);
      },
    );

    test('workoutsBetween sends epoch milliseconds and decodes rows', () async {
      answer((_) => [row(at: 2000), row(type: 'running')]);
      final workouts = okValue(await repository.workoutsBetween(start, end));
      expect(calls.single.method, 'workoutsBetween');
      expect(calls.single.arguments, {
        'start': start.millisecondsSinceEpoch,
        'end': end.millisecondsSinceEpoch,
      });
      // Sorted oldest first even if the native side didn't.
      expect(workouts.map((w) => w.activityType), ['running', 'tennis']);
      final tennis = workouts.last;
      expect(tennis.start, DateTime.fromMillisecondsSinceEpoch(2000));
      expect(tennis.duration, const Duration(seconds: 3500));
      expect(tennis.activeKcal, 320);
      expect(tennis.sourceName, 'Apple Watch');
    });

    test(
      'energy and source not recorded are null, not zero or empty',
      () async {
        answer((_) => [row(activeKcal: null, source: null), row(source: '')]);
        final workouts = okValue(await repository.workoutsBetween(start, end));
        expect(workouts.first.activeKcal, isNull);
        expect(workouts.first.sourceName, isNull);
        expect(workouts.last.sourceName, isNull);
      },
    );

    test('a type the app does not name is kept, as other', () async {
      answer((_) => [row(type: 'other'), row(type: null), row(type: '')]);
      final workouts = okValue(await repository.workoutsBetween(start, end));
      expect(workouts, hasLength(3));
      expect(workouts.map((w) => w.activityType).toSet(), {otherWorkoutType});
    });

    test('an empty reply is an empty list', () async {
      answer((_) => <Object?>[]);
      expect(okValue(await repository.workoutsBetween(start, end)), isEmpty);
    });

    test('start after end is a ValidationFailure and sends nothing', () async {
      answer((_) => <Object?>[]);
      expect(
        errFailure(await repository.workoutsBetween(end, start)),
        isA<ValidationFailure>(),
      );
      expect(calls, isEmpty);
    });

    test('a reply in the wrong shape is an UnknownFailure', () async {
      answer((_) => 'nope');
      expect(
        errFailure(await repository.workoutsBetween(start, end)),
        isA<UnknownFailure>(),
      );
      answer((_) => [row()..remove('durationSeconds')]);
      expect(
        errFailure(await repository.workoutsBetween(start, end)),
        isA<UnknownFailure>(),
      );
      answer((_) => ['not a map']);
      expect(
        errFailure(await repository.workoutsBetween(start, end)),
        isA<UnknownFailure>(),
      );
    });

    test('a platform error is a PlatformChannelFailure', () async {
      throwPlatform('queryFailed', 'boom');
      expect(
        errFailure(await repository.workoutsBetween(start, end)),
        isA<PlatformChannelFailure>(),
      );
      throwPlatform('unavailable');
      expect(
        errFailure(await repository.requestWorkoutAccess()),
        isA<PlatformChannelFailure>(),
      );
    });

    test('recordedWorkoutTypes counts types, most recorded first', () async {
      final now = DateTime.utc(2026, 12, 14, 12);
      repository = MethodChannelHealthKitRepository(clock: () => now);
      answer(
        (_) => [
          row(at: 1),
          row(type: 'running', at: 2),
          row(at: 3),
          row(type: 'yoga', at: 4),
          row(type: 'running', at: 5),
          row(at: 6),
        ],
      );
      final since = DateTime.utc(2026, 9, 14);
      final types = okValue(
        await repository.recordedWorkoutTypes(since: since),
      );
      expect(types, const [
        RecordedWorkoutType(activityType: 'tennis', count: 3),
        RecordedWorkoutType(activityType: 'running', count: 2),
        RecordedWorkoutType(activityType: 'yoga', count: 1),
      ]);
      expect(calls.single.arguments, {
        'start': since.millisecondsSinceEpoch,
        'end': now.millisecondsSinceEpoch,
      });
    });

    test('recordedWorkoutTypes passes a read failure on', () async {
      throwPlatform('queryFailed');
      expect(
        errFailure(
          await repository.recordedWorkoutTypes(since: DateTime(2026)),
        ),
        isA<PlatformChannelFailure>(),
      );
    });
  });

  group('requestAuthorization', () {
    test('Ok(unit) when the native side completes', () async {
      answer((_) => null);
      expect(okValue(await repository.requestAuthorization()), unit);
      expect(calls.single.method, 'requestAuthorization');
      expect(calls.single.arguments, isNull);
    });

    test('a PlatformException is a PlatformChannelFailure', () async {
      throwPlatform('authorizationFailed', 'Not entitled');
      final failure = errFailure(await repository.requestAuthorization());
      expect(
        failure,
        const PlatformChannelFailure(
          'Not entitled',
          code: 'authorizationFailed',
        ),
      );
    });
  });

  group('dailyTotals', () {
    test('sends yyyy-MM-dd bounds and decodes one row per day', () async {
      answer(
        (_) => [
          {
            'date': '2026-10-21',
            'steps': 8123,
            'activeKcal': 412,
            'basalKcal': 1650,
          },
          {
            'date': '2026-10-22',
            'steps': null,
            'activeKcal': null,
            'basalKcal': null,
          },
          {
            'date': '2026-10-23',
            'steps': 10,
            'activeKcal': 3.6,
            'basalKcal': null,
          },
        ],
      );

      final days = okValue(
        await repository.dailyTotals(
          DateTime(2026, 10, 21, 18, 30),
          DateTime(2026, 10, 23),
        ),
      );

      expect(calls.single.method, 'dailyTotals');
      expect(calls.single.arguments, {
        'start': '2026-10-21',
        'end': '2026-10-23',
      });
      expect(days, [
        HealthDayTotals(
          date: DateTime(2026, 10, 21),
          steps: 8123,
          caloriesBurnedActive: 412,
          caloriesBurnedBasal: 1650,
        ),
        HealthDayTotals(date: DateTime(2026, 10, 22)),
        HealthDayTotals(
          date: DateTime(2026, 10, 23),
          steps: 10,
          caloriesBurnedActive: 4,
        ),
      ]);
      expect(days[1].isEmpty, isTrue);
    });

    test(
      'start after end is a ValidationFailure, without calling native',
      () async {
        answer((_) => <Object?>[]);
        final failure = errFailure(
          await repository.dailyTotals(
            DateTime(2026, 10, 5),
            DateTime(2026, 10, 4),
          ),
        );
        expect(failure, isA<ValidationFailure>());
        expect(calls, isEmpty);
      },
    );

    final unsupportedYears = <String, (DateTime, DateTime)>{
      'a start before year 0': (DateTime(-1, 12, 31), DateTime(2026, 10, 4)),
      'an end after year 9999': (DateTime(2026, 10, 4), DateTime(10000)),
    };
    for (final MapEntry(key: name, value: (start, end))
        in unsupportedYears.entries) {
      test('$name is a ValidationFailure, without calling native', () async {
        answer((_) => <Object?>[]);
        final failure = errFailure(await repository.dailyTotals(start, end));
        expect(failure, isA<ValidationFailure>());
        expect(calls, isEmpty);
      });
    }

    test('a UTC bound is sent as its local calendar day', () async {
      final utc = utcWithDifferentLocalDay();
      if (utc == null) {
        markTestSkipped('Local time is UTC here: no differing day to test');
        return;
      }
      final local = utc.toLocal();
      final expected = formatHealthDate(
        DateTime(local.year, local.month, local.day),
      );
      expect(
        expected,
        isNot(
          '${utc.year.toString().padLeft(4, '0')}-'
          '${utc.month.toString().padLeft(2, '0')}-'
          '${utc.day.toString().padLeft(2, '0')}',
        ),
      );
      answer((_) => <Object?>[]);
      okValue(await repository.dailyTotals(utc, utc));
      expect(calls.single.arguments, {'start': expected, 'end': expected});
    });

    final malformed = <String, Object?>{
      'not a list': {'date': '2026-10-21'},
      'a row that is not a map': ['2026-10-21'],
      'a bad date': [
        {'date': '21/10/2026', 'steps': 1},
      ],
      'an impossible date': [
        {'date': '2026-02-30', 'steps': 1},
      ],
      'a negative count': [
        {'date': '2026-10-21', 'steps': -1},
      ],
      'a string count': [
        {'date': '2026-10-21', 'steps': '12'},
      ],
      'a zero weight': [
        {'date': '2026-10-21', 'weightKg': 0},
      ],
      'a string weight': [
        {'date': '2026-10-21', 'weightKg': '80.2'},
      ],
      'negative calories eaten from other apps': [
        {'date': '2026-10-21', 'eatenKcalOther': -1},
      ],
      'negative calories eaten from Steady': [
        {'date': '2026-10-21', 'eatenKcalSteady': -1},
      ],
    };
    for (final MapEntry(key: name, value: reply) in malformed.entries) {
      test('$name is an UnknownFailure', () async {
        answer((_) => reply);
        final failure = errFailure(
          await repository.dailyTotals(
            DateTime(2026, 10, 21),
            DateTime(2026, 10, 21),
          ),
        );
        expect(failure, isA<UnknownFailure>());
      });
    }

    test('the native unavailable error is a PlatformChannelFailure', () async {
      throwPlatform(HealthKitChannel.unavailableCode, 'Health is unavailable');
      final failure = errFailure(
        await repository.dailyTotals(
          DateTime(2026, 10, 21),
          DateTime(2026, 10, 21),
        ),
      );
      expect(failure, isA<PlatformChannelFailure>());
      expect((failure as PlatformChannelFailure).code, 'unavailable');
    });
  });

  group('calories eaten', () {
    test("dailyTotals decodes Steady's and other apps' dietary energy, "
        'rounding and keeping null', () async {
      answer(
        (_) => [
          {'date': '2026-10-21', 'eatenKcalOther': 1840},
          {
            'date': '2026-10-22',
            'eatenKcalOther': 2101.6,
            'eatenKcalSteady': 190,
          },
          {'date': '2026-10-23', 'eatenKcalSteady': 450},
          {'date': '2026-10-24', 'eatenKcalOther': null},
        ],
      );
      final days = okValue(
        await repository.dailyTotals(
          DateTime(2026, 10, 21),
          DateTime(2026, 10, 24),
        ),
      );
      expect(days.map((d) => d.caloriesEatenOther), [1840, 2102, null, null]);
      expect(days.map((d) => d.caloriesEatenSteady), [null, 190, 450, null]);
      // Calories eaten alone is a value next to a `DailyMetric` row, but
      // not activity; Steady's own entries count as much as Cal AI's.
      expect(days.first.hasActivity, isFalse);
      expect(days.first.hasMetricValue, isTrue);
      expect(days[2].hasMetricValue, isTrue);
      expect(days.first.isEmpty, isFalse);
      expect(days.last.isEmpty, isTrue);
    });

    test('dailyTotals decodes the macros by source', () async {
      answer(
        (_) => [
          {
            'date': '2026-10-21',
            'proteinGSteady': 12.5,
            'proteinGOther': 60,
            'carbsGSteady': 18,
            'carbsGOther': null,
            'fatGSteady': 0,
            'fatGOther': 41.2,
          },
        ],
      );
      final day = okValue(
        await repository.dailyTotals(
          DateTime(2026, 10, 21),
          DateTime(2026, 10, 21),
        ),
      ).single;
      expect(day.proteinGramsSteady, 12.5);
      expect(day.proteinGramsOther, 60);
      expect(day.carbsGramsSteady, 18);
      expect(day.carbsGramsOther, isNull);
      expect(day.fatGramsSteady, 0);
      expect(day.fatGramsOther, 41.2);
      expect(day.isEmpty, isFalse);
    });

    for (final bad in [-1, 'lots', double.nan]) {
      test('a macro of $bad is an UnknownFailure', () async {
        answer(
          (_) => [
            {'date': '2026-10-21', 'proteinGOther': bad},
          ],
        );
        expect(
          errFailure(
            await repository.dailyTotals(
              DateTime(2026, 10, 21),
              DateTime(2026, 10, 21),
            ),
          ),
          isA<UnknownFailure>(),
        );
      });
    }
  });

  group('weight', () {
    test('dailyTotals decodes weightKg as a double, int or null', () async {
      answer(
        (_) => [
          {'date': '2026-10-21', 'weightKg': 81.37},
          {'date': '2026-10-22', 'weightKg': 81},
          {'date': '2026-10-23', 'weightKg': null},
        ],
      );
      final days = okValue(
        await repository.dailyTotals(
          DateTime(2026, 10, 21),
          DateTime(2026, 10, 23),
        ),
      );
      expect(days.map((d) => d.weightKg), [81.37, 81.0, null]);
      expect(days.first.hasActivity, isFalse);
      expect(days.first.isEmpty, isFalse);
    });

    const units = {
      'kg': WeightUnit.kilograms,
      'lb': WeightUnit.pounds,
      'st': WeightUnit.stones,
      'somethingNew': WeightUnit.kilograms,
    };
    for (final MapEntry(key: wire, value: unit) in units.entries) {
      test('preferredWeightUnit maps "$wire" to $unit', () async {
        answer((_) => wire);
        expect(okValue(await repository.preferredWeightUnit()), unit);
        expect(calls.single.method, 'preferredWeightUnit');
        expect(calls.single.arguments, isNull);
      });
    }

    test('preferredWeightUnit before the permission sheet is a '
        'PlatformChannelFailure', () async {
      throwPlatform(HealthKitChannel.authorizationNotDeterminedCode);
      final failure = errFailure(await repository.preferredWeightUnit());
      expect(
        (failure as PlatformChannelFailure).code,
        'authorizationNotDetermined',
      );
    });
  });

  test('no native handler (macOS) is a PlatformChannelFailure', () async {
    // No mock handler: the channel throws MissingPluginException.
    final failure = errFailure(await repository.isAvailable());
    expect(failure, isA<PlatformChannelFailure>());
    expect((failure as PlatformChannelFailure).code, 'missingPlugin');
  });

  group('weightWriteStatus', () {
    const expected = {
      'unavailable': HealthWriteStatus.unavailable,
      'notDetermined': HealthWriteStatus.notDetermined,
      'allowed': HealthWriteStatus.allowed,
      'denied': HealthWriteStatus.denied,
      'somethingNew': HealthWriteStatus.notDetermined,
    };
    for (final MapEntry(key: wire, value: status) in expected.entries) {
      test('maps "$wire" to $status', () async {
        answer((_) => wire);
        expect(okValue(await repository.weightWriteStatus()), status);
        expect(calls.single.method, 'weightWriteStatus');
      });
    }
  });

  test('requestWeightWriteAccess calls the channel once', () async {
    answer((_) => null);
    expect(okValue(await repository.requestWeightWriteAccess()), unit);
    expect(calls.single.method, 'requestWeightWriteAccess');
    expect(calls.single.arguments, isNull);
  });

  group('saveWeight', () {
    final at = DateTime.utc(2026, 12, 8, 14, 30);

    test('sends kilograms and the time in epoch milliseconds', () async {
      answer((_) => null);
      expect(
        okValue(await repository.saveWeight(kilograms: 82.4, at: at)),
        unit,
      );
      expect(calls.single.method, 'saveWeight');
      expect(calls.single.arguments, {
        'kg': 82.4,
        'at': at.millisecondsSinceEpoch,
      });
    });

    test('a refused write is a HealthWriteDeniedFailure', () async {
      throwPlatform('writeDenied', 'Not allowed');
      expect(
        errFailure(await repository.saveWeight(kilograms: 82.4, at: at)),
        isA<HealthWriteDeniedFailure>(),
      );
    });

    test('a save Health refused is a HealthWriteFailure', () async {
      throwPlatform('saveFailed', 'Disk full');
      final failure = errFailure(
        await repository.saveWeight(kilograms: 82.4, at: at),
      );
      expect(failure, isA<HealthWriteFailure>());
      expect(failure.message, 'Disk full');
    });

    test('any other platform error is a PlatformChannelFailure', () async {
      throwPlatform('invalidArguments', 'Bad');
      final failure = errFailure(
        await repository.saveWeight(kilograms: 82.4, at: at),
      );
      expect(failure, isA<PlatformChannelFailure>());
      expect((failure as PlatformChannelFailure).code, 'invalidArguments');
    });

    for (final kg in [0.0, -1.0, 1000.0, double.nan, double.infinity]) {
      test('rejects $kg kg without calling the channel', () async {
        answer((_) => null);
        expect(
          errFailure(await repository.saveWeight(kilograms: kg, at: at)),
          isA<ValidationFailure>(),
        );
        expect(calls, isEmpty);
      });
    }
  });

  group('food', () {
    // 8:30 on Nov 26th: entries may be from Nov 25th 00:00 to now.
    final now = DateTime(2026, 11, 26, 8, 30);
    late MethodChannelHealthKitRepository food;

    setUp(() {
      food = MethodChannelHealthKitRepository(clock: () => now);
    });

    final latte = HealthFoodEntry(
      entryId: '6F1C',
      mealId: 'A93D',
      kcal: 190,
      at: DateTime(2026, 11, 26, 8, 10),
      name: 'Latte',
      amount: '12 oz',
      proteinGrams: 10,
      carbsGrams: 15,
      fatGrams: 7.5,
      estimated: true,
    );
    final banana = HealthFoodEntry(
      entryId: '7B2E',
      mealId: 'A93D',
      kcal: 105,
      at: DateTime(2026, 11, 26, 8, 10),
    );

    group('foodWriteStatus', () {
      const expected = {
        'unavailable': HealthWriteStatus.unavailable,
        'notDetermined': HealthWriteStatus.notDetermined,
        'allowed': HealthWriteStatus.allowed,
        'denied': HealthWriteStatus.denied,
        'somethingNew': HealthWriteStatus.notDetermined,
      };
      for (final MapEntry(key: wire, value: status) in expected.entries) {
        test('maps "$wire" to $status', () async {
          answer((_) => wire);
          expect(okValue(await food.foodWriteStatus()), status);
          expect(calls.single.method, 'foodWriteStatus');
          expect(calls.single.arguments, isNull);
        });
      }
    });

    test('requestFoodWriteAccess calls the channel once and saves '
        'nothing', () async {
      answer((_) => null);
      expect(okValue(await food.requestFoodWriteAccess()), unit);
      expect(calls.map((c) => c.method), ['requestFoodWriteAccess']);
      expect(calls.single.arguments, isNull);
    });

    test('saveFoodEntries sends every entry in the wire shape', () async {
      answer((_) => null);
      expect(okValue(await food.saveFoodEntries([latte, banana])), unit);
      expect(calls.single.method, 'saveFoodEntries');
      expect(calls.single.arguments, {
        'entries': [
          {
            'entryId': '6F1C',
            'mealId': 'A93D',
            'kcal': 190,
            'at': latte.at.millisecondsSinceEpoch,
            'name': 'Latte',
            'amount': '12 oz',
            'proteinG': 10.0,
            'carbsG': 15.0,
            'fatG': 7.5,
            'estimated': true,
            'mealName': null,
            'mealTemplateId': null,
          },
          {
            'entryId': '7B2E',
            'mealId': 'A93D',
            'kcal': 105,
            'at': banana.at.millisecondsSinceEpoch,
            'name': null,
            'amount': null,
            'proteinG': null,
            'carbsG': null,
            'fatG': null,
            'estimated': false,
            'mealName': null,
            'mealTemplateId': null,
          },
        ],
      });
    });

    test(
      'saveFoodEntries sends a meal’s name and template id (#367)',
      () async {
        answer((_) => null);
        expect(
          okValue(
            await food.saveFoodEntries([
              latte.copyWith(
                mealName: 'Post-gym bowl',
                mealTemplateId: 'meal-7',
              ),
            ]),
          ),
          unit,
        );
        final sent = (calls.single.arguments as Map)['entries'] as List;
        expect((sent.single as Map)['mealName'], 'Post-gym bowl');
        expect((sent.single as Map)['mealTemplateId'], 'meal-7');
      },
    );

    test('a blank or 61-character meal name is refused before the channel '
        '(#367)', () async {
      for (final bad in ['  ', 'x' * 61]) {
        final result = await food.saveFoodEntries([
          latte.copyWith(mealName: bad),
        ]);
        expect(result, isA<Err<Unit>>(), reason: bad);
      }
      expect(calls, isEmpty);
    });

    final invalid = <String, HealthFoodEntry>{
      '0 kcal': latte.copyWith(kcal: 0),
      '5,001 kcal': latte.copyWith(kcal: 5001),
      '1,001 g of carbs': latte.copyWith(carbsGrams: 1001),
      'negative fat': latte.copyWith(fatGrams: -1),
      'a time after now': latte.copyWith(
        at: now.add(const Duration(minutes: 1)),
      ),
      'a time before yesterday': latte.copyWith(
        at: DateTime(2026, 11, 24, 23, 59),
      ),
    };
    for (final MapEntry(key: what, value: entry) in invalid.entries) {
      test('rejects $what without calling the channel', () async {
        answer((_) => null);
        expect(
          errFailure(await food.saveFoodEntries([banana, entry])),
          isA<ValidationFailure>(),
        );
        expect(calls, isEmpty);
      });
    }

    test('a refused write is a HealthWriteDeniedFailure', () async {
      throwPlatform('writeDenied', 'Not allowed');
      expect(
        errFailure(await food.saveFoodEntries([latte])),
        isA<HealthWriteDeniedFailure>(),
      );
    });

    test('a save or delete Health refused is a HealthWriteFailure', () async {
      throwPlatform('saveFailed', 'Protected data is unavailable');
      expect(
        errFailure(await food.saveFoodEntries([latte])),
        isA<HealthWriteFailure>(),
      );
      throwPlatform('deleteFailed', 'Old samples stayed');
      expect(
        errFailure(await food.saveFoodEntries([latte])),
        isA<HealthWriteFailure>(),
      );
      expect(
        errFailure(await food.deleteFoodEntries({'6F1C'})),
        isA<HealthWriteFailure>(),
      );
    });

    test('deleteFoodEntries sends the ids, and nothing for none', () async {
      answer((_) => null);
      expect(okValue(await food.deleteFoodEntries({})), unit);
      expect(calls, isEmpty);
      expect(okValue(await food.deleteFoodEntries({'6F1C', '7B2E'})), unit);
      expect(calls.single.method, 'deleteFoodEntries');
      expect(calls.single.arguments, {
        'entryIds': ['6F1C', '7B2E'],
      });
    });

    test('steadyFoodEntries asks for the local day and decodes', () async {
      answer(
        (_) => [
          {
            'entryId': '6F1C',
            'mealId': 'A93D',
            'kcal': 190,
            'at': latte.at.millisecondsSinceEpoch,
            'name': 'Latte',
            'amount': '12 oz',
            'proteinG': 10,
            'carbsG': 15,
            'fatG': 7.5,
            'estimated': true,
          },
          {
            'entryId': '7B2E',
            'mealId': 'A93D',
            'kcal': 105,
            'at': banana.at.millisecondsSinceEpoch,
          },
        ],
      );
      final entries = okValue(
        await food.steadyFoodEntries(DateTime(2026, 11, 26, 14)),
      );
      expect(calls.single.method, 'steadyFoodEntries');
      expect(calls.single.arguments, {'date': '2026-11-26'});
      expect(entries, [latte, banana]);
    });

    test('steadyFoodEntries reads a meal’s name and template id, and an '
        'entry from before meals has neither (#367)', () async {
      answer(
        (_) => [
          {
            'entryId': '6F1C',
            'mealId': 'A93D',
            'kcal': 190,
            'at': latte.at.millisecondsSinceEpoch,
            'mealName': 'Post-gym bowl',
            'mealTemplateId': 'meal-7',
          },
          {
            'entryId': '7B2E',
            'mealId': 'A93D',
            'kcal': 105,
            'at': banana.at.millisecondsSinceEpoch,
            'mealName': null,
            'mealTemplateId': null,
          },
        ],
      );
      final entries = okValue(
        await food.steadyFoodEntries(DateTime(2026, 11, 26, 14)),
      );
      expect(entries.first.mealName, 'Post-gym bowl');
      expect(entries.first.mealTemplateId, 'meal-7');
      expect(entries.last.mealName, isNull);
      expect(entries.last.mealTemplateId, isNull);
    });

    test(
      'steadyFoodEntriesBetween asks for the local days and decodes',
      () async {
        answer(
          (_) => [
            {
              'entryId': '7B2E',
              'mealId': 'A93D',
              'kcal': 105,
              'at': banana.at.millisecondsSinceEpoch,
            },
          ],
        );
        final entries = okValue(
          await food.steadyFoodEntriesBetween(
            DateTime(2026, 10, 28, 9),
            DateTime(2026, 11, 26, 14),
          ),
        );
        expect(calls.single.method, 'steadyFoodEntriesBetween');
        expect(calls.single.arguments, {
          'start': '2026-10-28',
          'end': '2026-11-26',
        });
        expect(entries, [banana]);
      },
    );

    test('steadyFoodEntriesBetween refuses a start after the end, '
        'without calling Health', () async {
      answer((_) => <Object?>[]);
      expect(
        errFailure(
          await food.steadyFoodEntriesBetween(
            DateTime(2026, 11, 27),
            DateTime(2026, 11, 26, 23),
          ),
        ),
        isA<ValidationFailure>(),
      );
      expect(calls, isEmpty);
    });

    for (final bad in <Object?>[
      'nope',
      [
        {'entryId': '', 'mealId': 'm', 'kcal': 1, 'at': 0},
      ],
      [
        {'entryId': 'e', 'mealId': 'm', 'at': 0},
      ],
      [
        {'entryId': 'e', 'mealId': 'm', 'kcal': 1, 'at': 'noon'},
      ],
    ]) {
      test('steadyFoodEntries: $bad is an UnknownFailure', () async {
        answer((_) => bad);
        expect(
          errFailure(await food.steadyFoodEntries(DateTime(2026, 11, 26))),
          isA<UnknownFailure>(),
        );
      });
    }

    test('hasSteadyFoodEntries asks with no arguments', () async {
      for (final answerWith in [true, false]) {
        calls.clear();
        answer((_) => answerWith);
        expect(okValue(await food.hasSteadyFoodEntries()), answerWith);
        expect(calls.single.method, 'hasSteadyFoodEntries');
        expect(calls.single.arguments, isNull);
      }
    });

    test(
      'hasSteadyFoodEntries: anything but a bool is an UnknownFailure',
      () async {
        answer((_) => 'yes');
        expect(
          errFailure(await food.hasSteadyFoodEntries()),
          isA<UnknownFailure>(),
        );
      },
    );

    test('nothing is written without an explicit save call', () async {
      // Every method but the two saves: asking, reading and deleting must
      // never call a save on the native side (5.1.3(ii): only values the
      // person saved reach Health).
      answer(
        (call) => switch (call.method) {
          'isAvailable' => true,
          'authorizationStatus' => 'requested',
          'foodWriteStatus' || 'weightWriteStatus' => 'notDetermined',
          'preferredWeightUnit' => 'kg',
          'dailyTotals' ||
          'steadyFoodEntries' ||
          'steadyFoodEntriesBetween' => <Object?>[],
          'hasSteadyFoodEntries' => false,
          _ => null,
        },
      );
      await food.isAvailable();
      await food.authorizationStatus();
      await food.requestAuthorization();
      await food.dailyTotals(DateTime(2026, 11, 25), now);
      await food.preferredWeightUnit();
      await food.weightWriteStatus();
      await food.requestWeightWriteAccess();
      await food.foodWriteStatus();
      await food.requestFoodWriteAccess();
      await food.steadyFoodEntries(now);
      await food.steadyFoodEntriesBetween(DateTime(2026, 11), now);
      await food.hasSteadyFoodEntries();
      await food.deleteFoodEntries({'6F1C'});
      expect(
        calls.map((c) => c.method),
        isNot(anyOf(contains('saveFoodEntries'), contains('saveWeight'))),
      );
    });
  });

  group('wire dates', () {
    test('format pads and parse round-trips to local midnight', () {
      expect(formatHealthDate(DateTime(2026, 3, 4, 23, 59)), '2026-03-04');
      expect(formatHealthDate(DateTime(7, 1, 2)), '0007-01-02');
      expect(parseHealthDate('2026-03-04'), DateTime(2026, 3, 4));
    });

    test('format rejects years outside 0000 to 9999', () {
      expect(formatHealthDate(DateTime(0)), '0000-01-01');
      expect(formatHealthDate(DateTime(9999, 12, 31)), '9999-12-31');
      expect(() => formatHealthDate(DateTime(-1)), throwsRangeError);
      expect(() => formatHealthDate(DateTime(10000)), throwsRangeError);
    });

    test('format uses the local calendar day of a UTC DateTime', () {
      final utc = utcWithDifferentLocalDay();
      if (utc == null) {
        markTestSkipped('Local time is UTC here: no differing day to test');
        return;
      }
      final local = utc.toLocal();
      expect(local.day, isNot(utc.day));
      expect(formatHealthDate(utc), formatHealthDate(local));
    });
  });

  group('weighIns and dailyHistory', () {
    test('weighIns takes no arguments and decodes days', () async {
      answer(
        (_) => [
          {'date': '2024-11-01', 'weightKg': 90.5},
          {'date': '2026-12-14', 'weightKg': 82},
        ],
      );
      expect(okValue(await repository.weighIns()), [
        (day: DateTime(2024, 11), kg: 90.5),
        (day: DateTime(2026, 12, 14), kg: 82.0),
      ]);
      expect(calls.single.method, 'weighIns');
      expect(calls.single.arguments, isNull);
    });

    test('dailyHistory leaves out a null start', () async {
      answer(
        (_) => [
          {'date': '2026-12-01', 'steps': 4000},
        ],
      );
      final end = DateTime(2026, 12, 14, 9);
      expect(
        okValue(
          await repository.dailyHistory(
            HealthHistoryKind.steps,
            start: null,
            end: end,
          ),
        ),
        [HealthDayTotals(date: DateTime(2026, 12), steps: 4000)],
      );
      await repository.dailyHistory(
        HealthHistoryKind.eaten,
        start: DateTime(2026),
        end: end,
      );
      expect(calls.map((c) => c.method), everyElement('dailyHistory'));
      expect(calls.first.arguments, {'kind': 'steps', 'end': '2026-12-14'});
      expect(calls.last.arguments, {
        'kind': 'eaten',
        'start': '2026-01-01',
        'end': '2026-12-14',
      });
    });

    test('a start after the end never reaches the channel', () async {
      final result = await repository.dailyHistory(
        HealthHistoryKind.burned,
        start: DateTime(2026, 12, 15),
        end: DateTime(2026, 12, 14),
      );
      expect(errFailure(result), isA<ValidationFailure>());
      expect(calls, isEmpty);
    });

    test('a failed query is a Failure, not an empty history', () async {
      throwPlatform('queryFailed', 'locked');
      expect(errFailure(await repository.weighIns()), isA<Failure>());
      expect(
        errFailure(
          await repository.dailyHistory(
            HealthHistoryKind.steps,
            start: null,
            end: DateTime(2026, 12, 14),
          ),
        ),
        isA<Failure>(),
      );
    });
  });
}

/// A UTC instant whose local calendar day differs from its UTC one in the
/// test's time zone (CI runs with `TZ=America/Chicago`), or `null` when
/// local time is UTC. 01:00 UTC is the previous local day west of UTC;
/// 23:00 UTC is the next local day east of it.
DateTime? utcWithDifferentLocalDay() {
  for (final utc in [
    DateTime.utc(2026, 10, 22, 1),
    DateTime.utc(2026, 10, 21, 23),
  ]) {
    if (utc.toLocal().day != utc.day) return utc;
  }
  return null;
}
