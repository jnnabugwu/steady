import 'package:failures/failures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_sync_data/health_sync_data.dart';
import 'package:health_sync_domain/health_sync_domain.dart';

void main() {
  test('requestAuthorization moves notDetermined to requested', () async {
    final repo = InMemoryHealthKitRepository();
    await repo.requestAuthorization();
    expect(
      (await repo.authorizationStatus() as Ok).value,
      HealthAuthorizationStatus.requested,
    );
    expect(repo.requestAuthorizationCalls, 1);
  });

  test('dailyTotals fills the range, one row per day', () async {
    final repo = InMemoryHealthKitRepository(
      days: [HealthDayTotals(date: DateTime(2026, 10, 22), steps: 5)],
    );
    final result = await repo.dailyTotals(
      DateTime(2026, 10, 21),
      DateTime(2026, 10, 23, 12),
    );
    expect((result as Ok<List<HealthDayTotals>>).value, [
      HealthDayTotals(date: DateTime(2026, 10, 21)),
      HealthDayTotals(date: DateTime(2026, 10, 22), steps: 5),
      HealthDayTotals(date: DateTime(2026, 10, 23)),
    ]);
  });

  test('days are keyed and dated by local calendar day', () async {
    final repo = InMemoryHealthKitRepository(
      days: [HealthDayTotals(date: DateTime(2026, 10, 22, 15), steps: 5)],
    );
    final result = await repo.dailyTotals(
      DateTime(2026, 10, 22),
      DateTime(2026, 10, 22),
    );
    expect((result as Ok<List<HealthDayTotals>>).value, [
      HealthDayTotals(date: DateTime(2026, 10, 22), steps: 5),
    ]);
  });

  test('dailyTotals converts UTC bounds to local days', () async {
    final repo = InMemoryHealthKitRepository();
    final start = DateTime.utc(2026, 10, 21, 12);
    final end = DateTime.utc(2026, 10, 22, 12);
    final result = await repo.dailyTotals(start, end);
    final startDay = start.toLocal();
    final endDay = end.toLocal();
    expect((result as Ok<List<HealthDayTotals>>).value, [
      for (
        var d = DateTime(startDay.year, startDay.month, startDay.day);
        !d.isAfter(DateTime(endDay.year, endDay.month, endDay.day));
        d = DateTime(d.year, d.month, d.day + 1)
      )
        HealthDayTotals(date: d),
    ]);
  });

  test('dailyTotals rejects start after end', () async {
    final repo = InMemoryHealthKitRepository();
    expect(
      await repo.dailyTotals(DateTime(2026, 10, 23), DateTime(2026, 10, 22)),
      isA<Err<List<HealthDayTotals>>>().having(
        (e) => e.failure,
        'failure',
        isA<ValidationFailure>(),
      ),
    );
  });

  test('dailyTotals rejects years outside 0000 to 9999', () async {
    final repo = InMemoryHealthKitRepository();
    for (final (start, end) in [
      (DateTime(-1, 12, 31), DateTime(2026)),
      (DateTime(2026), DateTime(10000)),
    ]) {
      expect(
        await repo.dailyTotals(start, end),
        isA<Err<List<HealthDayTotals>>>().having(
          (e) => e.failure,
          'failure',
          isA<ValidationFailure>(),
        ),
      );
    }
  });

  test('failure makes every method an Err', () async {
    final repo = InMemoryHealthKitRepository()
      ..failure = const UnknownFailure('nope');
    expect(await repo.isAvailable(), isA<Err<bool>>());
    expect(
      await repo.authorizationStatus(),
      isA<Err<HealthAuthorizationStatus>>(),
    );
    expect(await repo.requestAuthorization(), isA<Err<Unit>>());
    expect(
      await repo.dailyTotals(DateTime(2026), DateTime(2026)),
      isA<Err<List<HealthDayTotals>>>(),
    );
    expect(await repo.preferredWeightUnit(), isA<Err<WeightUnit>>());
  });

  test('preferredWeightUnit returns weightUnit once requested', () async {
    final repo = InMemoryHealthKitRepository(
      status: HealthAuthorizationStatus.requested,
      weightUnit: WeightUnit.pounds,
    );
    expect(
      await repo.preferredWeightUnit(),
      isA<Ok<WeightUnit>>().having((r) => r.value, 'value', WeightUnit.pounds),
    );
  });

  test('preferredWeightUnit before the permission sheet fails like the '
      'native side, and succeeds after it', () async {
    final repo = InMemoryHealthKitRepository(weightUnit: WeightUnit.pounds);
    final before = await repo.preferredWeightUnit();
    expect(
      before,
      isA<Err<WeightUnit>>().having(
        (r) => (r.failure as PlatformChannelFailure).code,
        'code',
        HealthKitChannel.authorizationNotDeterminedCode,
      ),
    );
    await repo.requestAuthorization();
    expect(
      await repo.preferredWeightUnit(),
      isA<Ok<WeightUnit>>().having((r) => r.value, 'value', WeightUnit.pounds),
    );
  });

  test('preferredWeightUnit where Health is unavailable fails', () async {
    final repo = InMemoryHealthKitRepository(
      status: HealthAuthorizationStatus.unavailable,
    );
    expect(
      await repo.preferredWeightUnit(),
      isA<Err<WeightUnit>>().having(
        (r) => (r.failure as PlatformChannelFailure).code,
        'code',
        HealthKitChannel.unavailableCode,
      ),
    );
  });

  group('writing weight', () {
    final at = DateTime(2026, 12, 8, 7, 15);

    test('asking moves notDetermined to the answer, and leaves reading the '
        'other types unasked', () async {
      final repo = InMemoryHealthKitRepository();
      await repo.requestWeightWriteAccess();
      expect(repo.writeStatus, HealthWriteStatus.allowed);
      expect(repo.status, HealthAuthorizationStatus.notDetermined);

      final refused = InMemoryHealthKitRepository(allowWriteWhenAsked: false);
      await refused.requestWeightWriteAccess();
      expect(refused.writeStatus, HealthWriteStatus.denied);
    });

    test('asking again after a "no" changes nothing', () async {
      final repo = InMemoryHealthKitRepository(
        writeStatus: HealthWriteStatus.denied,
      );
      await repo.requestWeightWriteAccess();
      expect(repo.writeStatus, HealthWriteStatus.denied);
      expect(repo.requestWeightWriteAccessCalls, 1);
    });

    test("a saved weight is the day's reading", () async {
      final repo = InMemoryHealthKitRepository(
        writeStatus: HealthWriteStatus.allowed,
      );
      expect(await repo.saveWeight(kilograms: 82.4, at: at), const Ok(unit));
      expect(repo.savedWeights.single, (kilograms: 82.4, at: at));
      final days = await repo.dailyTotals(at, at);
      expect((days as Ok<List<HealthDayTotals>>).value.single.weightKg, 82.4);
    });

    test('without permission, saving fails and saves nothing', () async {
      final repo = InMemoryHealthKitRepository();
      final result = await repo.saveWeight(kilograms: 82.4, at: at);
      expect((result as Err<Unit>).failure, isA<HealthWriteDeniedFailure>());
      expect(repo.savedWeights, isEmpty);
    });

    test(
      'where Health is unavailable, writing is too, as on the iPhone',
      () async {
        final repo = InMemoryHealthKitRepository(
          status: HealthAuthorizationStatus.unavailable,
        );
        expect(
          (await repo.weightWriteStatus() as Ok<HealthWriteStatus>).value,
          HealthWriteStatus.unavailable,
        );
        for (final result in [
          await repo.requestWeightWriteAccess(),
          await repo.saveWeight(kilograms: 82.4, at: at),
        ]) {
          final failure = (result as Err<Unit>).failure;
          expect((failure as PlatformChannelFailure).code, 'unavailable');
        }
        expect(repo.writeStatus, HealthWriteStatus.notDetermined);
        expect(repo.savedWeights, isEmpty);
      },
    );
  });

  group('writing food', () {
    final now = DateTime(2026, 11, 26, 12);
    final day = DateTime(2026, 11, 26);
    HealthFoodEntry entry(String id, int kcal, {double? protein}) =>
        HealthFoodEntry(
          entryId: id,
          mealId: 'meal',
          kcal: kcal,
          at: DateTime(2026, 11, 26, 8),
          proteinGrams: protein,
        );

    InMemoryHealthKitRepository repo({
      HealthWriteStatus food = HealthWriteStatus.allowed,
    }) => InMemoryHealthKitRepository(
      status: HealthAuthorizationStatus.requested,
      foodWritePermission: food,
      clock: () => now,
      days: [HealthDayTotals(date: day, caloriesEatenOther: 1800)],
    );

    Future<HealthDayTotals> today(InMemoryHealthKitRepository r) async =>
        (await r.dailyTotals(day, day) as Ok<List<HealthDayTotals>>)
            .value
            .single;

    test("saved food is Steady's own, next to other apps'", () async {
      final r = repo();
      await r.saveFoodEntries([entry('a', 200, protein: 5), entry('b', 150)]);
      final totals = await today(r);
      expect(totals.caloriesEatenOther, 1800);
      expect(totals.caloriesEatenSteady, 350);
      expect(totals.proteinGramsSteady, 5);
      expect(totals.carbsGramsSteady, isNull);
      expect(totals.caloriesEatenWith(), 2150);
    });

    test('saving an existing id replaces it; deleting removes it', () async {
      final r = repo();
      await r.saveFoodEntries([entry('a', 200), entry('b', 150)]);
      await r.saveFoodEntries([entry('a', 250)]);
      expect((await today(r)).caloriesEatenSteady, 400);
      expect(
        (await r.steadyFoodEntries(day) as Ok<List<HealthFoodEntry>>).value.map(
          (e) => (e.entryId, e.kcal),
        ),
        [('a', 250), ('b', 150)],
      );
      await r.deleteFoodEntries({'a', 'b', 'gone'});
      expect((await today(r)).caloriesEatenSteady, isNull);
    });

    test(
      'hasSteadyFoodEntries follows what Steady saved, on any day',
      () async {
        Future<bool> has(InMemoryHealthKitRepository r) async =>
            (await r.hasSteadyFoodEntries() as Ok<bool>).value;
        final r = repo();
        expect(await has(r), isFalse);
        await r.saveFoodEntries([entry('a', 200)]);
        expect(await has(r), isTrue);
        await r.deleteFoodEntries({'a'});
        expect(await has(r), isFalse);
        // Before food was ever asked about: none, not an error.
        expect(await has(repo(food: HealthWriteStatus.notDetermined)), isFalse);
        // Where Health isn't available: the channel's `unavailable` code.
        final unavailable = await InMemoryHealthKitRepository(
          status: HealthAuthorizationStatus.unavailable,
        ).hasSteadyFoodEntries();
        expect(
          ((unavailable as Err<bool>).failure as PlatformChannelFailure).code,
          HealthKitChannel.unavailableCode,
        );
      },
    );

    test('macros round-trip (#232): written, read back as the entry and '
        "in the day's totals beside other apps', edited, deleted", () async {
      final r = InMemoryHealthKitRepository(
        status: HealthAuthorizationStatus.requested,
        foodWritePermission: HealthWriteStatus.allowed,
        clock: () => now,
        days: [
          HealthDayTotals(
            date: day,
            caloriesEatenOther: 600,
            proteinGramsOther: 30,
            carbsGramsOther: 70,
          ),
        ],
      );
      final latte = HealthFoodEntry(
        entryId: 'latte',
        mealId: 'meal',
        kcal: 190,
        at: DateTime(2026, 11, 26, 8),
        proteinGrams: 10,
        carbsGrams: 15,
        fatGrams: 7.5,
        estimated: true,
      );
      await r.saveFoodEntries([latte]);
      expect(
        (await r.steadyFoodEntries(day) as Ok<List<HealthFoodEntry>>).value,
        [latte],
      );
      var totals = await today(r);
      expect(
        (totals.proteinGramsSteady, totals.carbsGramsSteady),
        (10.0, 15.0),
      );
      expect(totals.fatGramsSteady, 7.5);
      expect(
        (totals.proteinGrams, totals.carbsGrams, totals.fatGrams),
        (40.0, 85.0, 7.5),
      );

      // An edit without fat drops it: nothing of the old save is left.
      await r.saveFoodEntries([
        latte.copyWith(proteinGrams: 12, fatGrams: null),
      ]);
      totals = await today(r);
      expect(totals.proteinGramsSteady, 12);
      expect(totals.fatGramsSteady, isNull);
      expect(totals.fatGrams, isNull);

      await r.deleteFoodEntries({'latte'});
      totals = await today(r);
      expect(
        (
          totals.proteinGramsSteady,
          totals.carbsGramsSteady,
          totals.fatGramsSteady,
        ),
        (null, null, null),
      );
      // Other apps' macros are never touched.
      expect((totals.proteinGrams, totals.carbsGrams), (30.0, 70.0));
    });

    test('without permission, saving fails and saves nothing', () async {
      for (final status in [
        HealthWriteStatus.notDetermined,
        HealthWriteStatus.denied,
      ]) {
        final r = repo(food: status);
        expect(
          (await r.saveFoodEntries([entry('a', 200)]) as Err<Unit>).failure,
          isA<HealthWriteDeniedFailure>(),
        );
        expect(r.foodEntries, isEmpty);
      }
    });

    test('an invalid entry saves nothing', () async {
      final r = repo();
      expect(
        (await r.saveFoodEntries([entry('a', 200), entry('b', 0)]) as Err<Unit>)
            .failure,
        isA<ValidationFailure>(),
      );
      expect(r.foodEntries, isEmpty);
    });

    test('asking moves notDetermined to the answer, and writes nothing', () {
      final r = repo(food: HealthWriteStatus.notDetermined);
      final refused = InMemoryHealthKitRepository(
        allowFoodWriteWhenAsked: false,
      );
      return Future.wait([
        r.requestFoodWriteAccess(),
        refused.requestFoodWriteAccess(),
      ]).then((_) {
        expect(r.foodWritePermission, HealthWriteStatus.allowed);
        expect(refused.foodWritePermission, HealthWriteStatus.denied);
        expect(r.foodEntries, isEmpty);
        expect(r.saveFoodEntriesCalls, isEmpty);
      });
    });

    test('a denied answer before the sheet was shown (iOS 27) is asked; '
        'an answered sheet never changes', () async {
      final unasked = InMemoryHealthKitRepository(
        foodWritePermission: HealthWriteStatus.denied,
        foodWriteSheetAnswered: false,
      );
      final answered = InMemoryHealthKitRepository(
        foodWritePermission: HealthWriteStatus.denied,
      );
      await unasked.requestFoodWriteAccess();
      await answered.requestFoodWriteAccess();
      expect(unasked.foodWritePermission, HealthWriteStatus.allowed);
      expect(answered.foodWritePermission, HealthWriteStatus.denied);
    });

    test('steadyFoodEntriesBetween reads the local days in range, oldest '
        'first', () async {
      final r = repo();
      await r.saveFoodEntries([
        entry('today', 200),
        HealthFoodEntry(
          entryId: 'yesterday',
          mealId: 'meal',
          kcal: 300,
          at: DateTime(2026, 11, 25, 19),
        ),
      ]);
      List<String> ids(Result<List<HealthFoodEntry>> result) => [
        for (final e in (result as Ok<List<HealthFoodEntry>>).value) e.entryId,
      ];
      expect(ids(await r.steadyFoodEntriesBetween(DateTime(2026, 11), now)), [
        'yesterday',
        'today',
      ]);
      expect(ids(await r.steadyFoodEntriesBetween(day, day)), ['today']);
      expect(
        (await r.steadyFoodEntriesBetween(now, DateTime(2026, 11, 25))
                as Err<List<HealthFoodEntry>>)
            .failure,
        isA<ValidationFailure>(),
      );
    });
  });

  group('workouts', () {
    HealthWorkout workout(String type, DateTime start) => HealthWorkout(
      activityType: type,
      start: start,
      end: start.add(const Duration(hours: 1)),
      durationSeconds: 3600,
    );

    test(
      'workoutsBetween returns those that started in range, oldest first',
      () async {
        final health = InMemoryHealthKitRepository(
          clock: () => DateTime(2026, 12, 14),
        );
        health.workouts.addAll([
          workout('yoga', DateTime(2026, 12, 12)),
          workout('tennis', DateTime(2026, 12, 10)),
          workout('running', DateTime(2026, 12)),
        ]);
        final result = await health.workoutsBetween(
          DateTime(2026, 12, 9),
          DateTime(2026, 12, 13),
        );
        expect(
          (result as Ok<List<HealthWorkout>>).value.map((w) => w.activityType),
          ['tennis', 'yoga'],
        );
        final types = await health.recordedWorkoutTypes(
          since: DateTime(2026, 11),
        );
        expect((types as Ok<List<RecordedWorkoutType>>).value, hasLength(3));
      },
    );

    test(
      'recordedWorkoutTypes is an Err when failing, even for a future since',
      () async {
        final health = InMemoryHealthKitRepository(
          clock: () => DateTime(2026, 12, 14),
        )..failure = const UnknownFailure('x');
        expect(
          await health.recordedWorkoutTypes(since: DateTime(2027)),
          isA<Err<List<RecordedWorkoutType>>>(),
        );
      },
    );

    test(
      'a failure and a reversed range are Errs; asking is counted',
      () async {
        final health = InMemoryHealthKitRepository();
        expect(
          await health.workoutsBetween(DateTime(2026, 2), DateTime(2026)),
          isA<Err<List<HealthWorkout>>>(),
        );
        await health.requestWorkoutAccess();
        expect(health.requestWorkoutAccessCalls, 1);
        health.failure = const UnknownFailure('x');
        expect(
          await health.workoutsBetween(DateTime(2026), DateTime(2026, 2)),
          isA<Err<List<HealthWorkout>>>(),
        );
      },
    );
  });

  test('dailyHistory has only the days and fields of its kind', () async {
    final repo = InMemoryHealthKitRepository(
      days: [
        HealthDayTotals(date: DateTime(2026, 10, 22), steps: 5, weightKg: 80),
        HealthDayTotals(date: DateTime(2026, 10, 20), steps: 3),
        HealthDayTotals(date: DateTime(2026, 10, 21), weightKg: 81),
      ],
    );
    final result = await repo.dailyHistory(
      HealthHistoryKind.steps,
      start: null,
      end: DateTime(2026, 10, 23),
    );
    expect((result as Ok<List<HealthDayTotals>>).value, [
      HealthDayTotals(date: DateTime(2026, 10, 20), steps: 3),
      HealthDayTotals(date: DateTime(2026, 10, 22), steps: 5),
    ]);
  });
}
