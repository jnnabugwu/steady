import 'package:failures/failures.dart';
import 'package:health_sync_domain/health_sync_domain.dart';

/// Apple Health's food methods, in memory, for `HealthFoodLogRepository`'s
/// tests. `food_log_data` may not depend on `health_sync_data` (CLAUDE.md
/// §2), so this is its own stand-in, written from `HealthKitRepository`'s
/// doc comments and `InMemoryHealthKitRepository` (#199): our reading of
/// HealthKit, not recorded device behaviour.
///
/// - Validates with [validateHealthFoodEntries] before anything else.
/// - Where Health is unavailable ([available] false), the write status is
///   `unavailable` and asking, saving or deleting answers the channel's
///   `unavailable` code.
/// - Saving or deleting (anything) without `allowed` is
///   [HealthWriteDeniedFailure].
/// - [steadyFoodEntries] answers a local day's entries, oldest first, and
///   a `ValidationFailure` for a local year outside 0000 to 9999;
///   [steadyFoodEntriesBetween] the same over a range of local days, and a
///   `ValidationFailure` for a start after the end.
/// - [hasSteadyFoodEntries] answers whether any entry is in Health, or the
///   channel's `unavailable` code where Health is unavailable.
///
/// Every other method throws: food logging never calls them.
class FakeHealth implements HealthKitRepository {
  /// A Health with [permission] for food, answering [allowWhenAsked].
  FakeHealth({
    this.permission = HealthWriteStatus.allowed,
    this.allowWhenAsked = true,
    this.available = true,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;

  /// What [foodWriteStatus] answers where Health is available.
  HealthWriteStatus permission;

  /// What the person picks on the permission sheet.
  bool allowWhenAsked;

  /// Whether Health is available on this device.
  bool available;

  /// When set, every food call fails with it.
  Failure? failure;

  /// The entries in Health, by id.
  final Map<String, HealthFoodEntry> entries = {};

  /// Every list [saveFoodEntries] was called with.
  final List<List<HealthFoodEntry>> saves = [];

  /// Every set [deleteFoodEntries] was called with.
  final List<Set<String>> deletes = [];

  static const _unavailable = Err<Unit>(
    PlatformChannelFailure(
      'Health data is not available on this device',
      code: 'unavailable',
    ),
  );

  @override
  ResultFuture<HealthWriteStatus> foodWriteStatus() async {
    if (failure case final failure?) return Err(failure);
    return Ok(available ? permission : HealthWriteStatus.unavailable);
  }

  @override
  ResultFuture<Unit> requestFoodWriteAccess() async {
    if (failure case final failure?) return Err(failure);
    if (!available) return _unavailable;
    if (permission == HealthWriteStatus.notDetermined) {
      permission = allowWhenAsked
          ? HealthWriteStatus.allowed
          : HealthWriteStatus.denied;
    }
    return const Ok(unit);
  }

  @override
  ResultFuture<Unit> saveFoodEntries(List<HealthFoodEntry> entries) async {
    saves.add(List.unmodifiable(entries));
    if (failure case final failure?) return Err(failure);
    if (validateHealthFoodEntries(entries, now: _clock()) case final invalid?) {
      return Err(invalid);
    }
    if (!available) return _unavailable;
    if (permission != HealthWriteStatus.allowed) {
      return const Err(HealthWriteDeniedFailure());
    }
    for (final entry in entries) {
      this.entries[entry.entryId] = entry;
    }
    return const Ok(unit);
  }

  @override
  ResultFuture<Unit> deleteFoodEntries(Set<String> entryIds) async {
    deletes.add(Set.unmodifiable(entryIds));
    if (failure case final failure?) return Err(failure);
    if (entryIds.isEmpty) return const Ok(unit);
    if (!available) return _unavailable;
    if (permission != HealthWriteStatus.allowed) {
      return const Err(HealthWriteDeniedFailure());
    }
    entryIds.forEach(entries.remove);
    return const Ok(unit);
  }

  @override
  ResultFuture<List<HealthFoodEntry>> steadyFoodEntries(DateTime day) async {
    if (failure case final failure?) return Err(failure);
    final local = day.toLocal();
    // Like both real repositories (`isSupportedHealthDate` in
    // health_sync_data, which this package may not import).
    if (local.year < 0 || local.year > 9999) {
      return const Err(
        ValidationFailure('day must be in the years 0000 to 9999'),
      );
    }
    bool sameDay(DateTime at) {
      final t = at.toLocal();
      return t.year == local.year &&
          t.month == local.month &&
          t.day == local.day;
    }

    return Ok(
      [
        for (final e in entries.values)
          if (sameDay(e.at)) e,
      ]..sort((a, b) {
        final byTime = a.at.compareTo(b.at);
        return byTime != 0 ? byTime : a.entryId.compareTo(b.entryId);
      }),
    );
  }

  @override
  ResultFuture<List<HealthFoodEntry>> steadyFoodEntriesBetween(
    DateTime start,
    DateTime end,
  ) async {
    if (failure case final failure?) return Err(failure);
    DateTime dayOf(DateTime at) {
      final t = at.toLocal();
      return DateTime(t.year, t.month, t.day);
    }

    final first = dayOf(start);
    final last = dayOf(end);
    if (first.year < 0 || last.year > 9999) {
      return const Err(
        ValidationFailure('start and end must be in the years 0000 to 9999'),
      );
    }
    if (first.isAfter(last)) {
      return const Err(ValidationFailure('start must not be after end'));
    }
    return Ok(
      [
        for (final e in entries.values)
          if (!dayOf(e.at).isBefore(first) && !dayOf(e.at).isAfter(last)) e,
      ]..sort((a, b) {
        final byTime = a.at.compareTo(b.at);
        return byTime != 0 ? byTime : a.entryId.compareTo(b.entryId);
      }),
    );
  }

  @override
  ResultFuture<bool> hasSteadyFoodEntries() async {
    if (failure case final failure?) return Err(failure);
    if (!available) {
      return const Err(
        PlatformChannelFailure(
          'Health data is not available on this device',
          code: 'unavailable',
        ),
      );
    }
    return Ok(entries.isNotEmpty);
  }

  @override
  Object? noSuchMethod(Invocation invocation) => throw UnimplementedError(
    'Food logging never calls ${invocation.memberName}',
  );
}
