import 'package:failures/failures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_log_domain/food_log_domain.dart';

/// Runs the shared `MealRepository` contract against whatever [build]
/// constructs, each test on a fresh, empty store whose "now" is [build]'s
/// `clock`: `FileMealRepository` on a file in a real temp directory, and the
/// domain's `InMemoryMealRepository`, so the in-memory one that
/// presentation tests use behaves like the real store by construction.
///
/// What a file does across launches, or when it's damaged, is the file
/// store's own tests. Lives under `lib/testing/` so `app/` can import it.
/// Test-only: never import it from `lib/src/`.
void runMealRepositoryContractTests(
  MealRepository Function({required DateTime Function() clock}) build,
) {
  late DateTime now;
  late MealRepository store;

  setUp(() {
    // A local clock: the store keeps savedAt in UTC.
    now = DateTime(2026, 12, 20, 12, 30);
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

  const rice = FoodItemDraft(
    name: ' Rice ',
    amount: '1 cup ',
    kcal: 200,
    proteinGrams: 4,
    carbsGrams: 45,
    fatGrams: 0.5,
  );
  const chicken = FoodItemDraft(
    name: 'Chicken',
    kcal: 280,
    proteinGrams: 40,
    estimated: true,
  );

  group('MealRepository contract', () {
    test('a new store has no meals', () async {
      expect(ok(await store.meals()), isEmpty);
    });

    test('adding keeps the name and items, trimmed, in order, with a new id '
        'and the time', () async {
      final saved = ok(
        await store.addMeal(name: ' Post-gym bowl ', items: [rice, chicken]),
      );
      expect(saved.id, isNotEmpty);
      expect(saved.name, 'Post-gym bowl');
      expect(saved.items.map((i) => i.name), ['Rice', 'Chicken']);
      expect(saved.items.first.amount, '1 cup');
      expect(saved.items.first.carbsGrams, 45);
      expect(saved.items.last.estimated, isTrue);
      expect(saved.savedAt, now.toUtc());
      expect(saved.savedAt.isUtc, isTrue);
      expect(ok(await store.meals()), [saved]);
    });

    test('totals come from the items, and a meal with an estimate is '
        '"about"', () async {
      final saved = ok(
        await store.addMeal(name: 'Bowl', items: [rice, chicken]),
      );
      expect(saved.total.kcal, 480);
      expect(saved.total.proteinGrams, 44);
      expect(saved.total.fatGrams, 0.5);
      expect(saved.estimated, isTrue);
    });

    test('lists by name, A to Z, ignoring case', () async {
      ok(await store.addMeal(name: 'Oats', items: [rice]));
      ok(await store.addMeal(name: 'apple plate', items: [rice]));
      ok(await store.addMeal(name: 'Bowl', items: [rice]));
      expect(ok(await store.meals()).map((m) => m.name), [
        'apple plate',
        'Bowl',
        'Oats',
      ]);
    });

    test(
      'a name another meal has is refused, ignoring case and spaces',
      () async {
        ok(await store.addMeal(name: 'Post-gym bowl', items: [rice]));
        expect(
          failureOf(
            await store.addMeal(name: ' post-gym   BOWL', items: [rice]),
          ),
          mealNameTaken,
        );
        expect(ok(await store.meals()), hasLength(1));
      },
    );

    test('refuses a blank or long name, no items, too many items and an '
        'item Health would not take', () async {
      Future<void> refused(String name, List<FoodItemDraft> items) async =>
          expect(
            failureOf(await store.addMeal(name: name, items: items)),
            isA<ValidationFailure>(),
          );
      await refused('  ', [rice]);
      await refused('x' * 61, [rice]);
      await refused('Empty', []);
      await refused('Many', List.filled(mealMaxItems + 1, rice));
      await refused('No name', [const FoodItemDraft(kcal: 100)]);
      await refused('Too much', [const FoodItemDraft(name: 'a', kcal: 5001)]);
      await refused('Nothing', [const FoodItemDraft(name: 'a', kcal: 0)]);
      expect(ok(await store.meals()), isEmpty);
    });

    test('updating renames and edits, keeping the id and savedAt', () async {
      final saved = ok(await store.addMeal(name: 'Bowl', items: [rice]));
      now = now.add(const Duration(days: 1));
      final updated = ok(
        await store.updateMeal(
          saved.copyWith(name: ' Big bowl ', items: [rice, chicken]),
        ),
      );
      expect(updated.id, saved.id);
      expect(updated.name, 'Big bowl');
      expect(updated.items, hasLength(2));
      expect(updated.savedAt, saved.savedAt);
      expect(ok(await store.meals()), [updated]);
    });

    test('updating to another meal’s name, or an unknown id, fails', () async {
      ok(await store.addMeal(name: 'Bowl', items: [rice]));
      final other = ok(await store.addMeal(name: 'Oats', items: [rice]));
      expect(
        failureOf(await store.updateMeal(other.copyWith(name: 'bowl'))),
        mealNameTaken,
      );
      expect(
        failureOf(await store.updateMeal(other.copyWith(id: 'nope'))),
        isA<NotFoundFailure>(),
      );
      expect(
        failureOf(await store.updateMeal(other.copyWith(items: []))),
        isA<ValidationFailure>(),
      );
    });

    test('a meal can keep its own name when edited', () async {
      final saved = ok(await store.addMeal(name: 'Bowl', items: [rice]));
      final updated = ok(
        await store.updateMeal(saved.copyWith(items: [chicken])),
      );
      expect(updated.name, 'Bowl');
      expect(updated.items.single.name, 'Chicken');
    });

    test('deleting removes one meal, and an unknown id is ignored', () async {
      final a = ok(await store.addMeal(name: 'A', items: [rice]));
      ok(await store.addMeal(name: 'B', items: [rice]));
      ok(await store.deleteMeal(a.id));
      ok(await store.deleteMeal('nope'));
      expect(ok(await store.meals()).map((m) => m.name), ['B']);
    });

    test('deleting all leaves none, and the name is free again', () async {
      ok(await store.addMeal(name: 'A', items: [rice]));
      ok(await store.deleteAllMeals());
      expect(ok(await store.meals()), isEmpty);
      ok(await store.addMeal(name: 'A', items: [rice]));
    });

    test('a meal at a portion scales every item', () async {
      final saved = ok(
        await store.addMeal(name: 'Bowl', items: [rice, chicken]),
      );
      final twice = saved.draftsAt(FoodPortion.two);
      expect(twice.map((d) => d.kcal), [400, 560]);
      expect(twice.first.amount, '2 × 1 cup');
      expect(twice.last.estimated, isTrue);
    });
  });
}
