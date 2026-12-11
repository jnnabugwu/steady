import 'dart:convert';
import 'dart:io';

import 'package:failures/failures.dart';
import 'package:food_log_data/src/health_food_log_repository.dart';
import 'package:food_log_data/src/saved_foods_json.dart';
import 'package:food_log_domain/food_log_domain.dart';

/// A [SavedFoodRepository] kept in one small JSON file on this iPhone,
/// `saved_foods.json` (shape in [encodeSavedFoodsFile]), #237.
///
/// **Device-only, by design** (CLAUDE.md §7): the app keeps it in the
/// application support directory, next to `onboarding.json`. Never
/// SwiftData or CloudKit, never synced: a list of what someone eats is
/// health information (App Store 5.1.3(ii)). Like any local file it's in
/// the person's own iOS device backup. It holds each food's name, amount,
/// calories and macros, never a photo.
///
/// - **Lazy.** The constructor does no I/O; the file is located on first
///   use.
/// - **Serialized.** Operations run one at a time in call order, so a
///   write's read-modify-write can't interleave with another's.
/// - **No cache.** Every call reads the file (a few dozen foods at most).
/// - **Missing or unreadable reads as empty** (not UTF-8, not JSON, not the
///   shape Steady writes, or another version), and the next write replaces
///   the file, as onboarding's does.
/// - **Atomic writes.** A write goes to `<file>.tmp` and is renamed over the
///   file. Parent directories are created if missing.
/// - **File-system errors** (and a `locate` that throws) are
///   `Err(SavedFoodStorageFailure)`; nothing is written.
class FileSavedFoodRepository implements SavedFoodRepository {
  /// Creates a store backed by [file]. Does no I/O until first use.
  FileSavedFoodRepository(
    File file, {
    DateTime Function()? clock,
    String Function()? newId,
  }) : this.locatedBy(() async => file, clock: clock, newId: newId);

  /// Creates a store whose file is found by [locate] on first use (e.g.
  /// under `getApplicationSupportDirectory()`). [clock] is "now" for a new
  /// food's `savedAt`; [newId] makes its id (a random UUID by default).
  FileSavedFoodRepository.locatedBy(
    Future<File> Function() locate, {
    DateTime Function()? clock,
    String Function()? newId,
  }) : _locate = locate,
       _clock = clock ?? DateTime.now,
       _newId = newId ?? randomFoodLogId;

  final Future<File> Function() _locate;
  final DateTime Function() _clock;
  final String Function() _newId;

  File? _file;

  Future<void> _queue = Future<void>.value();

  @override
  ResultFuture<List<SavedFood>> savedFoods() => _run(
    (file) async => switch (await _read(file)) {
      Ok(:final value) => Ok(sortSavedFoods(value)),
      Err(:final failure) => Err(failure),
    },
  );

  @override
  ResultFuture<SavedFood> addSavedFood(FoodItemDraft food) =>
      _run((file) async {
        if (_invalid(food) case final bad?) return Err(bad);
        switch (await _read(file)) {
          case Err(:final failure):
            return Err(failure);
          case Ok(value: final foods):
            final name = food.name!.trim();
            final key = savedFoodNameKey(name);
            final existing = foods
                .where((f) => savedFoodNameKey(f.name) == key)
                .firstOrNull;
            final saved = SavedFood(
              id: existing?.id ?? _newId(),
              name: name,
              amount: _text(food.amount),
              kcal: food.kcal,
              proteinGrams: food.proteinGrams,
              carbsGrams: food.carbsGrams,
              fatGrams: food.fatGrams,
              estimated: food.estimated,
              savedAt: existing?.savedAt ?? _clock().toUtc(),
            );
            return await _writeThen(file, [
              for (final f in foods)
                if (f.id != saved.id) f,
              saved,
            ], saved);
        }
      });

