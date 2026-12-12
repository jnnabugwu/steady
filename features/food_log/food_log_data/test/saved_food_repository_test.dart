import 'dart:convert';
import 'dart:io';

import 'package:failures/failures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_log_data/food_log_data.dart';
import 'package:food_log_data/testing/saved_food_repository_contract.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_domain/testing.dart';

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('saved_foods'));
  tearDown(() => dir.deleteSync(recursive: true));

  File file() => File('${dir.path}/saved_foods.json');

  group('FileSavedFoodRepository', () {
    runSavedFoodRepositoryContractTests(
      ({required clock}) => FileSavedFoodRepository(file(), clock: clock),
    );
  });

  group('InMemorySavedFoodRepository', () {
    runSavedFoodRepositoryContractTests(
      ({required clock}) => InMemorySavedFoodRepository(clock: clock),
    );
  });

  group('FileSavedFoodRepository, on disk', () {
    final now = DateTime(2026, 12, 9, 12, 30);
    const oatmeal = FoodItemDraft(
      name: 'Oatmeal',
      amount: '1 cup',
      kcal: 150,
      proteinGrams: 5.5,
      estimated: true,
    );

    FileSavedFoodRepository store([File? at]) =>
        FileSavedFoodRepository(at ?? file(), clock: () => now);

    T ok<T>(Result<T> result) => switch (result) {
      Ok(:final value) => value,
      Err(:final failure) => fail('Expected Ok, got $failure'),
    };

    test('a new store writes nothing until a food is saved', () async {
      expect(ok(await store().savedFoods()), isEmpty);
      expect(file().existsSync(), isFalse);
    });

    test('saved foods outlive the store (a relaunch)', () async {
      final saved = ok(await store().addSavedFood(oatmeal));
      expect(ok(await store().savedFoods()), [saved]);
    });

    test('writes the documented shape, and nothing more', () async {
      final saved = ok(
        await FileSavedFoodRepository(
          file(),
          clock: () => now,
          newId: () => 'id-1',
        ).addSavedFood(oatmeal),
      );
      expect(jsonDecode(file().readAsStringSync()), {
        'version': 1,
        'foods': [
          {
            'id': 'id-1',
            'name': 'Oatmeal',
            'amount': '1 cup',
            'kcal': 150,
            'proteinG': 5.5,
            'estimated': true,
            'savedAt': saved.savedAt.toIso8601String(),
          },
        ],
      });
      expect(File('${file().path}.tmp').existsSync(), isFalse);
    });

    test('creates missing parent directories', () async {
      final nested = File('${dir.path}/a/b/saved_foods.json');
      ok(await store(nested).addSavedFood(oatmeal));
      expect(nested.existsSync(), isTrue);
    });

    for (final (what, bytes) in [
      ('not UTF-8', [0xff, 0xfe, 0xfd]),
      ('not JSON', utf8.encode('{"version": 1, "foods": [')),
      ('another version', utf8.encode('{"version": 2, "foods": []}')),
      (
        'a food Steady would never keep',
        utf8.encode(
          '{"version": 1, "foods": [{"id": "x", "name": " ", "kcal": 10, '
          '"estimated": false, "savedAt": "2026-12-09T00:00:00.000Z"}]}',
        ),
      ),
    ]) {
      test('$what reads as empty, and the next save replaces it', () async {
        file().writeAsBytesSync(bytes);
        expect(ok(await store().savedFoods()), isEmpty);
        final saved = ok(await store().addSavedFood(oatmeal));
        expect(ok(await store().savedFoods()), [saved]);
      });
    }

    test('deleting all removes the file', () async {
      ok(await store().addSavedFood(oatmeal));
      ok(await store().deleteAllSavedFoods());
      expect(file().existsSync(), isFalse);
    });

    test(
      'deleting all also removes a temporary file a cut-short write left',
      () async {
        ok(await store().addSavedFood(oatmeal));
        final tmp = File('${file().path}.tmp')
          ..writeAsStringSync(file().readAsStringSync());
        ok(await store().deleteAllSavedFoods());
        expect(file().existsSync(), isFalse);
        expect(tmp.existsSync(), isFalse);
        expect(ok(await store().savedFoods()), isEmpty);
      },
    );

    test('a leftover temporary file alone is deleted too', () async {
      final tmp = File('${file().path}.tmp')..writeAsStringSync('{}');
      ok(await store().deleteAllSavedFoods());
      expect(tmp.existsSync(), isFalse);
    });

    test('writes run one at a time, in call order', () async {
      final repo = store();
      final results = await Future.wait([
        for (var i = 0; i < 20; i++)
          repo.addSavedFood(FoodItemDraft(name: 'Food $i', kcal: i + 1)),
      ]);
      expect(results.every((r) => r is Ok<SavedFood>), isTrue);
      expect(ok(await store().savedFoods()), hasLength(20));
    });

    test('a file-system error is a SavedFoodStorageFailure', () async {
      // A directory where the file should be: reading it fails.
      Directory(file().path).createSync();
      final read = await store().savedFoods();
      expect((read as Err).failure, isA<SavedFoodStorageFailure>());
      final saved = await store().addSavedFood(oatmeal);
      expect((saved as Err).failure, isA<SavedFoodStorageFailure>());
    });

    test('a locate that throws is a SavedFoodStorageFailure', () async {
      final repo = FileSavedFoodRepository.locatedBy(
        () async => throw const FileSystemException('no support directory'),
      );
      final read = await repo.savedFoods();
      expect((read as Err).failure, isA<SavedFoodStorageFailure>());
    });
  });
}
