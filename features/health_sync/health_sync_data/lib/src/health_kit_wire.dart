import 'package:health_sync_domain/health_sync_domain.dart';

/// The `steady/healthkit` platform channel's contract, shared by
/// `MethodChannelHealthKitRepository` and the Swift handler in
/// `app/ios/Runner/HealthKitChannel.swift`. Change both sides together.
///
/// iOS only: nothing on macOS answers this channel.
abstract final class HealthKitChannel {
  /// The channel name.
  static const name = 'steady/healthkit';

  /// No arguments. Returns a bool: `HKHealthStore.isHealthDataAvailable()`.
  static const isAvailableMethod = 'isAvailable';

  /// No arguments. Returns `unavailable`, `notDetermined` or `requested`
  /// (see [healthAuthorizationStatusFromWire]).
  static const authorizationStatusMethod = 'authorizationStatus';

  /// No arguments. Shows the read-only permission sheet (step count, active
  /// energy, basal energy, body mass, dietary energy) if needed. Returns
  /// `null`; errors are `FlutterError`s.
  static const requestAuthorizationMethod = 'requestAuthorization';

  /// No arguments. Shows the read-permission sheet for workouts alone, if
  /// iOS hasn't shown it for them. Returns `null`. [authorizationStatusMethod]
  /// deliberately doesn't count workouts, so it stays `requested` for people
  /// who answered before workouts were read.
  static const requestWorkoutAccessMethod = 'requestWorkoutAccess';

  /// Arguments `{start: int, end: int}`, epoch milliseconds, start not after
  /// end. Returns one map per `HKWorkout` that started in the range, oldest
  /// first: `{type: String, start: int, end: int, durationSeconds: int,
  /// activeKcal: int?, source: String?}`. `type` is Steady's stable code
  /// (`running`, `tennis`, ...); a type Steady doesn't name is `other`, never
  /// dropped. `activeKcal` and `source` are absent or `null` when not
  /// recorded. An empty list means none, or no read access (HealthKit never
  /// says which).
  static const workoutsBetweenMethod = 'workoutsBetween';

  /// Arguments `{start: 'yyyy-MM-dd', end: 'yyyy-MM-dd'}`, inclusive local
  /// calendar days. Returns a list with one map per day:
  /// `{date: 'yyyy-MM-dd', steps: int?, activeKcal: int?, basalKcal: int?,
  /// weightKg: double?, eatenKcalSteady: int?, eatenKcalOther: int?,
  /// proteinGSteady: double?, proteinGOther: double?, carbsGSteady: double?,
  /// carbsGOther: double?, fatGSteady: double?, fatGOther: double?}`.
  /// `weightKg` is the day's latest reading, not a sum. The `*Steady` values
  /// are summed over the samples Steady wrote (its own source); the
  /// `*Other` values over every other source, merged the way the Health app
  /// merges them.
  ///
  /// `null` means Steady got no samples of that type that day, which is
  /// *not* the same as "nothing was recorded": HealthKit never tells an app
  /// whether read access was granted, so a type the user didn't allow also
  /// reads as `null` on every day. For weight and what was eaten it also
  /// covers a permission sheet that hasn't been shown yet (people who
  /// connected Health before those types were read). So a `null` must
  /// never be shown as a fact about the day, like "no reading today",
  /// unless the same type has a value elsewhere in the range, which shows
  /// access was granted.
  static const dailyTotalsMethod = 'dailyTotals';

  /// Arguments `{kind: 'steps' | 'burned' | 'eaten', start: 'yyyy-MM-dd'?,
  /// end: 'yyyy-MM-dd'}`, inclusive local calendar days; no `start` is the
  /// first day Health has. Returns [dailyTotalsMethod]'s maps with only that
  /// kind's keys, for the days that have a value.
  static const dailyHistoryMethod = 'dailyHistory';

