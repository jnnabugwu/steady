import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_presentation/src/food_entries.dart';
import 'package:food_log_presentation/src/food_format.dart';
import 'package:food_log_presentation/src/food_log_copy.dart';
import 'package:food_log_presentation/src/food_log_module.dart';
import 'package:food_log_presentation/src/food_macros.dart';
import 'package:food_log_presentation/src/pending_meals.dart';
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
/// yet; and the **compact** one for Cal AI, which shows only the meals
/// logged here.
///
/// [onLogFood] adds the card's "Log food" button; `null` for none (once
/// logging opens from the + beside the tab bar, #229). With no button,
/// nothing logged and the compact form, the card sizes to nothing.
///
/// **Meals waiting for their estimate** (#231, [pendingMealsProvider]) are
/// rows here too, in time order with the saved ones: estimating (the
/// progress bar over a skeleton), ready ("About 640 · not counted until you
/// check it", and Review: [onReviewRequested]), nothing found, or failed
/// (why, then Try again, Add by hand and Discard). They count nowhere until
/// reviewed: the tiles, the cairn and the coach read Apple Health only.
///
/// **Charles thinks beside one of them** (#519, [ThinkingCharles]): the first
/// still being estimated. Once none is, he's calm beside the first, whether
/// its estimate came or not: he never celebrates food, and he's never sad.
///
/// [macrosEaten] is the day's protein, carbs and fat from Apple Health,
/// Steady's own and other apps' (#232), which the app reads with the
/// calories tile's Health totals: shown under the title as labelled chips,
/// in both forms, whenever the day has any. So a Cal AI day with macros in
/// Health shows the compact card with them even before anything is logged
/// here.
///
/// Renders nothing where food logging isn't bound (the Mac). The calories
/// tile above already counts the saved entries (#199). Never a target, a
/// "remaining" or a comparison.
class FoodTodayCard extends ConsumerWidget {
  /// Creates the card for [day].
  const FoodTodayCard({
    required this.day,
    required this.onEntrySelected,
    required this.onReviewRequested,
    required this.onAddByHandRequested,
    this.onUnlockRequested,
    this.onLogFood,
    this.compact = false,
    this.photosAvailable = false,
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

  /// Opens a ready meal's review, by the meal's id.
  final ValueChanged<String> onReviewRequested;

  /// Opens Add by hand in place of a waiting meal, by the meal's id (the
  /// meal is discarded once the food is saved).
  final ValueChanged<String> onAddByHandRequested;

  /// Before Try again on a meal refused as unavailable (the failure: no
  /// consent, no subscription): the paywall, then consent. `true` to send
  /// it again. `null` sends it again at once.
  final Future<bool> Function(FoodEstimateUnavailableFailure failure)?
  onUnlockRequested;

  /// Whether Snap a photo exists in this build (#230), for the limit copy.
  final bool photosAvailable;

  /// The day's macros eaten, from Apple Health (every source), or `null`
  /// while unknown.
  final FoodMacroTotals? macrosEaten;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shows = foodTodayCardShows(
      ref,
      day: day,
      compact: compact,
      hasLogFood: onLogFood != null,
      macrosEaten: macrosEaten,
    );
    if (!shows) return const SizedBox.shrink();
    final entries = ref.watch(foodEntriesForDayProvider(foodDay(day)));
    final meals = foodMealsOf(entries.value ?? const []);
    final waiting = ref.watch(pendingMealsProvider);
    // Every meal still waiting shows, one from before midnight too (with its
    // day): it's never counted, and Today is the one place to review it.
    final pending = waiting.value ?? const [];
    final cantReadWaiting = waiting.hasError && !waiting.hasValue;
    final rows = _rowsOf(meals, pending);
    final waitingRows = [for (final row in rows) ?row.pending];
    final withCharles =
        waitingRows
            .where((m) => m.status == PendingMealStatus.estimating)
            .firstOrNull ??
        waitingRows.firstOrNull;
    final macros = switch (macrosEaten) {
      final totals? when !foodMacrosAreEmpty(totals) => totals,
      _ => null,
    };

    final logFood = onLogFood;
    return GlassCard(
      key: const Key('foodTodayCard'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          if (!compact ||
              rows.isNotEmpty ||
              macros != null ||
              entries.hasError ||
              cantReadWaiting)
            Semantics(
              header: true,
              child: Text(
                FoodLogCopy.foodToday,
                style: context.steadyType.cardTitle,
              ),
            ),
          if (macros != null)
            FoodMacroLine(
              key: const Key('foodTodayMacros'),
              totals: macros,
              semanticsPrefix: FoodLogCopy.eatenToday,
            ),
          SteadyLoading(
            loading: entries.isLoading,
            label: FoodLogCopy.loadingToday,
            skeleton: compact ? null : const _MealsSkeleton(),
            child: switch (entries) {
              AsyncError() when !entries.hasValue && pending.isEmpty => Text(
                FoodLogCopy.cantReadToday,
                key: const Key('foodTodayError'),
                style: context.steadyType.body,
              ),
              _ when !entries.hasValue && pending.isEmpty => null,
              _ when rows.isEmpty =>
                compact
                    ? const SizedBox.shrink()
                    : Text(
                        onLogFood == null
                            ? FoodLogCopy.nothingYetPlus
                            : FoodLogCopy.nothingYet,
                        key: const Key('foodTodayEmpty'),
                        style: context.steadyType.body,
                      ),
              _ => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 14,
                children: [
                  if (entries.hasError && !entries.hasValue)
                    Text(
                      FoodLogCopy.cantReadToday,
                      key: const Key('foodTodayError'),
                      style: context.steadyType.body,
                    ),
                  for (final row in rows)
                    switch (row) {
                      (meal: final meal?, pending: null) => _MealRows(
                        meal: meal,
                        onEntrySelected: onEntrySelected,
                      ),
                      (meal: _, pending: final pending?) => _PendingMealRow(
                        meal: pending,
                        charles: pending.id == withCharles?.id,
                        day: day,
                        photosAvailable: photosAvailable,
                        onReviewRequested: onReviewRequested,
                        onAddByHandRequested: onAddByHandRequested,
                        onUnlockRequested: onUnlockRequested,
                      ),
                      _ => const SizedBox.shrink(),
                    },
                ],
              ),
            },
          ),
          if (cantReadWaiting)
            Text(
              FoodLogCopy.cantReadWaiting,
              key: const Key('foodTodayPendingError'),
              style: context.steadyType.body,
            ),
          if (logFood != null)
            SizedBox(
              height: 48,
              child: compact && rows.isEmpty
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
        ],
      ),
    );
  }
}

