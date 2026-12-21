import 'dart:convert';
import 'dart:io';

import 'package:failures/failures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_log_data/food_log_data.dart';
import 'package:food_log_data/testing/meal_repository_contract.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_domain/testing.dart';

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('meals'));
  tearDown(() => dir.deleteSync(recursive: true));

  File file() => File('${dir.path}/meals.json');

  group('FileMealRepository', () {
    runMealRepositoryContractTests(
      ({required clock}) => FileMealRepository(file(), clock: clock),
    );
  });

  group('InMemoryMealRepository', () {
    runMealRepositoryContractTests(
      ({required clock}) => InMemoryMealRepository(clock: clock),
    );
  });

  group('FileMealRepository, on disk', () {
    final now = DateTime(2026, 12, 20, 12, 30);
    const rice = FoodItemDraft(
      name: 'Rice',
      amount: '1 cup',
      kcal: 200,
      carbsGrams: 45,
      estimated: true,
    );

    FileMealRepository store([File? at]) =>
        FileMealRepository(at ?? file(), clock: () => now);

    T ok<T>(Result<T> result) => switch (result) {
      Ok(:final value) => value,
      Err(:final failure) => fail('Expected Ok, got $failure'),
    };

    test('a new store writes nothing until a meal is saved', () async {
      expect(ok(await store().meals()), isEmpty);
      expect(file().existsSync(), isFalse);
    });

    test('a meal is read back by a new store, as after a relaunch', () async {
      final saved = ok(await store().addMeal(name: 'Bowl', items: [rice]));
      expect(ok(await store().meals()), [saved]);
    });

    test(
      'the file holds the version, names, numbers and no Health data',
      () async {
        ok(await store().addMeal(name: 'Bowl', items: [rice]));
        final json =
            jsonDecode(file().readAsStringSync()) as Map<String, Object?>;
        expect(json['version'], 1);
        final meal =
            (json['meals']! as List<Object?>).single! as Map<String, Object?>;
        expect(meal['name'], 'Bowl');
        expect(meal['savedAt'], now.toUtc().toIso8601String());
        expect((meal['items']! as List<Object?>).single, {
          'name': 'Rice',
          'amount': '1 cup',
          'kcal': 200,
          'carbsG': 45.0,
          'estimated': true,
        });
      },
    );

    test('unreadable contents read as no meals, and the next write replaces '
        'them', () async {
      for (final text in [
        'not json',
        '{"version": 2, "meals": []}',
        jsonEncode({
          'version': 1,
          'meals': [
            {
              'id': 'a',
              'name': '',
              'items': <Object?>[],
              'savedAt': '2026-12-20T00:00:00Z',
            },
          ],
        }),
      ]) {
        file().writeAsStringSync(text);
        expect(ok(await store().meals()), isEmpty, reason: text);
      }
      final saved = ok(await store().addMeal(name: 'Bowl', items: [rice]));
      expect(ok(await store().meals()), [saved]);
    });

    test(
      'a file that is a directory is a storage failure, nothing written',
      () async {
        Directory('${dir.path}/meals.json').createSync();
        final result = await store().meals();
        expect((result as Err<List<Meal>>).failure, isA<MealStorageFailure>());
      },
    );

    test('deleting all removes the file', () async {
      ok(await store().addMeal(name: 'Bowl', items: [rice]));
      ok(await store().deleteAllMeals());
      expect(file().existsSync(), isFalse);
      expect(ok(await store().meals()), isEmpty);
    });

    test('operations run in call order', () async {
      final s = store();
      final results = await Future.wait([
        s.addMeal(name: 'A', items: [rice]),
        s.addMeal(name: 'B', items: [rice]),
        s.addMeal(name: 'a', items: [rice]),
      ]);
      expect(results.map((r) => r is Ok), [true, true, false]);
      expect(ok(await s.meals()).map((m) => m.name), ['A', 'B']);
    });
  });
}
