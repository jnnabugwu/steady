import 'dart:async';

import 'package:analytics/analytics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_presentation/src/food_format.dart';
import 'package:food_log_presentation/src/food_log_copy.dart';
import 'package:food_log_presentation/src/food_log_flow.dart';
import 'package:food_log_presentation/src/meals.dart';
import 'package:food_log_presentation/src/providers.dart';
import 'package:food_log_presentation/src/saved_foods.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// The + sheet's "Saved and recent" section (#237), after Add by hand: an
/// amount picker (½, 1, 1½, 2) and the saved foods, then the recent ones.
/// One tap on a food writes that much of it to Apple Health straight away
/// (`QuickLogController`), then [onLogged] (the app closes the sheet and
/// shows the undo banner). No second review: its numbers were confirmed
/// when it was first logged.
///
/// Recent foods that match a saved one (same name and amount) are left
/// out. Renders nothing where food logging isn't bound, or when there's
/// nothing saved or recent yet: the review screen's Save switch is where
/// saved foods start.
///
/// With a [query] (Search foods, #285), only the foods whose names match it
/// show ([foodNameMatches], on the phone), without Edit, and nothing at
/// all when none match.
///
/// Callbacks only (CLAUDE.md §5): [onEditRequested] opens the saved foods
/// screen, [onHealthWriteRequested] asks Health for write access the first
/// time, and [onOpenSettings] opens Settings when Steady may not write.
class SavedFoodsSection extends ConsumerStatefulWidget {
  /// Creates the section.
  const SavedFoodsSection({
    required this.onLogged,
    required this.onEditRequested,
    required this.onHealthWriteRequested,
    required this.onOpenSettings,
    this.query,
    this.compact = false,
    super.key,
  });

  /// The + sheet's grouped form (#310): a header with the portion as one
  /// pill that cycles, and the foods as one row of chips that scrolls
  /// sideways, instead of a picker and a list.
  final bool compact;

  /// Only the foods matching this, or `null` for all.
  final String? query;

  /// Called once a food is in Apple Health, with what was logged.
  final ValueChanged<QuickLogged> onLogged;

  /// Opens the saved foods screen.
  final VoidCallback onEditRequested;

  /// Apple Health's write permission, asked the first time.
  final FoodWriteAccessRequest onHealthWriteRequested;

  /// Opens the Settings app.
  final VoidCallback onOpenSettings;

  /// The most the list grows before it scrolls, so the sheet's other rows
  /// stay on screen.
  static const double maxListHeight = 232;

  @override
  ConsumerState<SavedFoodsSection> createState() => _SavedFoodsSectionState();
}

class _SavedFoodsSectionState extends ConsumerState<SavedFoodsSection> {
  FoodPortion _portion = FoodPortion.one;

  QuickLogController get _controller =>
      ref.read(quickLogControllerProvider.notifier);

  Future<void> _log(Future<QuickLogged?> Function() log) async {
    final logged = await log();
    if (logged != null && mounted) widget.onLogged(logged);
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(foodLogSupportAvailableProvider)) {
      return const SizedBox.shrink();
    }
    final saved = ref.watch(savedFoodsProvider);
    final recentRead = ref.watch(recentFoodsProvider);
    final mealsRead = ref.watch(mealsProvider);
    final recentMealsRead = ref.watch(recentMealsProvider);
    final logging = ref.watch(quickLogControllerProvider);

    final query = widget.query;
    bool matches(String? name) => query == null || foodNameMatches(name, query);
    final allSaved = saved.value ?? const <SavedFood>[];
    final savedKeys = {
      for (final f in allSaved) foodMatchKey(f.name, f.amount),
    };
    final savedFoods = [
      for (final f in allSaved)
        if (matches(f.name)) f,
    ];
    final recentFoods = [
      for (final f in recentRead.value ?? const <RecentFood>[])
        if (!savedKeys.contains(f.key) && matches(f.name)) f,
    ];
    // My meals (#369): the saved meals, then recent meals whose definition
    // is gone (one still saved shows once, as the saved meal).
    final allMeals = mealsRead.value ?? const <Meal>[];
    final mealIds = {for (final m in allMeals) m.id};
    final savedMeals = [
      for (final m in allMeals)
        if (matches(m.name)) m,
    ];
    final recentMeals = [
      for (final m in recentMealsRead.value ?? const <RecentMeal>[])
        if (!mealIds.contains(m.templateId) && matches(m.name)) m,
    ];
    final firstRead =
        (saved.isLoading && !saved.hasValue) ||
        (recentRead.isLoading && !recentRead.hasValue);
    final failed = saved.hasError || recentRead.hasError;
    final nothing =
        savedFoods.isEmpty &&
        recentFoods.isEmpty &&
        savedMeals.isEmpty &&
        recentMeals.isEmpty;
    if (!firstRead && !failed && nothing) {
      return const SizedBox.shrink();
    }
    // Searching: say nothing about a list the person isn't looking at.
    if (query != null && failed && nothing) {
      return const SizedBox.shrink();
    }
    final busy = logging.isLoading;

    final rows = <Widget>[
      if (savedMeals.isNotEmpty || recentMeals.isNotEmpty)
        _subheading(FoodLogCopy.myMeals),
      for (final meal in savedMeals)
        _FoodRow(
          key: Key('savedMeal-${meal.id}'),
          food: foodPortionOf(meal.total, _portion),
          detail: FoodLogCopy.mealDetail(meal.items.length),
          isMeal: true,
          enabled: !busy,
          onPressed: () => unawaited(
            _log(
              () => _controller.logMeal(
                meal,
                _portion,
                askWrite: widget.onHealthWriteRequested,
              ),
            ),
          ),
        ),
      for (final meal in recentMeals)
        _FoodRow(
          key: Key('recentMeal-${meal.templateId}'),
          food: foodPortionOf(
            combinedFoodDraft(meal.items, name: meal.name),
            _portion,
          ),
          detail: FoodLogCopy.mealDetail(meal.items.length),
          isMeal: true,
          enabled: !busy,
          onPressed: () => unawaited(
            _log(
              () => _controller.logRecentMeal(
                meal,
                _portion,
                askWrite: widget.onHealthWriteRequested,
              ),
            ),
          ),
        ),
      if (savedFoods.isNotEmpty) _subheading(FoodLogCopy.saved),
      for (final food in savedFoods)
        _FoodRow(
          key: Key('savedFood-${food.id}'),
          food: foodPortionOf(food.toDraft(), _portion),
          enabled: !busy,
          onPressed: () => unawaited(
            _log(
              () => _controller.logSavedFood(
                food,
                _portion,
                askWrite: widget.onHealthWriteRequested,
              ),
            ),
          ),
        ),
      if (recentFoods.isNotEmpty) _subheading(FoodLogCopy.recent),
      for (final (i, food) in recentFoods.indexed)
        _FoodRow(
          key: Key('recentFood-$i'),
          food: foodPortionOf(food.toDraft(), _portion),
          enabled: !busy,
          onPressed: () => unawaited(
            _log(
              () => _controller.logRecentFood(
                food,
                _portion,
                askWrite: widget.onHealthWriteRequested,
              ),
            ),
          ),
        ),
      if (failed)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
            saved.hasError
                ? FoodLogCopy.savedFoodsFailed
                : FoodLogCopy.healthFailed,
            key: const Key('savedFoodsReadFailed'),
            style: _caption(context),
          ),
        ),
    ];

    return Column(
      key: const Key('savedFoodsSection'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.compact) ...[
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      FoodLogCopy.again,
                      style: context.steadyType.body.copyWith(
                        fontSize: 17,
                        height: 1.3,
                        fontWeight: FontWeight.w600,
                        color: context.steadyColors.textPrimary,
                      ),
                    ),
                  ),
                ),
                if ((savedFoods.isNotEmpty || savedMeals.isNotEmpty) &&
                    query == null)
                  SteadyLink(
                    FoodLogCopy.editSaved,
                    key: const Key('savedFoodsEdit'),
                    onPressed: busy ? null : widget.onEditRequested,
                  ),
                const SizedBox(width: 12),
                PortionPill(
                  portion: _portion,
                  enabled: !busy,
                  onChanged: (portion) => setState(() => _portion = portion),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          SteadyLoading(
            loading: firstRead || busy,
            label: busy ? FoodLogCopy.loggingLabel : FoodLogCopy.savedAndRecent,
            skeleton: const _ChipsSkeleton(),
            child: firstRead
                ? null
                : SingleChildScrollView(
                    key: const Key('savedFoodsChips'),
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      spacing: 8,
                      children: [
                        for (final meal in savedMeals)
                          _FoodChip(
                            key: Key('savedMeal-${meal.id}'),
                            food: foodPortionOf(meal.total, _portion),
                            isMeal: true,
                            enabled: !busy,
                            onPressed: () => unawaited(
                              _log(
                                () => _controller.logMeal(
                                  meal,
                                  _portion,
                                  askWrite: widget.onHealthWriteRequested,
                                  from: MealLogFrom.chip,
                                ),
                              ),
                            ),
                          ),
                        for (final meal in recentMeals)
                          _FoodChip(
                            key: Key('recentMeal-${meal.templateId}'),
                            food: foodPortionOf(
                              combinedFoodDraft(meal.items, name: meal.name),
                              _portion,
                            ),
                            isMeal: true,
                            enabled: !busy,
                            onPressed: () => unawaited(
                              _log(
                                () => _controller.logRecentMeal(
                                  meal,
                                  _portion,
                                  askWrite: widget.onHealthWriteRequested,
                                  from: MealLogFrom.chip,
                                ),
                              ),
                            ),
                          ),
                        for (final food in savedFoods)
                          _FoodChip(
                            key: Key('savedFood-${food.id}'),
                            food: foodPortionOf(food.toDraft(), _portion),
                            enabled: !busy,
                            onPressed: () => unawaited(
                              _log(
                                () => _controller.logSavedFood(
                                  food,
                                  _portion,
                                  askWrite: widget.onHealthWriteRequested,
                                ),
                              ),
                            ),
                          ),
                        for (final (i, food) in recentFoods.indexed)
                          _FoodChip(
                            key: Key('recentFood-$i'),
                            food: foodPortionOf(food.toDraft(), _portion),
                            enabled: !busy,
                            onPressed: () => unawaited(
                              _log(
                                () => _controller.logRecentFood(
                                  food,
                                  _portion,
                                  askWrite: widget.onHealthWriteRequested,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
          ),
          if (failed)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
              child: Text(
                saved.hasError
                    ? FoodLogCopy.savedFoodsFailed
                    : FoodLogCopy.healthFailed,
                key: const Key('savedFoodsReadFailed'),
                style: _caption(context),
              ),
            ),
        ] else ...[
          const Padding(
            padding: EdgeInsets.fromLTRB(0, 6, 8, 6),
            child: Divider(),
          ),
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    FoodLogCopy.savedAndRecent,
                    style: context.steadyType.body.copyWith(
                      color: context.steadyColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              if ((savedFoods.isNotEmpty || savedMeals.isNotEmpty) &&
                  query == null)
                GhostButton(
                  key: const Key('savedFoodsEdit'),
                  onPressed: busy ? null : widget.onEditRequested,
                  child: const Text(FoodLogCopy.editSaved),
                ),
            ],
          ),
          const SizedBox(height: 6),
          _PortionPicker(
            portion: _portion,
            enabled: !busy,
            onChanged: (portion) => setState(() => _portion = portion),
          ),
          const SizedBox(height: 4),
          SteadyLoading(
            loading: firstRead || busy,
            label: busy ? FoodLogCopy.loggingLabel : FoodLogCopy.savedAndRecent,
            skeleton: const _RowsSkeleton(),
            child: firstRead
                ? null
                : ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxHeight: SavedFoodsSection.maxListHeight,
                    ),
                    child: ListView(
                      shrinkWrap: true,
                      padding: EdgeInsets.zero,
                      children: rows,
                    ),
                  ),
          ),
        ],
        if (logging case AsyncError(:final error)) ...[
          const SizedBox(height: 6),
          Text(
            FoodLogCopy.saveProblem(error),
            key: const Key('savedFoodsLogProblem'),
            style: context.steadyType.body.copyWith(
              color: context.steadyColors.textPrimary,
            ),
          ),
          if (error is FoodLogWriteDeniedFailure)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: OutlineButton(
                key: const Key('savedFoodsOpenSettings'),
                onPressed: widget.onOpenSettings,
                child: const Text(FoodLogCopy.openSettings),
              ),
            ),
        ],
      ],
    );
  }

  Widget _subheading(String text) => Padding(
    padding: const EdgeInsets.only(top: 8, bottom: 2),
    child: Text(text.toUpperCase(), style: context.steadyType.eyebrow),
  );

  static TextStyle _caption(BuildContext context) => TextStyle(
    fontFamilyFallback: SteadyType.fontFamilyFallback,
    fontSize: 13,
    color: context.steadyColors.textMuted,
  );
}