  @override
  ResultFuture<SavedFood> updateSavedFood(SavedFood food) => _run((file) async {
    if (_invalid(food.toDraft()) case final bad?) return Err(bad);
    switch (await _read(file)) {
      case Err(:final failure):
        return Err(failure);
      case Ok(value: final foods):
        final current = foods.where((f) => f.id == food.id).firstOrNull;
        if (current == null) {
          return const Err(NotFoundFailure('That food isn’t saved'));
        }
        final key = savedFoodNameKey(food.name);
        if (foods.any(
          (f) => f.id != food.id && savedFoodNameKey(f.name) == key,
        )) {
          return const Err(savedFoodNameTaken);
        }
        final saved = food.copyWith(
          name: food.name.trim(),
          amount: _text(food.amount),
          savedAt: current.savedAt,
        );
        return await _writeThen(file, [
          for (final f in foods)
            if (f.id == saved.id) saved else f,
        ], saved);
    }
  });

  @override
  ResultFuture<Unit> deleteSavedFood(String id) => _run((file) async {
    switch (await _read(file)) {
      case Err(:final failure):
        return Err(failure);
      case Ok(value: final foods):
        if (!foods.any((f) => f.id == id)) return const Ok(unit);
        return await _writeThen(file, [
          for (final f in foods)
            if (f.id != id) f,
        ], unit);
    }
  });

  @override
  ResultFuture<Unit> deleteAllSavedFoods() => _run((file) async {
    // The temporary file too: one left by a write that was cut short holds
    // a whole copy of the list.
    for (final target in [File('${file.path}.tmp'), file]) {
      try {
        await target.delete();
      } on PathNotFoundException {
        // Not there: nothing to delete.
      } on FileSystemException catch (e) {
        return Err(
          SavedFoodStorageFailure(
            'Could not delete the saved foods file ${target.path}',
            cause: e,
          ),
        );
      }
    }
    return const Ok(unit);
  });

  static ValidationFailure? _invalid(FoodItemDraft food) => validateSavedFood(
    name: food.name,
    amount: food.amount,
    kcal: food.kcal,
    proteinGrams: food.proteinGrams,
    carbsGrams: food.carbsGrams,
    fatGrams: food.fatGrams,
  );

  static String? _text(String? value) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }

  /// The saved foods in [file]: missing or unreadable is none.
  Future<Result<List<SavedFood>>> _read(File file) async {
    final List<int> bytes;
    try {
      bytes = await file.readAsBytes();
    } on PathNotFoundException {
      return const Ok([]);
    } on FileSystemException catch (e) {
      return Err(
        SavedFoodStorageFailure(
          'Could not read the saved foods file ${file.path}',
          cause: e,
        ),
      );
    }
    try {
      return Ok(decodeSavedFoodsFile(jsonDecode(utf8.decode(bytes))));
    } on FormatException {
      return const Ok([]);
    }
  }

  /// Writes [foods], then answers [value].
  Future<Result<T>> _writeThen<T>(
    File file,
    List<SavedFood> foods,
    T value,
  ) async {
    final tmp = File('${file.path}.tmp');
    try {
      await file.parent.create(recursive: true);
      await tmp.writeAsString(
        jsonEncode(encodeSavedFoodsFile(sortSavedFoods(foods))),
        flush: true,
      );
      await tmp.rename(file.path);
      return Ok(value);
    } on FileSystemException catch (e) {
      return Err(
        SavedFoodStorageFailure(
          'Could not write the saved foods file ${file.path}',
          cause: e,
        ),
      );
    }
  }

  /// Runs [op] with the located file, after every earlier operation.
  Future<Result<T>> _run<T>(Future<Result<T>> Function(File file) op) {
    final next = _queue.then((_) async {
      final File file;
      try {
        file = _file ??= await _locate();
      } on Object catch (e) {
        return Err<T>(
          SavedFoodStorageFailure(
            'Could not find the saved foods file',
            cause: e,
          ),
        );
      }
      return await op(file);
    });
    _queue = next.then<void>((_) {}, onError: (Object _) {});
    return next;
  }
}
