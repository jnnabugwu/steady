/// Hands today's food to the Lock Screen widget (#234), iPhone only.
///
/// The widget shows what's saved in Apple Health for today: calories eaten
/// (every source, as Today's tile counts them, minus a PDF import: the widget
/// says "Apple Health"), protein, carbs and fat, and the meals Steady saved.
/// A widget can't read Health while the phone is locked, so [syncFoodWidget]
/// writes those few numbers for it, on every food save, edit and delete and
/// on launch and resume. It never writes what isn't saved (no pending
/// estimates), and with nothing for the day it clears what it wrote.
///
/// Nothing is sent anywhere: it's a file in the app group on the phone
/// (`FoodWidgetStore.swift`).
library;

import 'package:checkin_presentation/checkin_presentation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_presentation/food_log_presentation.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:metrics_presentation/metrics_presentation.dart';

/// [day]'s widget totals from Health's [totals] for it and the [meals]
/// Steady saved that day, or `null` when there's nothing to show (no
/// calories, no macros and no meals).
FoodWidgetTotals? foodWidgetTotalsFor(
  DateTime day,
  HealthDayTotals? totals, {
  required int meals,
}) {
  final kcal = totals?.caloriesEatenWith();
  final protein = totals?.proteinGrams;
  final carbs = totals?.carbsGrams;
  final fat = totals?.fatGrams;
  if (kcal == null &&
      meals == 0 &&
      protein == null &&
      carbs == null &&
      fat == null) {
    return null;
  }
  return FoodWidgetTotals(
    day: DateTime(day.year, day.month, day.day),
    kcal: kcal ?? 0,
    meals: meals,
    proteinGrams: protein,
    carbsGrams: carbs,
    fatGrams: fat,
  );
}

/// Reads today's food from Health and hands it to the widget; does nothing
/// where there is no widget ([foodWidgetProvider] unbound). A failed read or
/// write leaves what the widget has: it's a convenience, never an error to
/// show.
Future<void> syncFoodWidget(ProviderContainer container) async {
  final widget = container.read(foodWidgetProvider);
  if (widget == null) return;
  final today = container.read(checkInTodayProvider);
  try {
    final window = healthHistoryWindow(today);
    final health = await container.read(
      healthDayTotalsProvider(window.start, window.end).future,
    );
    final entries = await container.read(
      foodEntriesForDayProvider(today).future,
    );
    final totals = foodWidgetTotalsFor(
      today,
      health[DateTime(today.year, today.month, today.day)],
      meals: foodMealsOf(entries).length,
    );
    if (totals == null) {
      await widget.clear();
    } else {
      await widget.save(totals);
    }
  } on Object {
    // Health not readable (not asked, or off): keep what's there.
  }
}
