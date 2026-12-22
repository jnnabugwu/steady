import 'dart:math';

import 'package:failures/failures.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:health_sync_domain/health_sync_domain.dart';

/// [FoodLogRepository] over Apple Health: `health_sync`'s
/// [HealthKitRepository] food methods (#199), the app's one Health source.
/// iPhone only.
///
/// Health is the food log: every entry is a dietary energy sample (plus one
/// per macro it has), carrying its entry id and meal id, and Steady keeps
/// no copy anywhere else (App Store 5.1.3(ii)). This writes only through
/// an explicit [saveMeal], [updateEntry] or [deleteEntries]; asking and
/// reading never write.
///
/// - **Ids are made here:** a random UUID per item, and one per meal.
/// - **Checked first:** a meal or edit that breaks [validateFoodMeal]'s
///   rules is a `ValidationFailure` and nothing reaches Health (which
///   checks again).
/// - **Failures** become the domain's [FoodLogFailure]s:
///   [HealthWriteDeniedFailure] → [FoodLogWriteDeniedFailure]; Health not
///   available on this device (the channel's `unavailable` code) →
///   [FoodLogHealthUnavailableFailure]; anything else Health or its channel
///   answers → [FoodLogHealthFailure]. A `ValidationFailure` stays one.
class HealthFoodLogRepository implements FoodLogRepository {
  /// Creates the repository over `health`. [newId] makes every id (a
  /// random version 4 UUID by default); [clock] is "now" for the time
  /// check.
  HealthFoodLogRepository(
    this._health, {
    String Function()? newId,
    DateTime Function()? clock,
  }) : _newId = newId ?? randomFoodLogId,
       _clock = clock ?? DateTime.now;

  final HealthKitRepository _health;
  final String Function() _newId;
  final DateTime Function() _clock;

  /// The `health_sync` channel's code for Health not being available on
  /// this device (`HealthKitChannel.unavailableCode` in `health_sync_data`,
  /// which this package may not import).
  static const _unavailableCode = 'unavailable';

  @override
  ResultFuture<FoodWriteAccess> writeAccess() async =>
      switch (await _health.foodWriteStatus()) {
        Ok(:final value) => Ok(switch (value) {
          HealthWriteStatus.unavailable => FoodWriteAccess.unavailable,
          HealthWriteStatus.notDetermined => FoodWriteAccess.notAsked,
          HealthWriteStatus.allowed => FoodWriteAccess.allowed,
          HealthWriteStatus.denied => FoodWriteAccess.denied,
        }),
        Err(:final failure) => Err(_failure(failure)),
      };

  @override
  ResultFuture<Unit> requestWriteAccess() async =>
      _unit(await _health.requestFoodWriteAccess());

  @override
  ResultFuture<List<FoodEntry>> saveMeal(
    List<FoodItemDraft> items, {
    required DateTime eatenAt,
    String? mealName,
    String? mealTemplateId,
  }) async {
    if (validateFoodMeal(items, eatenAt: eatenAt, now: _clock()) ??
            validateMealLabel(mealName, mealTemplateId)
        case final invalid?) {
      return Err(invalid);
    }
    final mealId = _newId();
    final entries = [
      for (final item in items)
        FoodEntry(
          entryId: _newId(),
          mealId: mealId,
          kcal: item.kcal,
          loggedAt: eatenAt,
          name: _text(item.name),
          amount: _text(item.amount),
          proteinGrams: item.proteinGrams,
          carbsGrams: item.carbsGrams,
          fatGrams: item.fatGrams,
          estimated: item.estimated,
          mealName: _text(mealName),
          mealTemplateId: _text(mealTemplateId),
        ),
    ];
    return switch (await _health.saveFoodEntries([
      for (final entry in entries) _toHealth(entry),
    ])) {
      Ok() => Ok(entries),
      Err(:final failure) => Err(_failure(failure)),
    };
  }

  @override
  ResultFuture<FoodEntry> updateEntry(FoodEntry entry) async {
    if (validateFoodEntry(entry, now: _clock()) case final invalid?) {
      return Err(invalid);
    }
    final stored = entry.copyWith(
      name: _text(entry.name),
      amount: _text(entry.amount),
    );
    return switch (await _health.saveFoodEntries([_toHealth(stored)])) {
      Ok() => Ok(stored),
      Err(:final failure) => Err(_failure(failure)),
    };
  }

  @override
  ResultFuture<Unit> deleteEntries(Set<String> entryIds) async =>
      _unit(await _health.deleteFoodEntries(entryIds));

  @override
  ResultFuture<List<FoodEntry>> entriesFor(DateTime day) async =>
      switch (await _health.steadyFoodEntries(day)) {
        Ok(:final value) => Ok([for (final e in value) _fromHealth(e)]),
        Err(:final failure) => Err(_failure(failure)),
      };

  @override
  ResultFuture<List<FoodEntry>> entriesBetween(
    DateTime firstDay,
    DateTime lastDay,
  ) async =>
      switch (await _health.steadyFoodEntriesBetween(firstDay, lastDay)) {
        Ok(:final value) => Ok([for (final e in value) _fromHealth(e)]),
        Err(:final failure) => Err(_failure(failure)),
      };

  @override
  ResultFuture<bool> hasLoggedFood() async =>
      switch (await _health.hasSteadyFoodEntries()) {
        Ok(:final value) => Ok(value),
        Err(:final failure) => Err(_failure(failure)),
      };

  static Result<Unit> _unit(Result<Unit> result) => switch (result) {
    Ok() => const Ok(unit),
    Err(:final failure) => Err(_failure(failure)),
  };

  /// A name or amount as stored: trimmed, and `null` when blank.
  static String? _text(String? value) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }

  static HealthFoodEntry _toHealth(FoodEntry entry) => HealthFoodEntry(
    entryId: entry.entryId,
    mealId: entry.mealId,
    kcal: entry.kcal,
    at: entry.loggedAt,
    name: entry.name,
    amount: entry.amount,
    proteinGrams: entry.proteinGrams,
    carbsGrams: entry.carbsGrams,
    fatGrams: entry.fatGrams,
    estimated: entry.estimated,
    mealName: entry.mealName,
    mealTemplateId: entry.mealTemplateId,
  );

  static FoodEntry _fromHealth(HealthFoodEntry entry) => FoodEntry(
    entryId: entry.entryId,
    mealId: entry.mealId,
    kcal: entry.kcal,
    loggedAt: entry.at,
    name: entry.name,
    amount: entry.amount,
    proteinGrams: entry.proteinGrams,
    carbsGrams: entry.carbsGrams,
    fatGrams: entry.fatGrams,
    estimated: entry.estimated,
    mealName: entry.mealName,
    mealTemplateId: entry.mealTemplateId,
  );

  /// The domain's failure for what Health answered.
  static Failure _failure(Failure failure) => switch (failure) {
    ValidationFailure() || FoodLogFailure() => failure,
    HealthWriteDeniedFailure() => FoodLogWriteDeniedFailure(cause: failure),
    PlatformChannelFailure(code: _unavailableCode) =>
      FoodLogHealthUnavailableFailure(cause: failure),
    _ => FoodLogHealthFailure(failure.message, cause: failure),
  };
}

final Random _random = Random.secure();

/// A random version 4 UUID, e.g. `3f2b8c1e-9a4d-4c7e-8b21-5d0f6a7e9c13`:
/// a food entry's or meal's id, or a pending estimate's.
String randomFoodLogId() {
  final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40; // version 4
  bytes[8] = (bytes[8] & 0x3f) | 0x80; // RFC 4122 variant
  final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}
