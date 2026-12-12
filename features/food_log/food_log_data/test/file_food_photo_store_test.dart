import 'dart:io';
import 'dart:typed_data';

import 'package:failures/failures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_log_data/food_log_data.dart';
import 'package:food_log_domain/food_log_domain.dart';

/// A meal photo waits on disk only until its estimate is back (#230).
void main() {
  late Directory root;
  late Directory photos;
  late List<String> excluded;
  late DateTime now;
  late FileFoodPhotoStore store;

  const meal = '00000000-0000-4000-8000-000000000001';
  const other = '00000000-0000-4000-8000-000000000002';
  final jpeg = Uint8List.fromList([0xFF, 0xD8, 0xFF, 1, 2, 3]);

  setUp(() {
    root = Directory.systemTemp.createTempSync('food_photos_test');
    photos = Directory('${root.path}/food_photos');
    excluded = [];
    now = DateTime.now();
    store = FileFoodPhotoStore(
      photos,
      excludeFromBackup: (path) async => excluded.add(path),
      clock: () => now,
    );
  });

  tearDown(() => root.deleteSync(recursive: true));

  test('keep writes <mealId>.jpg, excluded from backups; read gives it '
      'back', () async {
    expect(await store.keep(meal, jpeg), isA<Ok<Unit>>());
    final file = File('${photos.path}/$meal.jpg');
    expect(file.readAsBytesSync(), jpeg);
    expect(excluded, [file.path]);
    expect((await store.read(meal) as Ok<Uint8List?>).value, jpeg);
    expect((await store.read(other) as Ok<Uint8List?>).value, isNull);
  });

  test('delete removes it; deleting again is fine', () async {
    await store.keep(meal, jpeg);
    expect(await store.delete(meal), isA<Ok<Unit>>());
    expect(File('${photos.path}/$meal.jpg').existsSync(), isFalse);
    expect(await store.delete(meal), isA<Ok<Unit>>());
  });

  test('a failing backup flag doesn’t stop the photo being kept', () async {
    store = FileFoodPhotoStore(
      photos,
      excludeFromBackup: (_) async => throw StateError('no channel'),
    );
    expect(await store.keep(meal, jpeg), isA<Ok<Unit>>());
  });

  test('sweep: deletes photos whose meal isn’t waiting, and any older than '
      'a day, and keeps the rest', () async {
    await store.keep(meal, jpeg);
    await store.keep(other, jpeg);
    // A leftover from a crash mid-write.
    File('${photos.path}/$meal.jpg.partial').writeAsBytesSync(jpeg);

    expect(
      (await store.sweep(waiting: {meal}) as Ok<int>).value,
      2, // other, and the partial file
    );
    expect(File('${photos.path}/$meal.jpg').existsSync(), isTrue);
    expect(File('${photos.path}/$other.jpg').existsSync(), isFalse);

    // A day later, even a waiting meal's photo goes.
    now = now.add(pendingEstimateLifetime + const Duration(minutes: 1));
    expect((await store.sweep(waiting: {meal}) as Ok<int>).value, 1);
    expect(photos.listSync(), isEmpty);
  });

  test('sweep with no directory yet deletes nothing', () async {
    expect((await store.sweep(waiting: {}) as Ok<int>).value, 0);
  });

  test('a name that isn’t a meal id is refused, so no path escapes the '
      'directory', () async {
    final result = await store.keep('../escape', jpeg);
    expect(
      result,
      isA<Err<Unit>>().having(
        (e) => e.failure,
        'failure',
        isA<FoodPhotoStorageFailure>(),
      ),
    );
  });

  test(
    'a directory that can’t be found is a FoodPhotoStorageFailure',
    () async {
      store = FileFoodPhotoStore.locatedBy(
        () async => throw StateError('none'),
      );
      expect(
        await store.read(meal),
        isA<Err<Uint8List?>>().having(
          (e) => e.failure,
          'failure',
          isA<FoodPhotoStorageFailure>(),
        ),
      );
    },
  );
}