/// Saved meals and waiting ones, in the order they were eaten (a waiting
/// meal's time is when it was taken or described).
/// Whether [FoodTodayCard] shows anything for [day], with the same
/// arguments the card gets. Today's column leaves the card out when this is
/// `false`, so a hidden card takes no spacing; the card uses it too, so the
/// two never disagree.
///
/// `false` where food logging isn't bound (the Mac), and for the compact
/// (Cal AI) form with no button, nothing logged or waiting, no macros, and
/// nothing still reading or failed.
bool foodTodayCardShows(
  WidgetRef ref, {
  required DateTime day,
  required bool compact,
  required bool hasLogFood,
  required FoodMacroTotals? macrosEaten,
}) {
  if (!ref.watch(foodLogSupportAvailableProvider)) return false;
  if (!compact || hasLogFood) return true;
  final entries = ref.watch(foodEntriesForDayProvider(foodDay(day)));
  final waiting = ref.watch(pendingMealsProvider);
  final hasMacros = switch (macrosEaten) {
    final totals? => !foodMacrosAreEmpty(totals),
    null => false,
  };
  return foodMealsOf(entries.value ?? const []).isNotEmpty ||
      (waiting.value ?? const []).isNotEmpty ||
      hasMacros ||
      entries.isLoading ||
      entries.hasError ||
      (waiting.hasError && !waiting.hasValue);
}

List<({FoodMeal? meal, PendingMeal? pending})> _rowsOf(
  List<FoodMeal> meals,
  List<PendingMeal> pending,
) {
  final rows = <({DateTime at, FoodMeal? meal, PendingMeal? pending})>[
    for (final meal in meals) (at: meal.at, meal: meal, pending: null),
    for (final meal in pending)
      (at: meal.meal.createdAt, meal: null, pending: meal),
  ]..sort((a, b) => a.at.compareTo(b.at));
  return [for (final row in rows) (meal: row.meal, pending: row.pending)];
}

/// One meal waiting for its estimate, or for its review (#231).
class _PendingMealRow extends ConsumerWidget {
  const _PendingMealRow({
    required this.meal,
    required this.charles,
    required this.day,
    required this.photosAvailable,
    required this.onReviewRequested,
    required this.onAddByHandRequested,
    required this.onUnlockRequested,
  });

  final PendingMeal meal;

  /// Whether Charles is beside this one.
  final bool charles;

  /// The card's day: a meal from another day says which.
  final DateTime day;
  final bool photosAvailable;
  final ValueChanged<String> onReviewRequested;
  final ValueChanged<String> onAddByHandRequested;
  final Future<bool> Function(FoodEstimateUnavailableFailure failure)?
  onUnlockRequested;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final at = meal.meal.createdAt;
    // From before midnight: which day, since the card is today's.
    final when = foodDay(at) == foodDay(day)
        ? foodTimeLabel(at)
        : foodDayTimeLabel(at, now: day);
    final pending = ref.read(pendingMealsProvider.notifier);
    final id = meal.id;
    final addByHand = OutlineButton(
      key: Key('foodTodayPendingByHand-$id'),
      onPressed: () => onAddByHandRequested(id),
      child: const Text(FoodLogCopy.addByHand),
    );
    final discard = GhostButton(
      key: Key('foodTodayPendingDiscard-$id'),
      onPressed: () => unawaited(pending.discardPendingMeal(id)),
      child: const Text(FoodLogCopy.discard),
    );