  /// No arguments. Returns one map per local calendar day with a body mass
  /// sample, over all of Health: `{date: 'yyyy-MM-dd', weightKg: double}`,
  /// the day's latest reading. Days without one are left out. An empty list
  /// means none, no read access, or a sheet not shown yet.
  static const weighInsMethod = 'weighIns';

  /// No arguments. Returns `kg`, `lb` or `st` (see
  /// [weightUnitFromWire]).
  static const preferredWeightUnitMethod = 'preferredWeightUnit';

  /// No arguments. Returns `unavailable`, `notDetermined`, `allowed` or
  /// `denied`: whether Steady may write body mass (see
  /// [healthWriteStatusFromWire]).
  static const weightWriteStatusMethod = 'weightWriteStatus';

  /// No arguments. Shows the permission sheet asking to write body mass,
  /// and to read body mass (not the other types [requestAuthorizationMethod]
  /// reads), if needed. Returns `null`.
  static const requestWeightWriteAccessMethod = 'requestWeightWriteAccess';

  /// Arguments `{kg: double, at: int}`, `at` in milliseconds since the
  /// epoch. Saves one body mass sample, marked as entered by hand. Returns
  /// `null`; [writeDeniedCode] when writing weight isn't allowed.
  static const saveWeightMethod = 'saveWeight';

  /// No arguments. Returns `unavailable`, `notDetermined`, `allowed` or
  /// `denied`: whether Steady may write food (see
  /// `HealthKitRepository.foodWriteStatus` for how the four types combine).
  static const foodWriteStatusMethod = 'foodWriteStatus';

  /// No arguments. Shows the permission sheet asking to write, and to read,
  /// dietary energy, protein, carbohydrates and fat, if needed. Returns
  /// `null`.
  static const requestFoodWriteAccessMethod = 'requestFoodWriteAccess';

  /// Arguments `{entries: [entry]}`, each entry
  /// `{entryId: String, mealId: String, kcal: int, at: int, name: String?,
  /// amount: String?, proteinG: double?, carbsG: double?, fatG: double?,
  /// estimated: bool}`, `at` in milliseconds since the epoch. Saves each
  /// entry's samples (replacing any with the same `entryId`). Returns
  /// `null`; [writeDeniedCode] when writing dietary energy isn't allowed,
  /// [saveFailedCode] or [deleteFailedCode] when Health refused.
  static const saveFoodEntriesMethod = 'saveFoodEntries';

  /// Arguments `{entryIds: [String]}`. Deletes Steady's samples (all four
  /// types) with those entry ids. Returns `null`; [writeDeniedCode] when
  /// writing dietary energy isn't allowed, [deleteFailedCode] when Health
  /// refused.
  static const deleteFoodEntriesMethod = 'deleteFoodEntries';

  /// Arguments `{date: 'yyyy-MM-dd'}`, a local calendar day. Returns a list
  /// of entries in [saveFoodEntriesMethod]'s shape, oldest first: the
  /// entries Steady wrote that day, read back by source.
  static const steadyFoodEntriesMethod = 'steadyFoodEntries';

  /// Arguments `{start: 'yyyy-MM-dd', end: 'yyyy-MM-dd'}`, local calendar
  /// days, inclusive. Returns [steadyFoodEntriesMethod]'s shape: the
  /// entries Steady wrote on those days, oldest first (#237).
  static const steadyFoodEntriesBetweenMethod = 'steadyFoodEntriesBetween';

  /// No arguments. Returns a bool: whether Health holds any food entry
  /// Steady wrote, on any day (a dietary energy sample of its own with an
  /// entry id). `false` before food was ever asked about.
  static const hasSteadyFoodEntriesMethod = 'hasSteadyFoodEntries';

  /// The `FlutterError` code for a write when writing that type (body mass,
  /// or dietary energy) isn't allowed.
  static const writeDeniedCode = 'writeDenied';

  /// The `FlutterError` code when Health refused a save.
  static const saveFailedCode = 'saveFailed';

