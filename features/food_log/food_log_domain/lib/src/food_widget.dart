import 'package:failures/failures.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

/// What the Lock Screen widget shows (#234): the day's food as Apple Health
/// has it, and nothing else. Never a target, "left", a ring or an estimate
/// that isn't saved yet.
@immutable
class FoodWidgetTotals {
  /// Creates the totals for [day] (local midnight). Macros are `null` when
  /// Health has none for the day.
  const FoodWidgetTotals({
    required this.day,
    required this.kcal,
    required this.meals,
    this.proteinGrams,
    this.carbsGrams,
    this.fatGrams,
  });

  /// The local calendar day these are for. The widget shows them only on
  /// that day, so yesterday's numbers are never shown as today's.
  final DateTime day;

  /// Calories eaten that day, every source (as Today's tile counts them).
  final int kcal;

  /// How many meals Steady saved to Health that day.
  final int meals;

  /// Protein eaten in grams, or `null`.
  final double? proteinGrams;

  /// Carbohydrates eaten in grams, or `null`.
  final double? carbsGrams;

  /// Fat eaten in grams, or `null`.
  final double? fatGrams;

  @override
  bool operator ==(Object other) =>
      other is FoodWidgetTotals &&
      other.day == day &&
      other.kcal == kcal &&
      other.meals == meals &&
      other.proteinGrams == proteinGrams &&
      other.carbsGrams == carbsGrams &&
      other.fatGrams == fatGrams;

  @override
  int get hashCode =>
      Object.hash(day, kcal, meals, proteinGrams, carbsGrams, fatGrams);
}

/// Hands today's food to the Lock Screen widget (#234). iPhone only
/// (`MethodChannelFoodWidget` in `food_log_data`, over `steady/food_widget`).
///
/// A widget runs in its own process and can't read Health while the phone
/// is locked, so the day's totals are written to a small file in the app
/// group, excluded from backup, replaced on every save and cleared by
/// [clear]. It holds one day's numbers and nothing else (no names, no
/// entries, never synced). Nothing is pushed from a server: the widget
/// changes when Steady saves, and food another app writes shows once Steady
/// is opened.
///
/// Failures: `PlatformChannelFailure`. Nothing here throws.
abstract class FoodWidget {
  /// Writes [totals] for the widget and asks iOS to redraw it.
  ResultFuture<Unit> save(FoodWidgetTotals totals);

  /// Deletes what was written and asks iOS to redraw the widget empty.
  ResultFuture<Unit> clear();
}