    Future<void> retry() async {
      if (meal.failure case final FoodEstimateUnavailableFailure failure) {
        final unlock = onUnlockRequested;
        if (unlock != null && !await unlock(failure)) return;
      }
      await pending.retryMealEstimate(id);
    }

    final body = switch (meal.status) {
      PendingMealStatus.estimating => [
        const SteadyLoading(
          loading: true,
          label: FoodLogCopy.estimatingRowLabel,
          stages: foodEstimateStages,
          stage: 1,
          skeleton: _PendingSkeleton(),
        ),
      ],
      PendingMealStatus.ready => [
        Text(
          foodItemsSummary(meal.meal.estimate!.items),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: context.steadyType.body.copyWith(
            color: context.steadyColors.textPrimary,
          ),
        ),
        Text(
          FoodLogCopy.readyRow(meal.meal.estimate!.totalKcal),
          key: Key('foodTodayPendingReady-$id'),
          style: _caption(context),
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: PrimaryButton(
            key: Key('foodTodayPendingReview-$id'),
            onPressed: () => onReviewRequested(id),
            child: const Text(FoodLogCopy.reviewEstimate),
          ),
        ),
      ],
      PendingMealStatus.nothingFound => [
        Text(FoodLogCopy.nothingFoundRow, style: context.steadyType.body),
        Wrap(spacing: 10, runSpacing: 10, children: [addByHand, discard]),
      ],
      PendingMealStatus.failed => [
        Text(
          FoodLogCopy.pendingProblem(
            meal.failure!,
            photosAvailable: photosAvailable,
          ),
          key: Key('foodTodayPendingProblem-$id'),
          style: context.steadyType.body,
        ),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            if (meal.failure is! FoodEstimateBadRequestFailure)
              PrimaryButton(
                key: Key('foodTodayPendingRetry-$id'),
                onPressed: () => unawaited(retry()),
                child: const Text(FoodLogCopy.tryAgain),
              ),
            addByHand,
            discard,
          ],
        ),
      ],
    };
    final row = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        Text(when, style: _caption(context)),
        ...body,
      ],
    );
    return Row(
      key: Key('foodTodayPending-$id'),
      children: [
        if (charles) ...[
          ThinkingCharles(
            key: Key('foodTodayCharles-$id'),
            thinking: meal.status == PendingMealStatus.estimating,
          ),
          SizedBox(
            width:
                ThinkingCharles.bubbleOverhang(ThinkingCharles.defaultSize) + 8,
          ),
        ],
        Expanded(child: row),
      ],
    );
  }
}

/// What a waiting meal's row will become: a name and its calories.
class _PendingSkeleton extends StatelessWidget {
  const _PendingSkeleton();

  @override
  Widget build(BuildContext context) => const Row(
    children: [
      Expanded(child: SteadySkeleton.line(widthFactor: 0.7)),
      SizedBox(width: 24),
      SteadySkeleton.box(width: 56, height: 14),
    ],
  );
}

/// One meal: its time and how it was logged, then its items.
class _MealRows extends StatelessWidget {
  const _MealRows({required this.meal, required this.onEntrySelected});

  final FoodMeal meal;
  final ValueChanged<String> onEntrySelected;

  @override
  Widget build(BuildContext context) {
    // A meal logged from a saved meal (#369) is titled with the meal's name
    // as it was then (`SteadyMealName`), its item names underneath. Older
    // entries, and food not from a meal, keep the time and how it was logged.
    final title = [
      for (final item in meal.items)
        if (item.mealName?.trim().isNotEmpty ?? false) item.mealName!.trim(),
    ].firstOrNull;
    if (title == null) {
      return Column(
        key: Key('foodTodayMeal-${meal.mealId}'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(foodTimeLabel(meal.at), style: _caption(context)),
          for (final item in meal.items) _EntryRow(item, onEntrySelected),
        ],
      );
    }
    final total = meal.items.fold(0, (sum, item) => sum + item.kcal);
    final about = meal.items.any((item) => item.estimated);
    return Column(
      key: Key('foodTodayMeal-${meal.mealId}'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          label: '$title, ${foodKcalLabel(total, about: about)} calories',
          excludeSemantics: true,
          child: Row(
            key: Key('foodTodayMealTitle-${meal.mealId}'),
            spacing: 12,
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: context.steadyType.body.copyWith(
                    color: context.steadyColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                foodKcalLabel(total, about: about),
                style: context.steadyType.body,
              ),
            ],
          ),
        ),
        Text(
          foodTimeLabel(meal.at),
          key: Key('foodTodayMealCaption-${meal.mealId}'),
          style: _caption(context),
        ),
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
                  style: context.steadyType.body.copyWith(
                    color: context.steadyColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(kcal, style: context.steadyType.body),
              const SizedBox(width: 4),
              Icon(
                LucideIcons.chevronRight,
                size: 16,
                color: context.steadyColors.textMuted,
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

TextStyle _caption(BuildContext context) => TextStyle(
  fontFamilyFallback: SteadyType.fontFamilyFallback,
  fontSize: 13,
  color: context.steadyColors.textMuted,
);
