import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_presentation/src/food_entries.dart';
import 'package:food_log_presentation/src/food_format.dart';
import 'package:food_log_presentation/src/food_log_copy.dart';
import 'package:food_log_presentation/src/food_macros.dart';
import 'package:food_log_presentation/src/providers.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// Today's "Food today" card (issue #202): the food logged in Steady on
/// [day], read back from Apple Health, grouped by meal (the items saved
/// together) with each meal's time and how it was logged. Tapping an item
/// opens it ([onEntrySelected]).
///
/// Two forms, from onboarding screen 2's answer (the app passes
/// [compact]): the **full** card for "I'm just starting", another Health
/// app or no answer, which says what logging is when nothing's logged
/// yet; and the **compact** one for Cal AI, which adds "Already in Cal AI?
/// No need to log it here too." and shows only the meals logged here.
///
/// [onLogFood] adds the card's "Log food" button; `null` for none (once
/// logging opens from the + beside the tab bar, #229). With no button,
/// nothing logged and the compact form, the card sizes to nothing.
///
/// [macrosEaten] is the day's protein, carbs and fat from Apple Health,
/// Steady's own and other apps' (#232), which the app reads with the
/// calories tile's Health totals: shown under the title as labelled chips,
/// in both forms, whenever the day has any. So a Cal AI day with macros in
/// Health shows the compact card with them even before anything is logged
/// here.
///
/// Renders nothing where food logging isn't bound (the Mac). The calories
/// tile above already counts these entries (#199). Never a target, a
/// "remaining" or a comparison.
class FoodTodayCard extends ConsumerWidget {
  /// Creates the card for [day].
  const FoodTodayCard({
    required this.day,
    required this.onEntrySelected,
    this.onLogFood,
    this.compact = false,
    this.macrosEaten,
    super.key,
  });

  /// The day shown: today.
  final DateTime day;

  /// Whether this is the compact (Cal AI) form.
  final bool compact;

  /// Opens Log food, or `null` for no button.
  final VoidCallback? onLogFood;

  /// Opens one entry, by its id.
  final ValueChanged<String> onEntrySelected;

  /// The day's macros eaten, from Apple Health (every source), or `null`
  /// while unknown.
  final FoodMacroTotals? macrosEaten;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(foodLogSupportAvailableProvider)) {
      return const SizedBox.shrink();
    }
    final entries = ref.watch(foodEntriesForDayProvider(foodDay(day)));
    final meals = foodMealsOf(entries.value ?? const []);
    final macros = switch (macrosEaten) {
      final totals? when !foodMacrosAreEmpty(totals) => totals,
      _ => null,
    };
    if (compact &&
        onLogFood == null &&
        meals.isEmpty &&
        macros == null &&
        !entries.isLoading &&
        !entries.hasError) {
      return const SizedBox.shrink();
    }

    final logFood = onLogFood;
    return GlassCard(
      key: const Key('foodTodayCard'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          if (!compact ||
              meals.isNotEmpty ||
              macros != null ||
              entries.hasError)
            Semantics(
              header: true,
              child: const Text(
                FoodLogCopy.foodToday,
                style: SteadyType.cardTitle,
              ),
            ),
          if (macros != null)
            FoodMacroChips(
              key: const Key('foodTodayMacros'),
              totals: macros,
              semanticsPrefix: FoodLogCopy.eatenToday,
            ),
          SteadyLoading(
            loading: entries.isLoading,
            label: FoodLogCopy.loadingToday,
            skeleton: compact ? null : const _MealsSkeleton(),
            child: switch (entries) {
              AsyncError() when !entries.hasValue => const Text(
                FoodLogCopy.cantReadToday,
                key: Key('foodTodayError'),
                style: SteadyType.body,
              ),
              _ when !entries.hasValue => null,
              _ when meals.isEmpty =>
                compact
                    ? const SizedBox.shrink()
                    : Text(
                        onLogFood == null
                            ? FoodLogCopy.nothingYetPlus
                            : FoodLogCopy.nothingYet,
                        key: const Key('foodTodayEmpty'),
                        style: SteadyType.body,
                      ),
              _ => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 14,
                children: [
                  for (final meal in meals)
                    _MealRows(meal: meal, onEntrySelected: onEntrySelected),
                ],
              ),
            },
          ),
          if (logFood != null)
            SizedBox(
              height: 48,
              child: compact && meals.isEmpty
                  ? OutlineButton(
                      key: const Key('foodTodayLogFood'),
                      onPressed: logFood,
                      leading: const Icon(LucideIcons.utensils),
                      trailing: const Icon(LucideIcons.chevronRight),
                      child: const Text(FoodLogCopy.logFood),
                    )
                  : OutlineButton(
                      key: const Key('foodTodayLogFood'),
                      onPressed: logFood,
                      leading: const Icon(LucideIcons.utensils),
                      child: const Center(child: Text(FoodLogCopy.logFood)),
                    ),
            ),
          if (compact)
            const Text(
              FoodLogCopy.alreadyInCalAi,
              key: Key('foodTodayCalAiNote'),
              style: _caption,
            ),
        ],
      ),
    );
  }
}

/// One meal: its time and how it was logged, then its items.
class _MealRows extends StatelessWidget {
  const _MealRows({required this.meal, required this.onEntrySelected});

  final FoodMeal meal;
  final ValueChanged<String> onEntrySelected;

  @override
  Widget build(BuildContext context) {
    final how = meal.items.any((item) => item.estimated)
        ? FoodLogCopy.described
        : FoodLogCopy.byHand;
    return Column(
      key: Key('foodTodayMeal-${meal.mealId}'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('${foodTimeLabel(meal.at)} · $how', style: _caption),
        for (final item in meal.items) _EntryRow(item, onEntrySelected),
      ],
    );
  }
}

class _EntryRow extends StatelessWidget {
  const _EntryRow(this.entry, this.onEntrySelected);

  final FoodEntry entry;
  final ValueChanged<String> onEntrySelected;

  @override
  Widget build(BuildContext context) {
    final name = entry.name ?? FoodLogCopy.unnamedFood;
    final kcal = foodKcalLabel(entry.kcal, about: entry.estimated);
    return Semantics(
      button: true,
      label: '$name, $kcal calories',
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Clickable(
          key: Key('foodTodayEntry-${entry.entryId}'),
          onPressed: () => onEntrySelected(entry.entryId),
          mouseCursor: const WidgetStatePropertyAll(SystemMouseCursors.click),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: SteadyType.body.copyWith(
                    color: SteadyColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(kcal, style: SteadyType.body),
              const SizedBox(width: 4),
              const Icon(
                LucideIcons.chevronRight,
                size: 16,
                color: SteadyColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Two meals' worth of rows while today's food is read.
class _MealsSkeleton extends StatelessWidget {
  const _MealsSkeleton();

  @override
  Widget build(BuildContext context) => const Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 10,
    children: [
      SteadySkeleton.line(widthFactor: 0.3),
      SteadySkeleton.line(widthFactor: 0.84),
      SteadySkeleton.line(widthFactor: 0.6),
    ],
  );
}

const _caption = TextStyle(
  fontFamilyFallback: SteadyType.fontFamilyFallback,
  fontSize: 13,
  color: SteadyColors.textMuted,
);
