import 'package:freezed_annotation/freezed_annotation.dart';

part 'health_day_totals.freezed.dart';

/// One local calendar day's totals from Apple Health: summed steps, summed
/// active and basal energy, the day's latest weight reading, and what was
/// eaten (dietary energy in whole kilocalories; protein, carbohydrates and
/// fat in grams), each split by source: the food Steady wrote itself and
/// everything other apps wrote (#199).
///
/// Each value is `null` when Health has no samples of that type (from that
/// source) for the day. `null` is "unknown", never "zero": HealthKit doesn't
/// tell an app whether the user denied it read access, so a type the user
/// didn't allow looks exactly like a type with no data. Field names match
/// the `DailyMetric` fields of the same meaning, but these values are only
/// ever held in memory for display: they're never written to that store.
@freezed
abstract class HealthDayTotals with _$HealthDayTotals {
  /// Creates one day's totals.
  const factory HealthDayTotals({
    /// The day, at local midnight.
    required DateTime date,

    /// Summed `stepCount`.
    int? steps,

    /// Summed `activeEnergyBurned`, rounded to whole kcal.
    int? caloriesBurnedActive,

    /// Summed `basalEnergyBurned`, rounded to whole kcal.
    int? caloriesBurnedBasal,

    /// The day's most recent `bodyMass` reading, in kilograms. Not a sum,
    /// and not smoothed: see `weightTrendKg` for the trend.
    double? weightKg,

    /// Summed `dietaryEnergyConsumed` from every source but Steady, rounded
    /// to whole kcal: what another app (Cal AI, for one) logged as eaten
    /// that day (#138). Health's own total for those sources, merged the way
    /// the Health app merges them.
    int? caloriesEatenOther,

    /// Summed `dietaryEnergyConsumed` that Steady wrote itself (the food
    /// logged in Steady), rounded to whole kcal.
    int? caloriesEatenSteady,

    /// Summed `dietaryProtein` from every source but Steady, in grams.
    double? proteinGramsOther,

    /// Summed `dietaryProtein` that Steady wrote, in grams.
    double? proteinGramsSteady,

    /// Summed `dietaryCarbohydrates` from every source but Steady, in grams.
    double? carbsGramsOther,

    /// Summed `dietaryCarbohydrates` that Steady wrote, in grams.
    double? carbsGramsSteady,

    /// Summed `dietaryFatTotal` from every source but Steady, in grams.
    double? fatGramsOther,

    /// Summed `dietaryFatTotal` that Steady wrote, in grams.
    double? fatGramsSteady,
  }) = _HealthDayTotals;

  const HealthDayTotals._();

  /// Whether every value is unavailable that day: no samples, or read
  /// access not granted (HealthKit doesn't say which).
  bool get isEmpty =>
      !hasMetricValue &&
      weightKg == null &&
      proteinGramsOther == null &&
      proteinGramsSteady == null &&
      carbsGramsOther == null &&
      carbsGramsSteady == null &&
      fatGramsOther == null &&
      fatGramsSteady == null;

  /// Whether the day has steps or burned energy (the values that sit next
  /// to a `DailyMetric` row), whatever its weight.
  bool get hasActivity =>
      steps != null ||
      caloriesBurnedActive != null ||
      caloriesBurnedBasal != null;

  /// Whether the day has a value that sits next to a `DailyMetric` row:
  /// steps, burned energy or calories eaten (from any source). Weight
  /// doesn't count.
  bool get hasMetricValue =>
      hasActivity || caloriesEatenOther != null || caloriesEatenSteady != null;

  /// All of Health's dietary energy that day, Steady's and other apps', or
  /// `null` when there's none. **Not** the day's calories eaten as Steady
  /// shows them, which can include a PDF import: that's
  /// [caloriesEatenWith].
  int? get caloriesEatenInHealth =>
      _sum(caloriesEatenOther, caloriesEatenSteady)?.round();

  /// The day's protein from every source, in grams, or `null` with none.
  double? get proteinGrams => _sum(proteinGramsOther, proteinGramsSteady);

  /// The day's carbohydrates from every source, in grams, or `null`.
  double? get carbsGrams => _sum(carbsGramsOther, carbsGramsSteady);

  /// The day's fat from every source, in grams, or `null`.
  double? get fatGrams => _sum(fatGramsOther, fatGramsSteady);

  /// The day's calories eaten, given what a Cal AI PDF import stored for it
  /// ([imported], or `null` with none): the one rule Today, the history,
  /// the cairn, the Story card and the coach all use (#199).
  ///
  /// ```text
  /// calories eaten = (Health, other apps) — or, when that's empty, [imported]
  ///                + (Health, Steady's own entries)
  /// ```
  ///
  /// So a snack logged in Steady adds to a day's import instead of hiding
  /// it (the old rule, #138, let any Health value replace the import), and
  /// an import never adds to what Cal AI also wrote to Health. `null` when
  /// none of the three has a value.
  int? caloriesEatenWith({int? imported}) {
    final base = caloriesEatenOther ?? imported;
    final steady = caloriesEatenSteady;
    if (base == null && steady == null) return null;
    return (base ?? 0) + (steady ?? 0);
  }
}

double? _sum(num? a, num? b) {
  if (a == null && b == null) return null;
  return (a ?? 0).toDouble() + (b ?? 0).toDouble();
}
