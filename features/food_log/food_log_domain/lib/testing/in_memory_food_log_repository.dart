import 'package:failures/failures.dart';
import 'package:food_log_domain/food_log_domain.dart';

/// A [FoodLogRepository] in memory: [entries] is what's "in Apple Health".
///
/// Follows the same contract as `HealthFoodLogRepository`
/// (`package:food_log_data/testing/food_log_repository_contract.dart`):
/// [validateFoodMeal]'s rules, write access that the first
/// [requestWriteAccess] answers with [allowWhenAsked], and ids `entry-1`,
/// `meal-1`, … unless `newId` is given.
class InMemoryFoodLogRepository implements FoodLogRepository {
  /// Creates the repository. [clock] is "now" for the time check.
  InMemoryFoodLogRepository({
    this.access = FoodWriteAccess.notAsked,
    this.allowWhenAsked = true,
    DateTime Function()? clock,
    this._newId,
  }) : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;
  final String Function(String kind)? _newId;
  var _ids = 0;

  /// What [writeAccess] answers.
  FoodWriteAccess access;

  /// What the person picks on the permission sheet.
  bool allowWhenAsked;

  /// When set, every call fails with it.
  Failure? failure;

  /// What's saved, by entry id.
  final Map<String, FoodEntry> entries = {};

  /// How many times [requestWriteAccess] was called.
  int requestWriteAccessCalls = 0;

  String _id(String kind) => _newId?.call(kind) ?? '$kind-${++_ids}';

  @override
  ResultFuture<FoodWriteAccess> writeAccess() async =>
      failure == null ? Ok(access) : Err(failure!);

  @override
  ResultFuture<Unit> requestWriteAccess() async {
    requestWriteAccessCalls++;
    if (failure case final failure?) return Err(failure);
    if (access == FoodWriteAccess.unavailable) {
      return const Err(FoodLogHealthUnavailableFailure());
    }
    if (access == FoodWriteAccess.notAsked) {
      access = allowWhenAsked
          ? FoodWriteAccess.allowed
          : FoodWriteAccess.denied;
    }
    return const Ok(unit);
  }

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
    if (_writeFailure() case final failure?) return Err(failure);
    final mealId = _id('meal');
    final saved = [
      for (final item in items)
        FoodEntry(
          entryId: _id('entry'),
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
    for (final entry in saved) {
      entries[entry.entryId] = entry;
    }
    return Ok(saved);
  }

  @override
  ResultFuture<FoodEntry> updateEntry(FoodEntry entry) async {
    if (validateFoodEntry(entry, now: _clock()) case final invalid?) {
      return Err(invalid);
    }
    if (_writeFailure() case final failure?) return Err(failure);
    final stored = entry.copyWith(
      name: _text(entry.name),
      amount: _text(entry.amount),
    );
    entries[entry.entryId] = stored;
    return Ok(stored);
  }

  @override
  ResultFuture<Unit> deleteEntries(Set<String> entryIds) async {
    if (entryIds.isEmpty) return const Ok(unit);
    if (_writeFailure() case final failure?) return Err(failure);
    entryIds.forEach(entries.remove);
    return const Ok(unit);
  }

  @override
  ResultFuture<List<FoodEntry>> entriesFor(DateTime day) async {
    if (failure case final failure?) return Err(failure);
    final local = day.toLocal();
    bool sameDay(DateTime at) {
      final t = at.toLocal();
      return t.year == local.year &&
          t.month == local.month &&
          t.day == local.day;
    }

    return Ok(
      [
        for (final e in entries.values)
          if (sameDay(e.loggedAt)) e,
      ]..sort((a, b) {
        final byTime = a.loggedAt.compareTo(b.loggedAt);
        return byTime != 0 ? byTime : a.entryId.compareTo(b.entryId);
      }),
    );
  }

  @override
  ResultFuture<List<FoodEntry>> entriesBetween(
    DateTime firstDay,
    DateTime lastDay,
  ) async {
    if (failure case final failure?) return Err(failure);
    DateTime dayOf(DateTime at) {
      final t = at.toLocal();
      return DateTime(t.year, t.month, t.day);
    }

    final first = dayOf(firstDay);
    final last = dayOf(lastDay);
    if (first.isAfter(last)) {
      return const Err(ValidationFailure('start must not be after end'));
    }
    return Ok(
      [
        for (final e in entries.values)
          if (!dayOf(e.loggedAt).isBefore(first) &&
              !dayOf(e.loggedAt).isAfter(last))
            e,
      ]..sort((a, b) {
        final byTime = a.loggedAt.compareTo(b.loggedAt);
        return byTime != 0 ? byTime : a.entryId.compareTo(b.entryId);
      }),
    );
  }

  @override
  ResultFuture<bool> hasLoggedFood() async {
    if (failure case final failure?) return Err(failure);
    if (access == FoodWriteAccess.unavailable) {
      return const Err(FoodLogHealthUnavailableFailure());
    }
    return Ok(entries.isNotEmpty);
  }

  static String? _text(String? value) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }

  Failure? _writeFailure() =>
      failure ??
      switch (access) {
        FoodWriteAccess.allowed => null,
        FoodWriteAccess.unavailable => const FoodLogHealthUnavailableFailure(),
        FoodWriteAccess.notAsked ||
        FoodWriteAccess.denied => const FoodLogWriteDeniedFailure(),
      };
}
