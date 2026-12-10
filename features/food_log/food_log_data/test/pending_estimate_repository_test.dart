import 'dart:convert';
import 'dart:io';

import 'package:failures/failures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_log_data/food_log_data.dart';
import 'package:food_log_data/testing/pending_estimate_repository_contract.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_domain/testing.dart';

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('pending_estimates'));
  tearDown(() => dir.deleteSync(recursive: true));

  File file() => File('${dir.path}/pending_estimates.json');

  group('FilePendingEstimateRepository', () {
    runPendingEstimateRepositoryContractTests(
      ({required clock}) => FilePendingEstimateRepository(file(), clock: clock),
    );
  });

  group('InMemoryPendingEstimateRepository', () {
    runPendingEstimateRepositoryContractTests(
      ({required clock}) => InMemoryPendingEstimateRepository(clock: clock),
    );
  });

  group('FilePendingEstimateRepository, on disk', () {
    final now = DateTime(2026, 12, 8, 12, 30);
    const estimate = FoodEstimate(
      items: [
        EstimatedItem(
          name: 'Bagel with cream cheese',
          amount: '1 bagel',
          kcal: 370,
          proteinGrams: 12,
          carbsGrams: 50,
          fatGrams: 13,
          confidence: EstimateConfidence.medium,
        ),
        EstimatedItem(
          name: 'Coffee',
          kcal: 5,
          confidence: EstimateConfidence.low,
        ),
      ],
    );

    FilePendingEstimateRepository store([File? at]) =>
        FilePendingEstimateRepository(at ?? file(), clock: () => now);

    T ok<T>(Result<T> result) => switch (result) {
      Ok(:final value) => value,
      Err(:final failure) => fail('Expected Ok, got $failure'),
    };

    test('a new store writes nothing until a meal starts', () async {
      expect(ok(await store().pending()), isEmpty);
      expect(file().existsSync(), isFalse);
    });

    test('meals and their estimates survive a relaunch', () async {
      var clock = now;
      final first = FilePendingEstimateRepository(file(), clock: () => clock);
      final photo = ok(
        await first.start(kind: FoodEstimateKind.photo, locale: 'en-US'),
      );
      clock = clock.add(const Duration(minutes: 1));
      final described = ok(
        await first.start(
          kind: FoodEstimateKind.described,
          locale: 'de-DE',
          text: 'Zwei Brezeln',
        ),
      );
      final ready = ok(await first.markReady(described.id, estimate));
      expect(ok(await store().pending()), [photo, ready]);
    });

    test('the file holds what it says, and no photo', () async {
      final meal = ok(
        await store().start(
          kind: FoodEstimateKind.photo,
          locale: 'en-US',
          text: 'half of it',
        ),
      );
      await store().markReady(meal.id, estimate);
      expect(jsonDecode(file().readAsStringSync()), {
        'version': 1,
        'pending': [
          {
            'id': meal.id,
            'createdAt': now.toUtc().toIso8601String(),
            'kind': 'photo',
            'locale': 'en-US',
            'text': 'half of it',
            'state': 'ready',
            'estimate': {
              'notFood': false,
              'items': [
                {
                  'name': 'Bagel with cream cheese',
                  'amount': '1 bagel',
                  'kcal': 370,
                  'proteinG': 12,
                  'carbsG': 50,
                  'fatG': 13,
                  'confidence': 'medium',
                },
                {'name': 'Coffee', 'kcal': 5, 'confidence': 'low'},
              ],
            },
          },
        ],
      });
    });

    test('a reviewed meal leaves the file', () async {
      final meal = ok(
        await store().start(kind: FoodEstimateKind.photo, locale: 'en-US'),
      );
      await store().markReady(meal.id, estimate);
      await store().markReviewed(meal.id);
      expect(jsonDecode(file().readAsStringSync()), {
        'version': 1,
        'pending': <Object?>[],
      });
    });

    for (final (name, contents) in [
      ('not JSON', '{"version": 1, "pend'),
      ('not UTF-8', null),
      ('another version', '{"version": 2, "pending": []}'),
      ('a list', '[]'),
      (
        'a meal with an unknown state',
        '{"version": 1, "pending": [{"id": "a", "createdAt": '
            '"2026-12-08T18:00:00.000Z", "kind": "photo", "locale": "en", '
            '"state": "sending"}]}',
      ),
      (
        'a reviewed meal',
        '{"version": 1, "pending": [{"id": "a", "createdAt": '
            '"2026-12-08T18:00:00.000Z", "kind": "photo", "locale": "en", '
            '"state": "reviewed"}]}',
      ),
      (
        'a ready meal with no estimate',
        '{"version": 1, "pending": [{"id": "a", "createdAt": '
            '"2026-12-08T18:00:00.000Z", "kind": "photo", "locale": "en", '
            '"state": "ready"}]}',
      ),
    ]) {
      test('$name reads as empty, and the next write replaces it', () async {
        if (contents == null) {
          file().writeAsBytesSync([0xFF, 0xFE, 0xFD]);
        } else {
          file().writeAsStringSync(contents);
        }
        expect(ok(await store().pending()), isEmpty);
        final meal = ok(
          await store().start(kind: FoodEstimateKind.photo, locale: 'en-US'),
        );
        expect(ok(await store().pending()), [meal]);
      });
    }

    test('an expired meal is written out on the next write', () async {
      var clock = now;
      final repo = FilePendingEstimateRepository(file(), clock: () => clock);
      final old = ok(
        await repo.start(kind: FoodEstimateKind.photo, locale: 'en-US'),
      );
      clock = now.add(pendingEstimateLifetime);
      final fresh = ok(
        await repo.start(kind: FoodEstimateKind.described, locale: 'en-US'),
      );
      final stored = file().readAsStringSync();
      expect(stored, isNot(contains(old.id)));
      expect(stored, contains(fresh.id));
    });

    test('a missing directory is created', () async {
      final nested = File('${dir.path}/a/b/pending_estimates.json');
      ok(
        await store(nested)
            .start(kind: FoodEstimateKind.photo, locale: 'en-US'),
      );
      expect(nested.existsSync(), isTrue);
    });

    test('a file that cannot be found is a storage failure', () async {
      final repo = FilePendingEstimateRepository.locatedBy(
        () async => throw const FileSystemException('no support directory'),
      );
      expect(
        await repo.pending(),
        isA<Err<List<PendingEstimate>>>().having(
          (e) => e.failure,
          'failure',
          isA<PendingEstimateStorageFailure>(),
        ),
      );
    });

    test("a file that can't be read is a storage failure, not empty", () {
      // The "file" is a directory: reading it fails with a file-system
      // error, which is not the same as a damaged file.
      final blocked = Directory('${dir.path}/blocked')..createSync();
      final repo = FilePendingEstimateRepository(
        File(blocked.path),
        clock: () => now,
      );
      expect(
        repo.start(kind: FoodEstimateKind.photo, locale: 'en-US'),
        completion(
          isA<Err<PendingEstimate>>().having(
            (e) => e.failure,
            'failure',
            isA<PendingEstimateStorageFailure>(),
          ),
        ),
      );
    });

    test('operations run one at a time, in order', () async {
      var tick = 0;
      final repo = FilePendingEstimateRepository(
        file(),
        clock: () => now.add(Duration(seconds: tick++)),
      );
      final starts = await Future.wait([
        for (var i = 0; i < 5; i++)
          repo.start(
            kind: FoodEstimateKind.described,
            locale: 'en',
            text: '$i',
          ),
      ]);
      final meals = [for (final s in starts) ok(s)];
      expect(ok(await store().pending()).map((m) => m.text), [
        for (var i = 0; i < 5; i++) '$i',
      ]);
      expect(meals.map((m) => m.id).toSet(), hasLength(5));
    });
  });
}
