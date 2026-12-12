import 'dart:io';
import 'dart:typed_data';

import 'package:failures/failures.dart';
import 'package:food_log_domain/food_log_domain.dart';

/// A [FoodPhotoStore] on disk (#230): one `<mealId>.jpg` per meal in a
/// directory under the app's caches (`food_photos/`), each excluded from
/// backups as it's written. Never the photo library, never synced.
///
/// [sweep] deletes a photo whose meal isn't waiting, and one older than
/// [pendingEstimateLifetime] by its file's modified time.
class FileFoodPhotoStore implements FoodPhotoStore {
  /// Creates a store in [directory].
  FileFoodPhotoStore(
    Directory directory, {
    Future<void> Function(String path)? excludeFromBackup,
    DateTime Function()? clock,
  }) : this.locatedBy(
         () async => directory,
         excludeFromBackup: excludeFromBackup,
         clock: clock,
       );

  /// Creates a store whose directory is found by [locate] on first use
  /// (e.g. under `getApplicationCacheDirectory()`). [excludeFromBackup]
  /// marks each file written (iOS: `isExcludedFromBackup`); a failure there
  /// doesn't stop the photo being kept.
  FileFoodPhotoStore.locatedBy(
    Future<Directory> Function() locate, {
    Future<void> Function(String path)? excludeFromBackup,
    DateTime Function()? clock,
  }) : _locate = locate,
       _exclude = excludeFromBackup,
       _clock = clock ?? DateTime.now;

  final Future<Directory> Function() _locate;
  final Future<void> Function(String path)? _exclude;
  final DateTime Function() _clock;

  static final _mealId = RegExp(r'^[A-Za-z0-9-]{1,64}$');

  @override
  ResultFuture<Unit> keep(String mealId, Uint8List jpeg) =>
      _run('keep', mealId, (file) async {
        await file.parent.create(recursive: true);
        final partial = File('${file.path}.partial');
        await partial.writeAsBytes(jpeg, flush: true);
        await partial.rename(file.path);
        try {
          await _exclude?.call(file.path);
        } on Object {
          // Caches aren't backed up anyway; the flag is belt and braces.
        }
        return unit;
      });

  @override
  ResultFuture<Uint8List?> read(String mealId) =>
      _run('read', mealId, (file) async {
        if (!file.existsSync()) return null;
        return await file.readAsBytes();
      });

  @override
  ResultFuture<Unit> delete(String mealId) =>
      _run('delete', mealId, (file) async {
        if (file.existsSync()) await file.delete();
        return unit;
      });

  @override
  ResultFuture<int> sweep({required Set<String> waiting}) async {
    try {
      final directory = await _locate();
      if (!directory.existsSync()) return const Ok(0);
      final now = _clock();
      var deleted = 0;
      await for (final entry in directory.list()) {
        if (entry is! File) continue;
        final name = entry.uri.pathSegments.last;
        final id = name.endsWith('.jpg')
            ? name.substring(0, name.length - 4)
            : null;
        final old = !now.isBefore(
          entry.lastModifiedSync().add(pendingEstimateLifetime),
        );
        if (id == null || !waiting.contains(id) || old) {
          await entry.delete();
          deleted++;
        }
      }
      return Ok(deleted);
    } on Object catch (e) {
      return Err(
        FoodPhotoStorageFailure('Couldn’t tidy meal photos', cause: e),
      );
    }
  }

  Future<Result<T>> _run<T>(
    String what,
    String mealId,
    Future<T> Function(File file) work,
  ) async {
    if (!_mealId.hasMatch(mealId)) {
      return Err(FoodPhotoStorageFailure('Not a meal id: $mealId'));
    }
    try {
      final directory = await _locate();
      return Ok(await work(File('${directory.path}/$mealId.jpg')));
    } on Object catch (e) {
      return Err(
        FoodPhotoStorageFailure('Couldn’t $what the meal photo', cause: e),
      );
    }
  }
}