  /// The `FlutterError` code when Health refused a delete (also an edit
  /// whose new samples were saved but whose old ones weren't removed).
  static const deleteFailedCode = 'deleteFailed';

  /// The `FlutterError` code the native side uses when Health isn't
  /// available on the device.
  static const unavailableCode = 'unavailable';

  /// The `FlutterError` code for `dailyTotals` called before the permission
  /// sheet was ever shown.
  static const authorizationNotDeterminedCode = 'authorizationNotDetermined';
}

/// Maps the `authorizationStatus` wire string. Anything unknown, including
/// `null`, is [HealthAuthorizationStatus.notDetermined]: asking again is
/// harmless, since iOS shows the sheet at most once per type.
HealthAuthorizationStatus healthAuthorizationStatusFromWire(Object? raw) =>
    switch (raw) {
      'unavailable' => HealthAuthorizationStatus.unavailable,
      'requested' => HealthAuthorizationStatus.requested,
      'notDetermined' => HealthAuthorizationStatus.notDetermined,
      _ => HealthAuthorizationStatus.notDetermined,
    };

/// Maps the `weightWriteStatus` wire string. Anything unknown, including
/// `null`, is [HealthWriteStatus.notDetermined]: asking shows the sheet only
/// if it's needed.
HealthWriteStatus healthWriteStatusFromWire(Object? raw) => switch (raw) {
  'unavailable' => HealthWriteStatus.unavailable,
  'allowed' => HealthWriteStatus.allowed,
  'denied' => HealthWriteStatus.denied,
  _ => HealthWriteStatus.notDetermined,
};

/// The `{entries: [...]}` argument of `saveFoodEntries` for [entries].
Map<String, Object?> healthFoodEntriesToWire(List<HealthFoodEntry> entries) => {
  'entries': [
    for (final e in entries)
      {
        'entryId': e.entryId,
        'mealId': e.mealId,
        'kcal': e.kcal,
        'at': e.at.millisecondsSinceEpoch,
        'name': e.name,
        'amount': e.amount,
        'proteinG': e.proteinGrams,
        'carbsG': e.carbsGrams,
        'fatG': e.fatGrams,
        'estimated': e.estimated,
        'mealName': e.mealName,
        'mealTemplateId': e.mealTemplateId,
      },
  ],
};

/// Decodes the `steadyFoodEntries` reply. Throws [FormatException] if it
/// isn't a list of entries in the documented shape.
List<HealthFoodEntry> healthFoodEntriesFromWire(Object? raw) {
  if (raw is! List<Object?>) {
    throw FormatException('Expected a list of food entries', raw);
  }
  return [
    for (final row in raw)
      if (row is Map<Object?, Object?>)
        HealthFoodEntry(
          entryId: _string(row, 'entryId'),
          mealId: _string(row, 'mealId'),
          kcal:
              _count(row, 'kcal') ??
              (throw FormatException('Expected "kcal"', row)),
          at: _instant(row, 'at'),
          name: _optionalString(row, 'name'),
          amount: _optionalString(row, 'amount'),
          proteinGrams: _grams(row, 'proteinG'),
          carbsGrams: _grams(row, 'carbsG'),
          fatGrams: _grams(row, 'fatG'),
          estimated: row['estimated'] == true,
          mealName: _optionalString(row, 'mealName'),
          mealTemplateId: _optionalString(row, 'mealTemplateId'),
        )
      else
        throw FormatException('Expected each entry to be a map', row),
  ];
}