/// One saved or recent food at the picked amount: its name, then how much
/// and its calories. A tap logs it.
class _FoodRow extends StatelessWidget {
  const _FoodRow({
    required this.food,
    required this.enabled,
    required this.onPressed,
    this.detail,
    this.isMeal = false,
    super.key,
  });

  /// Replaces the amount in the second line (a meal's item count).
  final String? detail;

  /// A saved meal: a stack icon in front of its name.
  final bool isMeal;

  /// The food at the picked amount: what a tap writes.
  final FoodItemDraft food;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final name = food.name ?? FoodLogCopy.unnamedFood;
    final kcal = '${foodKcalLabel(food.kcal, about: food.estimated)} cal';
    final lead = detail ?? food.amount;
    final detailText = lead == null ? kcal : '$lead · $kcal';
    return Semantics(
      button: true,
      enabled: enabled,
      label: 'Log $name, $detailText',
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Clickable(
          enabled: enabled,
          onPressed: onPressed,
          mouseCursor: const WidgetStatePropertyAll(SystemMouseCursors.click),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(0, 6, 8, 6),
            child: Row(
              spacing: 12,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.steadyType.body.copyWith(
                          color: context.steadyColors.textPrimary,
                        ),
                      ),
                      Text(
                        detailText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.steadyType.body,
                      ),
                    ],
                  ),
                ),
                Icon(
                  isMeal ? LucideIcons.layers : LucideIcons.plus,
                  size: 18,
                  color: context.steadyColors.textSecondary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// ½, 1, 1½, 2: how much a tap logs. Quiet pills, the picked one in teal.
class _PortionPicker extends StatelessWidget {
  const _PortionPicker({
    required this.portion,
    required this.enabled,
    required this.onChanged,
  });

  final FoodPortion portion;
  final bool enabled;
  final ValueChanged<FoodPortion> onChanged;

  @override
  Widget build(BuildContext context) => Semantics(
    label: FoodLogCopy.portionLabel,
    container: true,
    child: Row(
      spacing: 8,
      children: [
        for (final option in FoodPortion.values)
          Semantics(
            button: true,
            selected: option == portion,
            label: option.factor > 1
                ? '${option.label} portions'
                : '${option.label} portion',
            excludeSemantics: true,
            child: Clickable(
              key: Key('foodPortion-${option.name}'),
              enabled: enabled,
              onPressed: () => onChanged(option),
              mouseCursor: const WidgetStatePropertyAll(
                SystemMouseCursors.click,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 48, minHeight: 36),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: option == portion
                        ? context.steadyColors.coachCardFill
                        : context.steadyColors.glassControlFill,
                    borderRadius: BorderRadius.circular(SteadyRadii.pill),
                    border: Border.all(
                      color: option == portion
                          ? context.steadyColors.accentTeal
                          : context.steadyColors.glassControlBorder,
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    child: Center(
                      widthFactor: 1,
                      child: Text(
                        option == FoodPortion.one ? '1×' : '${option.label}×',
                        style: context.steadyType.body.copyWith(
                          color: option == portion
                              ? context.steadyColors.textPrimary
                              : context.steadyColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

/// One saved or recent food as a chip in the + sheet's compact row (#310):
/// its name, its calories at the picked amount and a plus. A tap logs it.
class _FoodChip extends StatelessWidget {
  const _FoodChip({
    required this.food,
    required this.enabled,
    required this.onPressed,
    this.isMeal = false,
    super.key,
  });

  /// A saved meal: a small stack icon in front of its name.
  final bool isMeal;

  final FoodItemDraft food;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final name = food.name ?? FoodLogCopy.unnamedFood;
    final kcal = foodKcalLabel(food.kcal, about: food.estimated);
    final detail = food.amount == null
        ? '$kcal cal'
        : '${food.amount} · $kcal cal';
    return Semantics(
      button: true,
      enabled: enabled,
      label: 'Log $name, $detail',
      excludeSemantics: true,
      child: Clickable(
        enabled: enabled,
        onPressed: onPressed,
        mouseCursor: const WidgetStatePropertyAll(SystemMouseCursors.click),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44, maxWidth: 240),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: context.steadyColors.glassControlFill,
              borderRadius: BorderRadius.circular(SteadyRadii.pill),
              border: Border.all(
                color: context.steadyColors.glassControlBorder,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 12, 0),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 8,
                children: [
                  if (isMeal)
                    Icon(
                      LucideIcons.layers,
                      size: 16,
                      color: context.steadyColors.textSecondary,
                    ),
                  Flexible(
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.steadyType.body.copyWith(
                        color: context.steadyColors.textPrimary,
                      ),
                    ),
                  ),
                  Text(kcal, style: context.steadyType.body),
                  Icon(
                    LucideIcons.plus,
                    size: 16,
                    color: context.steadyColors.accentTeal,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The portion as one pill ("1×") that goes to the next one on a tap:
/// ½, 1, 1½, 2, then ½ again.
class PortionPill extends StatelessWidget {
  /// Creates the pill.
  const PortionPill({
    required this.portion,
    required this.enabled,
    required this.onChanged,
    super.key,
  });

  /// The picked portion.
  final FoodPortion portion;

  /// Whether a tap does anything.
  final bool enabled;

  /// Called with the next portion on a tap.
  final ValueChanged<FoodPortion> onChanged;

  @override
  Widget build(BuildContext context) {
    const all = FoodPortion.values;
    final next = all[(portion.index + 1) % all.length];
    final text = '${portion.label}×';
    return Semantics(
      button: true,
      label: '${FoodLogCopy.portionLabel}: $text. Tap for ${next.label}×',
      excludeSemantics: true,
      child: Clickable(
        key: const Key('foodPortionCycle'),
        enabled: enabled,
        onPressed: () => onChanged(next),
        mouseCursor: const WidgetStatePropertyAll(SystemMouseCursors.click),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 56, minHeight: 44),
          child: Center(
            widthFactor: 1,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: context.steadyColors.coachCardFill,
                borderRadius: BorderRadius.circular(SteadyRadii.pill),
                border: Border.all(color: context.steadyColors.accentTeal),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 4,
                  children: [
                    Text(
                      text,
                      style: context.steadyType.body.copyWith(
                        color: context.steadyColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Icon(
                      LucideIcons.chevronDown,
                      size: 14,
                      color: context.steadyColors.accentTeal,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The chips' placeholder while the first read runs: two pills.
class _ChipsSkeleton extends StatelessWidget {
  const _ChipsSkeleton();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(vertical: 8),
    child: Row(
      spacing: 6,
      children: [
        Expanded(child: SteadySkeleton.line()),
        Expanded(child: SteadySkeleton.line(widthFactor: 0.8)),
      ],
    ),
  );
}

/// The list's rows while it's first read: a name over a line, twice.
class _RowsSkeleton extends StatelessWidget {
  const _RowsSkeleton();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Column(
      spacing: 14,
      children: [
        for (final width in const [0.55, 0.4])
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 6,
            children: [
              SteadySkeleton.line(widthFactor: width),
              const SteadySkeleton.line(widthFactor: 0.3),
            ],
          ),
      ],
    ),
  );
}
