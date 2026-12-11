import 'dart:typed_data';

import 'package:failures/failures.dart';
import 'package:food_log_domain/food_log_domain.dart';

/// A [FoodPhotoStore] in memory, aged by its clock, with the same rules as
/// the file store: one photo per meal, and [sweep] deletes those whose
/// meal isn't waiting or that are more than [pendingEstimateLifetime] old.
class InMemoryFoodPhotoStore implements FoodPhotoStore {
  /// Creates an empty store.
  InMemoryFoodPhotoStore({DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;

  /// What's kept: the meal's id to its photo and when it was kept.
  final Map<String, ({Uint8List jpeg, DateTime keptAt})> photos = {};

  /// Every meal whose photo was deleted, in order (sweeps included).
  final List<String> deleted = [];

  /// When set, every call fails with it.
  Failure? failure;

  @override
  ResultFuture<Unit> keep(String mealId, Uint8List jpeg) async {
    if (failure case final failure?) return Err(failure);
    photos[mealId] = (jpeg: jpeg, keptAt: _clock());
    return const Ok(unit);
  }

  @override
  ResultFuture<Uint8List?> read(String mealId) async {
    if (failure case final failure?) return Err(failure);
    return Ok(photos[mealId]?.jpeg);
  }

  @override
  ResultFuture<Unit> delete(String mealId) async {
    if (failure case final failure?) return Err(failure);
    if (photos.remove(mealId) != null) deleted.add(mealId);
    return const Ok(unit);
  }

  @override
  ResultFuture<int> sweep({required Set<String> waiting}) async {
    if (failure case final failure?) return Err(failure);
    final now = _clock();
    final gone = [
      for (final MapEntry(:key, :value) in photos.entries)
        if (!waiting.contains(key) ||
            !now.isBefore(value.keptAt.add(pendingEstimateLifetime)))
          key,
    ];
    for (final id in gone) {
      photos.remove(id);
      deleted.add(id);
    }
    return Ok(gone.length);
  }
}
