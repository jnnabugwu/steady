import 'dart:convert';
import 'dart:io';

import 'package:failures/failures.dart';
import 'package:food_log_data/src/health_food_log_repository.dart';
import 'package:food_log_data/src/meals_json.dart';
import 'package:food_log_domain/food_log_domain.dart';

/// A [MealRepository] kept in one small JSON file on this iPhone,
/// `meals.json` (shape in [encodeMealsFile]), My meals, #367.
///
/// **Device-only, by design** (CLAUDE.md §7): the app keeps it in the
/// application support directory, next to `onboarding.json`. Never
/// SwiftData or CloudKit, never synced: a list of what someone eats is
/// health information (App Store 5.1.3(ii)). Like any local file it's in
/// the person's own iOS device backup. It holds each meal's name and its
/// foods' names, amounts, calories and macros, never a photo.
///
/// - **Lazy.** The constructor does no I/O; the file is located on first
///   use.
/// - **Serialized.** Operations run one at a time in call order, so a
///   write's read-modify-write can't interleave with another's.
/// - **No cache.** Every call reads the file (a few dozen meals at most).
/// - **Missing or unreadable reads as empty** (not UTF-8, not JSON, not the
///   shape Steady writes, or another version), and the next write replaces
///   the file, as onboarding's does.
/// - **Atomic writes.** A write goes to `<file>.tmp` and is renamed over the
///   file. Parent directories are created if missing.
/// - **File-system errors** (and a `locate` that throws) are
///   `Err(MealStorageFailure)`; nothing is written.
class FileMealRepository implements MealRepository {
  /// Creates a store backed by [file]. Does no I/O until first use.
  FileMealRepository(
    File file, {
    DateTime Function()? clock,
    String Function()? newId,
  }) : this.locatedBy(() async => file, clock: clock, newId: newId);

  /// Creates a store whose file is found by [locate] on first use (e.g.
  /// under `getApplicationSupportDirectory()`). [clock] is "now" for a new
  /// food's `savedAt`; [newId] makes its id (a random UUID by default).
  FileMealRepository.locatedBy(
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
  ResultFuture<List<Meal>> meals() => _run(
    (file) async => switch (await _read(file)) {
      Ok(:final value) => Ok(sortMeals(value)),
      Err(:final failure) => Err(failure),
    },
  );

  @override
  ResultFuture<Meal> addMeal({
    required String name,
    required List<FoodItemDraft> items,
  }) => _run((file) async {
    if (validateMeal(name: name, items: items) case final bad?) {
      return Err(bad);
    }
    switch (await _read(file)) {
      case Err(:final failure):
        return Err(failure);
      case Ok(value: final meals):
        final key = mealNameKey(name);
        if (meals.any((m) => mealNameKey(m.name) == key)) {
          return const Err(mealNameTaken);
        }
        final saved = Meal(
          id: _newId(),
          name: name.trim(),
          items: tidyMealItems(items),
          savedAt: _clock().toUtc(),
        );
        return await _writeThen(file, [...meals, saved], saved);
    }
  });

  @override
  ResultFuture<Meal> updateMeal(Meal meal) => _run((file) async {
    if (validateMeal(name: meal.name, items: meal.items) case final bad?) {
      return Err(bad);
    }
    switch (await _read(file)) {
      case Err(:final failure):
        return Err(failure);
      case Ok(value: final meals):
        final current = meals.where((m) => m.id == meal.id).firstOrNull;
        if (current == null) {
          return const Err(NotFoundFailure('That meal isn’t saved'));
        }
        final key = mealNameKey(meal.name);
        if (meals.any((m) => m.id != meal.id && mealNameKey(m.name) == key)) {
          return const Err(mealNameTaken);
        }
        final saved = meal.copyWith(
          name: meal.name.trim(),
          items: tidyMealItems(meal.items),
          savedAt: current.savedAt,
        );
        return await _writeThen(file, [
          for (final m in meals)
            if (m.id == saved.id) saved else m,
        ], saved);
    }
  });

  @override
  ResultFuture<Unit> deleteMeal(String id) => _run((file) async {
    switch (await _read(file)) {
      case Err(:final failure):
        return Err(failure);
      case Ok(value: final meals):
        if (!meals.any((m) => m.id == id)) return const Ok(unit);
        return await _writeThen(file, [
          for (final m in meals)
            if (m.id != id) m,
        ], unit);
    }
  });

  @override
  ResultFuture<Unit> deleteAllMeals() => _run((file) async {
    // The temporary file too: one left by a write that was cut short holds
    // a whole copy of the list.
    for (final target in [File('${file.path}.tmp'), file]) {
      try {
        await target.delete();
      } on PathNotFoundException {
        // Not there: nothing to delete.
      } on FileSystemException catch (e) {
        return Err(
          MealStorageFailure(
            'Could not delete the meals file ${target.path}',
            cause: e,
          ),
        );
      }
    }
    return const Ok(unit);
  });

  /// The meals in [file]: missing or unreadable is none.
  Future<Result<List<Meal>>> _read(File file) async {
    final List<int> bytes;
    try {
      bytes = await file.readAsBytes();
    } on PathNotFoundException {
      return const Ok([]);
    } on FileSystemException catch (e) {
      return Err(
        MealStorageFailure(
          'Could not read the meals file ${file.path}',
          cause: e,
        ),
      );
    }
    try {
      return Ok(decodeMealsFile(jsonDecode(utf8.decode(bytes))));
    } on FormatException {
      return const Ok([]);
    }
  }

  /// Writes [meals], then answers [value].
  Future<Result<T>> _writeThen<T>(File file, List<Meal> meals, T value) async {
    final tmp = File('${file.path}.tmp');
    try {
      await file.parent.create(recursive: true);
      await tmp.writeAsString(
        jsonEncode(encodeMealsFile(sortMeals(meals))),
        flush: true,
      );
      await tmp.rename(file.path);
      return Ok(value);
    } on FileSystemException catch (e) {
      return Err(
        MealStorageFailure(
          'Could not write the meals file ${file.path}',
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
          MealStorageFailure('Could not find the meals file', cause: e),
        );
      }
      return await op(file);
    });
    _queue = next.then<void>((_) {}, onError: (Object _) {});
    return next;
  }
}
