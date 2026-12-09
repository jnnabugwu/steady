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

  /// Arguments `{start: 'yyyy-MM-dd', end: 'yyyy-MM-dd'}`, inclusive local
  /// calendar days. Returns a list with one map per day:
  /// `{date: 'yyyy-MM-dd', steps: int?, activeKcal: int?, basalKcal: int?,
  /// weightKg: double?, eatenKcal: int?}`. `weightKg` is the day's latest
  /// reading, not a sum; `eatenKcal` is summed dietary energy.
  ///
  /// `null` means Steady got no samples of that type that day, which is
  /// *not* the same as "nothing was recorded": HealthKit never tells an app
  /// whether read access was granted, so a type the user didn't allow also
  /// reads as `null` on every day. For weight and dietary energy it also
  /// covers a permission sheet that hasn't been shown yet (people who
  /// connected Health before those types were read). So a `null` must
  /// never be shown as a fact about the day, like "no reading today",
  /// unless the same type has a value elsewhere in the range, which shows
  /// access was granted.
  static const dailyTotalsMethod = 'dailyTotals';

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

  /// The `FlutterError` code for `saveWeight` when writing body mass isn't
  /// allowed.
  static const writeDeniedCode = 'writeDenied';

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
/// row format in `daily_metrics_data`: six flat fields don't need codegen.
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
          caloriesEaten: _count(row, 'eatenKcal'),
        )
      else
        throw FormatException('Expected each day to be a map', row),
  ];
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
