import 'package:failures/failures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_log_domain/food_log_domain.dart';

/// Runs the shared `SavedFoodRepository` contract against whatever [build]
/// constructs, each test on a fresh, empty store whose "now" is [build]'s
/// `clock`: `FileSavedFoodRepository` on a file in a real temp directory,
/// and the domain's `InMemorySavedFoodRepository`, so the in-memory one
/// that presentation tests use behaves like the real store by construction.
///
/// What a file does across launches, or when it's damaged, is the file
/// store's own tests. Lives under `lib/testing/` so `app/` can import it.
/// Test-only: never import it from `lib/src/`.
void runSavedFoodRepositoryContractTests(
  SavedFoodRepository Function({required DateTime Function() clock}) build,
) {
  late DateTime now;
  late SavedFoodRepository store;

  setUp(() {
    // A local clock: the store keeps savedAt in UTC.
    now = DateTime(2026, 12, 9, 12, 30);
    store = build(clock: () => now);
  });

  T ok<T>(Result<T> result) => switch (result) {
    Ok(:final value) => value,
    Err(:final failure) => fail('Expected Ok, got $failure'),
  };

  Failure failureOf(Result<Object?> result) => switch (result) {
    Err(:final failure) => failure,
    Ok(:final value) => fail('Expected Err, got Ok($value)'),
  };

  const oatmeal = FoodItemDraft(
    name: ' Oatmeal ',
    amount: '1 cup ',
    kcal: 150,
    proteinGrams: 5.5,
    carbsGrams: 27,
    fatGrams: 3,
    estimated: true,
  );
  const latte = FoodItemDraft(name: 'latte', kcal: 190);

  group('SavedFoodRepository contract', () {
    test('a new store has no saved foods', () async {
      expect(ok(await store.savedFoods()), isEmpty);
    });

    test('adding keeps the name, amount, calories and macros, trimmed, with '
        'a new id and the time', () async {
      final saved = ok(await store.addSavedFood(oatmeal));
      expect(saved.id, isNotEmpty);
      expect(saved.name, 'Oatmeal');
      expect(saved.amount, '1 cup');
      expect(saved.kcal, 150);
      expect(saved.proteinGrams, 5.5);
      expect(saved.carbsGrams, 27);
      expect(saved.fatGrams, 3);
      expect(saved.estimated, isTrue);
      expect(saved.savedAt, now.toUtc());
      expect(saved.savedAt.isUtc, isTrue);
      expect(ok(await store.savedFoods()), [saved]);
    });

    test('lists by name, A to Z, ignoring case', () async {
      ok(await store.addSavedFood(oatmeal));
      ok(await store.addSavedFood(latte));
      ok(
        await store.addSavedFood(const FoodItemDraft(name: 'Apple', kcal: 95)),
      );
      expect(ok(await store.savedFoods()).map((f) => f.name), [
        'Apple',
        'latte',
        'Oatmeal',
      ]);
    });

    test(
      'adding a name already saved replaces its values, keeping its id',
      () async {
        final first = ok(await store.addSavedFood(oatmeal));
        now = now.add(const Duration(days: 1));
        final second = ok(
          await store.addSavedFood(
            const FoodItemDraft(name: 'OATMEAL', kcal: 200),
          ),
        );
        expect(second.id, first.id);
        expect(second.savedAt, first.savedAt);
        expect(second.name, 'OATMEAL');
        expect(second.kcal, 200);
        expect(second.amount, isNull);
        expect(second.proteinGrams, isNull);
        expect(ok(await store.savedFoods()), [second]);
      },
    );

    test('a food without a name, or with numbers Health would refuse, is a '
        'ValidationFailure, and nothing is saved', () async {
      for (final bad in const [
        FoodItemDraft(kcal: 150),
        FoodItemDraft(name: '   ', kcal: 150),
        FoodItemDraft(name: 'Zero', kcal: 0),
        FoodItemDraft(name: 'Huge', kcal: 5001),
        FoodItemDraft(name: 'Odd', kcal: 10, carbsGrams: double.nan),
      ]) {
        expect(
          failureOf(await store.addSavedFood(bad)),
          isA<ValidationFailure>(),
        );
      }
      expect(ok(await store.savedFoods()), isEmpty);
    });

    test('updating renames and edits it, keeping its id and savedAt', () async {
      final saved = ok(await store.addSavedFood(oatmeal));
      final edited = ok(
        await store.updateSavedFood(
          saved.copyWith(
            name: ' Overnight oats ',
            amount: ' ',
            kcal: 180,
            fatGrams: null,
            savedAt: DateTime.utc(2000),
          ),
        ),
      );
      expect(edited.id, saved.id);
      expect(edited.name, 'Overnight oats');
      expect(edited.amount, isNull);
      expect(edited.kcal, 180);
      expect(edited.fatGrams, isNull);
      expect(edited.savedAt, saved.savedAt);
      expect(ok(await store.savedFoods()), [edited]);
    });

    test(
      "updating to another saved food's name is a ValidationFailure",
      () async {
        final oats = ok(await store.addSavedFood(oatmeal));
        ok(await store.addSavedFood(latte));
        expect(
          failureOf(await store.updateSavedFood(oats.copyWith(name: 'Latte'))),
          isA<ValidationFailure>(),
        );
        // Its own name, in other case, is fine.
        expect(
          ok(await store.updateSavedFood(oats.copyWith(name: 'OATMEAL'))).name,
          'OATMEAL',
        );
      },
    );

    test('updating with a blank name or bad numbers changes nothing', () async {
      final saved = ok(await store.addSavedFood(oatmeal));
      expect(
        failureOf(await store.updateSavedFood(saved.copyWith(name: ' '))),
        isA<ValidationFailure>(),
      );
      expect(
        failureOf(await store.updateSavedFood(saved.copyWith(kcal: 0))),
        isA<ValidationFailure>(),
      );
      expect(ok(await store.savedFoods()), [saved]);
    });

    test('updating an id that isn’t saved is a NotFoundFailure', () async {
      expect(
        failureOf(
          await store.updateSavedFood(
            SavedFood(id: 'gone', name: 'Gone', kcal: 1, savedAt: now),
          ),
        ),
        isA<NotFoundFailure>(),
      );
      expect(ok(await store.savedFoods()), isEmpty);
    });

    test('deleting removes that food, and ignores an id never saved', () async {
      final oats = ok(await store.addSavedFood(oatmeal));
      final coffee = ok(await store.addSavedFood(latte));
      expect(ok(await store.deleteSavedFood(oats.id)), unit);
      expect(ok(await store.deleteSavedFood('never')), unit);
      expect(ok(await store.savedFoods()), [coffee]);
    });

    test('deleting all leaves none, and works on an empty store too', () async {
      expect(ok(await store.deleteAllSavedFoods()), unit);
      ok(await store.addSavedFood(oatmeal));
      ok(await store.addSavedFood(latte));
      expect(ok(await store.deleteAllSavedFoods()), unit);
      expect(ok(await store.savedFoods()), isEmpty);
      // And it can be used again afterwards.
      ok(await store.addSavedFood(latte));
      expect(ok(await store.savedFoods()), hasLength(1));
    });
  });
}