/// Decodes the `workoutsBetween` reply, oldest first. Throws
/// [FormatException] if it isn't a list of maps in the documented shape. A
/// workout whose `type` is missing or empty is `other`, not dropped.
List<HealthWorkout> healthWorkoutsFromWire(Object? raw) {
  if (raw is! List<Object?>) {
    throw FormatException('Expected a list of workouts', raw);
  }
  final workouts = [
    for (final row in raw)
      if (row is Map<Object?, Object?>)
        HealthWorkout(
          activityType: switch (row['type']) {
            final String type when type.isNotEmpty => type,
            _ => otherWorkoutType,
          },
          start: _instant(row, 'start'),
          end: _instant(row, 'end'),
          durationSeconds:
              _count(row, 'durationSeconds') ??
              (throw FormatException('Expected "durationSeconds"', row)),
          activeKcal: _count(row, 'activeKcal'),
          sourceName: switch (_optionalString(row, 'source')) {
            final String name when name.isNotEmpty => name,
            _ => null,
          },
        )
      else
        throw FormatException('Expected each workout to be a map', row),
  ];
  return workouts..sort((a, b) => a.start.compareTo(b.start));
}

/// The types in [workouts] with how many of each, most recorded first, ties
/// by code.
List<RecordedWorkoutType> recordedWorkoutTypesOf(
  Iterable<HealthWorkout> workouts,
) {
  final counts = <String, int>{};
  for (final w in workouts) {
    counts[w.activityType] = (counts[w.activityType] ?? 0) + 1;
  }
  return [
    for (final e in counts.entries)
      RecordedWorkoutType(activityType: e.key, count: e.value),
  ]..sort((a, b) {
    final byCount = b.count.compareTo(a.count);
    return byCount != 0 ? byCount : a.activityType.compareTo(b.activityType);
  });
}

String _string(Map<Object?, Object?> row, String key) {
  final value = row[key];
  if (value is String && value.isNotEmpty) return value;
  throw FormatException('Expected "$key" to be a non-empty string', value);
}

String? _optionalString(Map<Object?, Object?> row, String key) {
  final value = row[key];
  if (value == null) return null;
  if (value is String) return value;
  throw FormatException('Expected "$key" to be a string', value);
}

DateTime _instant(Map<Object?, Object?> row, String key) {
  final value = row[key];
  if (value is num && value.isFinite) {
    return DateTime.fromMillisecondsSinceEpoch(value.round());
  }
  throw FormatException('Expected "$key" in epoch milliseconds', value);
}

/// The heaviest weight [HealthKitRepository.saveWeight] accepts, in
/// kilograms (exclusive).
const double maxSavedWeightKg = 1000;

/// [date]'s local calendar day, at local midnight. A UTC [DateTime] is
/// converted to local time first, so `DateTime.utc(2026, 10, 22, 2)` in
/// Chicago is October 21st: the wire contract is local calendar days.
DateTime healthLocalDay(DateTime date) {
  final local = date.toLocal();
  return DateTime(local.year, local.month, local.day);
}

/// Whether [date]'s local calendar day can be written as `yyyy-MM-dd`:
/// its year is 0000 to 9999.
bool isSupportedHealthDate(DateTime date) {
  final year = healthLocalDay(date).year;
  return year >= 0 && year <= 9999;
}

/// Maps the `preferredWeightUnit` wire string. Anything unknown, including
/// `null`, is [WeightUnit.kilograms], as on the native side.
WeightUnit weightUnitFromWire(Object? raw) => switch (raw) {
  'lb' => WeightUnit.pounds,
  'st' => WeightUnit.stones,
  _ => WeightUnit.kilograms,
};

