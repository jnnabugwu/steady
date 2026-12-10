import 'package:failures/failures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_log_data/food_log_data.dart';
import 'package:food_log_data/testing/food_log_repository_contract.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_domain/testing.dart';
import 'package:health_sync_domain/health_sync_domain.dart';

import 'helpers/fake_health.dart';

HealthWriteStatus _healthStatus(FoodWriteAccess access) => switch (access) {
  FoodWriteAccess.unavailable => HealthWriteStatus.allowed,
  FoodWriteAccess.notAsked => HealthWriteStatus.notDetermined,
  FoodWriteAccess.allowed => HealthWriteStatus.allowed,
  FoodWriteAccess.denied => HealthWriteStatus.denied,
};

void main() {
  group('HealthFoodLogRepository', () {
    runFoodLogRepositoryContractTests(({
      required access,
      required allowWhenAsked,
      required clock,
    }) {
      final health = FakeHealth(
        permission: _healthStatus(access),
        allowWhenAsked: allowWhenAsked,
        available: access != FoodWriteAccess.unavailable,
        clock: clock,
      );
      return HealthFoodLogRepository(health, clock: clock);
    });
  });

  group('InMemoryFoodLogRepository', () {
    runFoodLogRepositoryContractTests(({
      required access,
      required allowWhenAsked,
      required clock,
    }) {
      return InMemoryFoodLogRepository(
        access: access,
        allowWhenAsked: allowWhenAsked,
        clock: clock,
      );
    });
  });

  group('HealthFoodLogRepository, over Health', () {
    final now = DateTime(2026, 12, 8, 12);
    late FakeHealth health;
    late int ids;
    late HealthFoodLogRepository log;

    setUp(() {
      health = FakeHealth(clock: () => now);
      ids = 0;
      log = HealthFoodLogRepository(
        health,
        newId: () => 'id-${++ids}',
        clock: () => now,
      );
    });

    Failure failureOf(Result<Object?> result) => switch (result) {
      Err(:final failure) => failure,
      Ok(:final value) => fail('Expected Err, got Ok($value)'),
    };

    test('a meal is one save of every item, with the meal id made first, '
        'and only on saveMeal', () async {
      expect(health.saves, isEmpty);
      await log.saveMeal(const [
        FoodItemDraft(
          name: 'Eggs',
          amount: '2 large',
          kcal: 180,
          proteinGrams: 12,
          estimated: true,
        ),
        FoodItemDraft(kcal: 120),
      ], eatenAt: now);
      expect(health.saves, [
        [
          HealthFoodEntry(
            entryId: 'id-2',
            mealId: 'id-1',
            kcal: 180,
            at: now,
            name: 'Eggs',
            amount: '2 large',
            proteinGrams: 12,
            estimated: true,
          ),
          HealthFoodEntry(entryId: 'id-3', mealId: 'id-1', kcal: 120, at: now),
        ],
      ]);
    });

    test('an invalid meal never reaches Health', () async {
      expect(
        failureOf(
          await log.saveMeal(const [FoodItemDraft(kcal: 0)], eatenAt: now),
        ),
        isA<ValidationFailure>(),
      );
      expect(health.saves, isEmpty);
    });

    test('an edit saves the entry again under its own id', () async {
      final entry = FoodEntry(
        entryId: 'e',
        mealId: 'm',
        kcal: 90,
        loggedAt: now,
      );
      await log.updateEntry(entry);
      expect(health.saves.single.single.entryId, 'e');
    });

    test("Health's write failure is a FoodLogHealthFailure with its "
        'message', () async {
      health.failure = const HealthWriteFailure(
        'The new values were saved, but the old ones could not be removed',
      );
      expect(
        failureOf(
          await log.saveMeal(const [FoodItemDraft(kcal: 10)], eatenAt: now),
        ),
        isA<FoodLogHealthFailure>().having(
          (f) => f.message,
          'message',
          contains('old ones could not be removed'),
        ),
      );
    });

    test('a channel failure reading is a FoodLogHealthFailure', () async {
      health.failure = const PlatformChannelFailure(
        'Could not read',
        code: 'readFailed',
      );
      expect(failureOf(await log.entriesFor(now)), isA<FoodLogHealthFailure>());
      expect(failureOf(await log.writeAccess()), isA<FoodLogHealthFailure>());
    });

    test('deletes go to Health as they are', () async {
      await log.deleteEntries({'a', 'b'});
      expect(health.deletes, [
        {'a', 'b'},
      ]);
    });

    test('reads map every field back', () async {
      final at = DateTime(2026, 12, 8, 9);
      health.entries['x'] = HealthFoodEntry(
        entryId: 'x',
        mealId: 'm',
        kcal: 300,
        at: at,
        name: 'Oats',
        amount: '1 cup',
        proteinGrams: 10.5,
        carbsGrams: 54,
        fatGrams: 6,
        estimated: true,
      );
      expect(
        await log.entriesFor(now),
        isA<Ok<List<FoodEntry>>>().having((r) => r.value, 'value', [
          FoodEntry(
            entryId: 'x',
            mealId: 'm',
            kcal: 300,
            loggedAt: at,
            name: 'Oats',
            amount: '1 cup',
            proteinGrams: 10.5,
            carbsGrams: 54,
            fatGrams: 6,
            estimated: true,
          ),
        ]),
      );
    });

    test('the default ids are random UUIDs', () {
      final id = randomFoodLogId();
      expect(
        id,
        matches(
          RegExp(
            '^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-'
            r'[0-9a-f]{12}$',
          ),
        ),
      );
      expect(randomFoodLogId(), isNot(id));
    });
  });
}
