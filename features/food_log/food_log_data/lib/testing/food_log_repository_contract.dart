import 'package:failures/failures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_log_domain/food_log_domain.dart';

/// Builds a fresh, empty food log for one contract test: writing starts at
/// [access]; the permission sheet answers [allowWhenAsked]; [clock] is
/// "now".
typedef FoodLogRepositoryBuilder = FoodLogRepository Function({
  required FoodWriteAccess access,
  required bool allowWhenAsked,
  required DateTime Function() clock,
});

/// Runs the shared `FoodLogRepository` contract against whatever [build]
/// constructs: `HealthFoodLogRepository` over a stand-in for Apple Health,
/// and the domain's `InMemoryFoodLogRepository`, so the in-memory one that
/// presentation tests use behaves like the real one by construction.
///
/// Lives under `lib/testing/` so `app/` can import it. Test-only: never
/// import it from `lib/src/`.
void runFoodLogRepositoryContractTests(FoodLogRepositoryBuilder build) {
  // Noon on a Tuesday, local time: "today" in every test.
  final now = DateTime(2026, 12, 8, 12);
  final earlier = DateTime(2026, 12, 8, 8, 30);
  final yesterday = DateTime(2026, 12, 7, 19);

  FoodLogRepository repo({
    FoodWriteAccess access = FoodWriteAccess.allowed,
    bool allowWhenAsked = true,
  }) => build(access: access, allowWhenAsked: allowWhenAsked, clock: () => now);

  T ok<T>(Result<T> result) => switch (result) {
    Ok(:final value) => value,
    Err(:final failure) => fail('Expected Ok, got $failure'),
  };

  Failure failureOf(Result<Object?> result) => switch (result) {
    Err(:final failure) => failure,
    Ok(:final value) => fail('Expected Err, got Ok($value)'),
  };

  const eggs = FoodItemDraft(
    name: 'Scrambled eggs',
    amount: '2 large',
    kcal: 180,
    proteinGrams: 12,
    carbsGrams: 2,
    fatGrams: 14,
    estimated: true,
  );
  const toast = FoodItemDraft(name: 'Toast', kcal: 120);

  group('FoodLogRepository contract', () {
    group('write access', () {
      for (final access in FoodWriteAccess.values) {
        test('reads $access without asking', () async {
          expect(ok(await repo(access: access).writeAccess()), access);
        });
      }

      test('asking when not asked yet records the answer', () async {
        final allowing = repo(access: FoodWriteAccess.notAsked);
        ok(await allowing.requestWriteAccess());
        expect(ok(await allowing.writeAccess()), FoodWriteAccess.allowed);

        final denying = repo(
          access: FoodWriteAccess.notAsked,
          allowWhenAsked: false,
        );
        ok(await denying.requestWriteAccess());
        expect(ok(await denying.writeAccess()), FoodWriteAccess.denied);
      });

      test('asking again changes nothing', () async {
        final denied = repo(access: FoodWriteAccess.denied);
        ok(await denied.requestWriteAccess());
        expect(ok(await denied.writeAccess()), FoodWriteAccess.denied);
      });

      test('where Health is unavailable, asking fails', () async {
        expect(
          failureOf(
            await repo(access: FoodWriteAccess.unavailable)
                .requestWriteAccess(),
          ),
          isA<FoodLogHealthUnavailableFailure>(),
        );
      });
    });

    group('saveMeal', () {
      test('saves every item as one meal, in order, with new ids', () async {
        final log = repo();
        final saved = ok(await log.saveMeal([eggs, toast], eatenAt: earlier));
        expect(saved, hasLength(2));
        expect(saved.map((e) => e.mealId).toSet(), hasLength(1));
        expect(saved.map((e) => e.entryId).toSet(), hasLength(2));
        for (final entry in saved) {
          expect(entry.entryId.trim(), isNotEmpty);
          expect(entry.mealId.trim(), isNotEmpty);
          expect(entry.loggedAt, earlier);
        }
        expect(
          saved.first,
          FoodEntry(
            entryId: saved.first.entryId,
            mealId: saved.first.mealId,
            kcal: 180,
            loggedAt: earlier,
            name: 'Scrambled eggs',
            amount: '2 large',
            proteinGrams: 12,
            carbsGrams: 2,
            fatGrams: 14,
            estimated: true,
          ),
        );
        expect(saved.last.name, 'Toast');
        expect(saved.last.proteinGrams, isNull);
        expect(saved.last.estimated, isFalse);
        // Items saved together share a time, so their order in a read
        // isn't promised.
        expect(ok(await log.entriesFor(now)), unorderedEquals(saved));
      });

      test('a meal’s name and template id are on every entry, read back, and '
          'an edit keeps them (#367)', () async {
        final log = repo();
        final saved = ok(
          await log.saveMeal(
            [eggs, toast],
            eatenAt: earlier,
            mealName: ' Breakfast ',
            mealTemplateId: 'meal-7',
          ),
        );
        for (final entry in saved) {
          expect(entry.mealName, 'Breakfast');
          expect(entry.mealTemplateId, 'meal-7');
        }
        final read = ok(await log.entriesFor(now));
        expect(read.map((e) => e.mealName).toSet(), {'Breakfast'});
        expect(read.map((e) => e.mealTemplateId).toSet(), {'meal-7'});
        final edited = ok(
          await log.updateEntry(saved.first.copyWith(kcal: 99)),
        );
        expect(edited.mealName, 'Breakfast');
        expect(
          ok(await log.entriesFor(now)).map((e) => e.mealTemplateId).toSet(),
          {'meal-7'},
        );
      });

      test(
        'food saved without a meal has no name or template id (#367)',
        () async {
          final log = repo();
          final saved = ok(await log.saveMeal([eggs], eatenAt: earlier));
          expect(saved.single.mealName, isNull);
          expect(saved.single.mealTemplateId, isNull);
          expect(ok(await log.entriesFor(now)).single.mealName, isNull);
        },
      );

      test('a blank or too long meal name or template id saves nothing '
          '(#367)', () async {
        final log = repo();
        for (final (name, id) in [
          ('  ', 'meal-7'),
          ('x' * 61, 'meal-7'),
          ('Breakfast', ' '),
          ('Breakfast', 'y' * 61),
        ]) {
          final result = await log.saveMeal(
            [eggs],
            eatenAt: earlier,
            mealName: name,
            mealTemplateId: id,
          );
          expect(result, isA<Err<List<FoodEntry>>>(), reason: '$name $id');
        }
        expect(ok(await log.entriesFor(now)), isEmpty);
      });

      test('two meals get different meal and entry ids', () async {
        final log = repo();
        final first = ok(await log.saveMeal([eggs], eatenAt: earlier));
        final second = ok(await log.saveMeal([eggs], eatenAt: now));
        expect(first.single.mealId, isNot(second.single.mealId));
        expect(first.single.entryId, isNot(second.single.entryId));
        expect(ok(await log.entriesFor(now)), [...first, ...second]);
      });

      test('a name or amount is trimmed, and blank is none', () async {
        final log = repo();
        final saved = ok(
          await log.saveMeal([
            const FoodItemDraft(name: '  Latte ', amount: '   ', kcal: 150),
          ], eatenAt: earlier),
        );
        expect(saved.single.name, 'Latte');
        expect(saved.single.amount, isNull);
      });

      test('yesterday is allowed', () async {
        final log = repo();
        ok(await log.saveMeal([toast], eatenAt: yesterday));
        expect(ok(await log.entriesFor(yesterday)), hasLength(1));
        expect(ok(await log.entriesFor(now)), isEmpty);
      });

      final invalid = <String, (List<FoodItemDraft>, DateTime)>{
        'no items': (const [], earlier),
        'zero calories': (const [FoodItemDraft(kcal: 0)], earlier),
        'over 5,000 calories': (const [FoodItemDraft(kcal: 5001)], earlier),
        'a negative macro': (
          const [FoodItemDraft(kcal: 100, fatGrams: -1)],
          earlier,
        ),
        'a macro over 1,000 g': (
          const [FoodItemDraft(kcal: 100, carbsGrams: 1000.5)],
          earlier,
        ),
        'a macro that is not a number': (
          const [FoodItemDraft(kcal: 100, proteinGrams: double.nan)],
          earlier,
        ),
        'later than now': (const [toast], now.add(const Duration(minutes: 1))),
        'before yesterday': (const [toast], DateTime(2026, 12, 6, 23, 59)),
        'one bad item among good ones': (
          const [toast, FoodItemDraft(kcal: 9000)],
          earlier,
        ),
      };
      for (final MapEntry(key: name, value: (items, at)) in invalid.entries) {
        test('$name: a ValidationFailure, and nothing is saved', () async {
          final log = repo();
          expect(
            failureOf(await log.saveMeal(items, eatenAt: at)),
            isA<ValidationFailure>(),
          );
          expect(ok(await log.entriesFor(at)), isEmpty);
          expect(ok(await log.entriesFor(now)), isEmpty);
        });
      }

      for (final access in [FoodWriteAccess.notAsked, FoodWriteAccess.denied]) {
        test('without permission ($access): denied, nothing saved', () async {
          final log = repo(access: access);
          expect(
            failureOf(await log.saveMeal([toast], eatenAt: earlier)),
            isA<FoodLogWriteDeniedFailure>(),
          );
          expect(ok(await log.entriesFor(now)), isEmpty);
        });
      }

      test('where Health is unavailable: unavailable', () async {
        expect(
          failureOf(
            await repo(access: FoodWriteAccess.unavailable)
                .saveMeal([toast], eatenAt: earlier),
          ),
          isA<FoodLogHealthUnavailableFailure>(),
        );
      });
    });

    group('updateEntry', () {
      test('replaces the entry with the same id', () async {
        final log = repo();
        final saved = ok(await log.saveMeal([eggs, toast], eatenAt: earlier));
        final edited = saved.first.copyWith(
          kcal: 210,
          name: ' Eggs ',
          proteinGrams: null,
          loggedAt: now,
        );
        final stored = ok(await log.updateEntry(edited));
        expect(stored, edited.copyWith(name: 'Eggs'));
        final entries = ok(await log.entriesFor(now));
        expect(entries, [saved.last, stored]);
      });

      test(
        'invalid numbers: a ValidationFailure, the old entry stays',
        () async {
          final log = repo();
          final saved = ok(await log.saveMeal([toast], eatenAt: earlier));
          expect(
            failureOf(await log.updateEntry(saved.single.copyWith(kcal: 0))),
            isA<ValidationFailure>(),
          );
          expect(ok(await log.entriesFor(now)), saved);
        },
      );

      test('a blank id: a ValidationFailure', () async {
        expect(
          failureOf(
            await repo().updateEntry(
              FoodEntry(entryId: ' ', mealId: 'm', kcal: 10, loggedAt: now),
            ),
          ),
          isA<ValidationFailure>(),
        );
      });
    });

    group('deleteEntries', () {
      test('removes those entries, and ignores ids it never saved', () async {
        final log = repo();
        final saved = ok(await log.saveMeal([eggs, toast], eatenAt: earlier));
        ok(await log.deleteEntries({saved.first.entryId, 'not-there'}));
        expect(ok(await log.entriesFor(now)), [saved.last]);
      });

      test('nothing to delete is fine, even without permission', () async {
        ok(await repo(access: FoodWriteAccess.denied).deleteEntries({}));
      });

      test('without permission: denied', () async {
        expect(
          failureOf(
            await repo(access: FoodWriteAccess.denied).deleteEntries({'x'}),
          ),
          isA<FoodLogWriteDeniedFailure>(),
        );
      });
    });

    test("entriesFor reads one local day's entries, oldest first", () async {
      final log = repo();
      final late = ok(await log.saveMeal([toast], eatenAt: now));
      final early = ok(await log.saveMeal([eggs], eatenAt: earlier));
      final before = ok(await log.saveMeal([eggs], eatenAt: yesterday));
      expect(ok(await log.entriesFor(DateTime(2026, 12, 8, 23))), [
        ...early,
        ...late,
      ]);
      expect(ok(await log.entriesFor(yesterday)), before);
    });

    test('entriesBetween reads every local day in the range, oldest first, '
        'in one read', () async {
      final log = repo();
      final late = ok(await log.saveMeal([toast], eatenAt: now));
      final before = ok(await log.saveMeal([eggs], eatenAt: yesterday));
      expect(ok(await log.entriesBetween(DateTime(2026, 11, 9), now)), [
        ...before,
        ...late,
      ]);
      // Inclusive at both ends, by local day whatever the time.
      expect(
        ok(await log.entriesBetween(DateTime(2026, 12, 8, 23), now)),
        late,
      );
      expect(ok(await log.entriesBetween(yesterday, yesterday)), before);
      expect(
        failureOf(await log.entriesBetween(now, yesterday)),
        isA<ValidationFailure>(),
      );
    });

    group('hasLoggedFood', () {
      test('where Health is unavailable: unavailable', () async {
        expect(
          failureOf(
            await repo(access: FoodWriteAccess.unavailable).hasLoggedFood(),
          ),
          isA<FoodLogHealthUnavailableFailure>(),
        );
      });

      test('false before anything is saved, without asking', () async {
        final log = repo(access: FoodWriteAccess.notAsked);
        expect(ok(await log.hasLoggedFood()), isFalse);
        expect(ok(await log.writeAccess()), FoodWriteAccess.notAsked);
      });

      test('true once a meal is saved, on any day', () async {
        final log = repo();
        ok(await log.saveMeal([toast], eatenAt: yesterday));
        expect(ok(await log.hasLoggedFood()), isTrue);
      });

      test('false again once every entry is deleted', () async {
        final log = repo();
        final saved = ok(await log.saveMeal([eggs, toast], eatenAt: earlier));
        ok(await log.deleteEntries({saved.first.entryId}));
        expect(ok(await log.hasLoggedFood()), isTrue);
        ok(await log.deleteEntries({saved.last.entryId}));
        expect(ok(await log.hasLoggedFood()), isFalse);
      });
    });
  });
}