/// Formats [date]'s local calendar day (see [healthLocalDay]) as
/// `yyyy-MM-dd`. Throws [RangeError] if the year is outside 0000 to 9999
/// (see [isSupportedHealthDate]), rather than emitting a malformed date.
String formatHealthDate(DateTime date) {
  final day = healthLocalDay(date);
  if (!isSupportedHealthDate(day)) {
    throw RangeError.range(day.year, 0, 9999, 'date.year');
  }
  final y = day.year.toString().padLeft(4, '0');
  final m = day.month.toString().padLeft(2, '0');
  final d = day.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

final _wireDate = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

/// Parses a `yyyy-MM-dd` wire date to local midnight. Throws
/// [FormatException] for anything else, including impossible dates such
/// as `2026-02-30`.
DateTime parseHealthDate(Object? raw) {
  final match = raw is String ? _wireDate.firstMatch(raw) : null;
  if (match == null) {
    throw FormatException('Expected a yyyy-MM-dd date', raw);
  }
  final year = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final day = int.parse(match.group(3)!);
  final date = DateTime(year, month, day);
  if (date.year != year || date.month != month || date.day != day) {
    throw FormatException('Not a calendar date', raw);
  }
  return date;
}

/// Decodes the `dailyTotals` reply. Throws [FormatException] if it isn't a
/// list of maps in the documented shape; the repository maps that to an
/// `UnknownFailure` rather than writing half-understood data.
///
/// Hand-written rather than a freezed DTO, like the `steady/daily_metrics`
/// row format in `daily_metrics_data`: flat fields don't need codegen.
List<HealthDayTotals> healthDayTotalsFromWire(Object? raw) {
  if (raw is! List<Object?>) {
    throw FormatException('Expected a list of days', raw);
  }
  return [
    for (final row in raw)
      if (row is Map<Object?, Object?>)
        HealthDayTotals(
          date: parseHealthDate(row['date']),
          steps: _count(row, 'steps'),
          caloriesBurnedActive: _count(row, 'activeKcal'),
          caloriesBurnedBasal: _count(row, 'basalKcal'),
          weightKg: _weight(row, 'weightKg'),
          caloriesEatenSteady: _count(row, 'eatenKcalSteady'),
          caloriesEatenOther: _count(row, 'eatenKcalOther'),
          proteinGramsSteady: _grams(row, 'proteinGSteady'),
          proteinGramsOther: _grams(row, 'proteinGOther'),
          carbsGramsSteady: _grams(row, 'carbsGSteady'),
          carbsGramsOther: _grams(row, 'carbsGOther'),
          fatGramsSteady: _grams(row, 'fatGSteady'),
          fatGramsOther: _grams(row, 'fatGOther'),
        )
      else
        throw FormatException('Expected each day to be a map', row),
  ];
}

/// Decodes the `weighIns` reply, oldest first. Throws [FormatException] if
/// it isn't a list of maps, each with a date and a positive weight.
List<HealthWeighIn> healthWeighInsFromWire(Object? raw) {
  if (raw is! List<Object?>) {
    throw FormatException('Expected a list of weigh-ins', raw);
  }
  return [
    for (final row in raw)
      if (row is Map<Object?, Object?>)
        (
          day: parseHealthDate(row['date']),
          kg:
              _weight(row, 'weightKg') ??
              (throw FormatException('Expected "weightKg"', row)),
        )
      else
        throw FormatException('Expected each weigh-in to be a map', row),
  ]..sort((a, b) => a.day.compareTo(b.day));
}

/// A non-negative whole number, or `null`. A `double` is accepted and
/// rounded, in case the native side ever sends an unrounded sum.
int? _count(Map<Object?, Object?> row, String key) {
  final value = row[key];
  if (value == null) return null;
  if (value is num && value.isFinite && value >= 0) return value.round();
  throw FormatException('Expected "$key" to be a non-negative number', value);
}

/// A positive weight in kilograms, or `null`. An `int` is accepted, since
/// a whole-kilogram reading may arrive without a fraction.
double? _weight(Map<Object?, Object?> row, String key) {
  final value = row[key];
  if (value == null) return null;
  if (value is num && value.isFinite && value > 0) return value.toDouble();
  throw FormatException('Expected "$key" to be a positive number', value);
}

/// A non-negative amount in grams, or `null`.
double? _grams(Map<Object?, Object?> row, String key) {
  final value = row[key];
  if (value == null) return null;
  if (value is num && value.isFinite && value >= 0) return value.toDouble();
  throw FormatException('Expected "$key" to be a non-negative number', value);
}
