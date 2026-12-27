import 'dart:async';

import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_presentation/src/code_point_limit.dart';
import 'package:food_log_presentation/src/food_format.dart';
import 'package:food_log_presentation/src/food_item_form.dart';
import 'package:food_log_presentation/src/food_log_copy.dart';
import 'package:food_log_presentation/src/food_log_flow.dart';
import 'package:food_log_presentation/src/meals.dart';
import 'package:food_log_presentation/src/saved_foods.dart';
import 'package:food_log_presentation/src/saved_foods_section.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// The saved foods and meals screen (#237, #369): "See all" in the + sheet.
/// Charles asks "What's on the menu?", then a search, **All | My meals |
/// Foods**, and every saved food and meal A to Z. Each row logs on a tap of
/// its +, at the amount pill's portion; each food can still be renamed,
/// changed or deleted, and each meal opened to edit. "Create a meal" is
/// pinned at the bottom. Also opened from Settings.
///
/// Changing or deleting a saved food or meal never touches Apple Health:
/// what was already logged from it stays as it was (the screen says so).
/// Search filters the saved foods and meals by name, on the phone.
///
/// Callbacks only (CLAUDE.md §5): [onBack], and the optional ones below. A
/// screen without [onLogged] and [onHealthWriteRequested] has no + on its
/// rows. Built from `shadcn_flutter` and `ui_kit` only.
class SavedFoodsModule extends ConsumerStatefulWidget {
  /// Creates the screen.
  const SavedFoodsModule({
    required this.onBack,
    this.onLogged,
    this.onHealthWriteRequested,
    this.onOpenSettings,
    this.onCreateMealRequested,
    this.onEditMealRequested,
    super.key,
  });

  /// Back to where it was opened from.
  final VoidCallback onBack;

  /// Called once a row's + has put it in Apple Health, with what was
  /// logged (the app shows the undo banner).
  final ValueChanged<QuickLogged>? onLogged;

  /// Apple Health's write permission, asked the first time.
  final FoodWriteAccessRequest? onHealthWriteRequested;

  /// Opens the Settings app, when Steady may not write.
  final VoidCallback? onOpenSettings;

  /// Opens Create a meal.
  final VoidCallback? onCreateMealRequested;

  /// Opens a saved meal to edit, by id.
  final ValueChanged<String>? onEditMealRequested;

  @override
  ConsumerState<SavedFoodsModule> createState() => _SavedFoodsModuleState();
}

enum _Tab { all, meals, foods }

class _SavedFoodsModuleState extends ConsumerState<SavedFoodsModule> {
  _Tab _tab = _Tab.all;
  FoodPortion _portion = FoodPortion.one;
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  bool get _canLog =>
      widget.onLogged != null && widget.onHealthWriteRequested != null;

  Future<void> _log(Future<QuickLogged?> Function() log) async {
    final logged = await log();
    if (logged != null && mounted) widget.onLogged?.call(logged);
  }

  /// The saved food being edited, or `null`.
  String? _editing;
  FoodItemDraft? _draft;
  var _writing = false;
  Failure? _problem;

  SavedFoods get _foods => ref.read(savedFoodsProvider.notifier);

  void _edit(SavedFood? food) => setState(() {
    _editing = food?.id;
    _draft = food?.toDraft();
    _problem = null;
  });

  Future<void> _write(Future<Failure?> Function() write) async {
    setState(() {
      _writing = true;
      _problem = null;
    });
    final failure = await write();
    if (!mounted) return;
    setState(() {
      _writing = false;
      _problem = failure;
      if (failure == null) _editing = null;
    });
  }

  Future<void> _save(SavedFood food) async {
    final draft = _draft;
    if (draft == null) return;
    final sameNumbers =
        draft.kcal == food.kcal &&
        draft.proteinGrams == food.proteinGrams &&
        draft.carbsGrams == food.carbsGrams &&
        draft.fatGrams == food.fatGrams;
    await _write(
      () => _foods.editSavedFood(
        food.copyWith(
          name: draft.name ?? '',
          amount: draft.amount,
          kcal: draft.kcal,
          proteinGrams: draft.proteinGrams,
          carbsGrams: draft.carbsGrams,
          fatGrams: draft.fatGrams,
          // Numbers the person typed are theirs, not an estimate's.
          estimated: food.estimated && sameNumbers,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final foods = ref.watch(savedFoodsProvider);
    final mealsRead = ref.watch(mealsProvider);
    final logging = ref.watch(quickLogControllerProvider);
    final list = foods.value;
    final mealList = mealsRead.value ?? const <Meal>[];
    final query = _query.text.trim();
    bool matches(String name) => query.isEmpty || foodNameMatches(name, query);
    final shownFoods = [
      if (_tab != _Tab.meals)
        for (final f in list ?? const <SavedFood>[])
          if (matches(f.name) || f.id == _editing) f,
    ];
    final shownMeals = [
      if (_tab != _Tab.foods)
        for (final m in mealList)
          if (matches(m.name)) m,
    ];
    // All: both, A to Z by name; a meal carries its "Meal" tag.
    final rows = <({String name, Widget row})>[
      for (final f in shownFoods)
        (name: f.name, row: f.id == _editing ? _editor(f) : _row(f)),
      for (final m in shownMeals) (name: m.name, row: _mealRow(m)),
    ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return Scaffold(
      headers: [
        AppBar(
          title: const Text(FoodLogCopy.savedFoodsTitle),
          leading: [
            Semantics(
              label: FoodLogCopy.back,
              button: true,
              excludeSemantics: true,
              child: IconButton.ghost(
                key: const Key('savedFoodsBack'),
                icon: const Icon(LucideIcons.chevronLeft),
                onPressed: _writing ? null : widget.onBack,
              ),
            ),
          ],
        ),
      ],
      child: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    key: const Key('savedFoodsScreen'),
                    padding: const EdgeInsets.fromLTRB(22, 12, 22, 12),
                    children: [
                      _menuHeader(),
                      const SizedBox(height: 12),
                      Semantics(
                        label: FoodLogCopy.pickItemsSearch,
                        textField: true,
                        child: TextField(
                          key: const Key('seeAllSearch'),
                          controller: _query,
                          placeholder: const Text(FoodLogCopy.seeAllSearch),
                          inputFormatters: const [
                            CodePointLimit(foodSearchMaxLength),
                          ],
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                _tabButton(
                                  const Key('seeAllTab-all'),
                                  FoodLogCopy.seeAllAll,
                                  _Tab.all,
                                ),
                                _tabButton(
                                  const Key('seeAllTab-meals'),
                                  FoodLogCopy.myMeals,
                                  _Tab.meals,
                                ),
                                _tabButton(
                                  const Key('seeAllTab-foods'),
                                  FoodLogCopy.seeAllFoods,
                                  _Tab.foods,
                                ),
                              ],
                            ),
                          ),
                          if (_canLog)
                            PortionPill(
                              portion: _portion,
                              enabled: !_writing,
                              onChanged: (p) => setState(() => _portion = p),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        FoodLogCopy.savedFoodsNote,
                        style: _caption(context),
                      ),
                      const SizedBox(height: 8),
                      SteadyLoading(
                        loading:
                            foods.isLoading ||
                            mealsRead.isLoading ||
                            _writing ||
                            logging.isLoading,
                        label: _writing
                            ? FoodLogCopy.savingLabel
                            : logging.isLoading
                            ? FoodLogCopy.loggingLabel
                            : FoodLogCopy.savedFoodsTitle,
                        skeleton: const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 10,
                          children: [
                            SteadySkeleton.line(widthFactor: 0.6),
                            SteadySkeleton.line(widthFactor: 0.4),
                            SteadySkeleton.line(widthFactor: 0.5),
                          ],
                        ),
                        child: switch (foods) {
                          AsyncError(:final error) when list == null => Text(
                            FoodLogCopy.saveProblem(error),
                            key: const Key('savedFoodsError'),
                            style: context.steadyType.body,
                          ),
                          _ when list == null => null,
                          _ when rows.isEmpty => Text(
                            _emptyText(query.isNotEmpty),
                            key: const Key('savedFoodsEmpty'),
                            style: context.steadyType.body,
                          ),
                          _ => Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [for (final r in rows) r.row],
                          ),
                        },
                      ),
                      if (logging case AsyncError(:final error)) ...[
                        const SizedBox(height: 8),
                        Text(
                          FoodLogCopy.saveProblem(error),
                          key: const Key('seeAllLogProblem'),
                          style: context.steadyType.body.copyWith(
                            color: context.steadyColors.textPrimary,
                          ),
                        ),
                        if (error is FoodLogWriteDeniedFailure &&
                            widget.onOpenSettings != null)
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: OutlineButton(
                              key: const Key('seeAllOpenSettings'),
                              onPressed: widget.onOpenSettings,
                              child: const Text(FoodLogCopy.openSettings),
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
                if (widget.onCreateMealRequested != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(22, 4, 22, 12),
                    child: SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: OutlineButton(
                        key: const Key('seeAllCreateMeal'),
                        leading: const Icon(LucideIcons.layers, size: 18),
                        onPressed: _writing
                            ? null
                            : widget.onCreateMealRequested,
                        child: const Text(FoodLogCopy.createMeal),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _emptyText(bool searching) {
    if (searching) return FoodLogCopy.seeAllNoMatch;
    return switch (_tab) {
      _Tab.all => FoodLogCopy.seeAllEmpty,
      _Tab.meals => FoodLogCopy.noMeals,
      _Tab.foods => FoodLogCopy.noSavedFoods,
    };
  }

  /// Charles, with a speech bubble: the screen's first line.
  Widget _menuHeader() => Row(
    key: const Key('seeAllHeader'),
    spacing: 10,
    children: [
      const SteadyTortoise(size: 56, animateStones: false),
      Expanded(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: context.steadyColors.coachCardFill,
            borderRadius: BorderRadius.circular(SteadyRadii.tile),
            border: Border.all(color: context.steadyColors.glassControlBorder),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Text(
              FoodLogCopy.seeAllGreeting,
              style: context.steadyType.body.copyWith(
                color: context.steadyColors.textPrimary,
              ),
            ),
          ),
        ),
      ),
    ],
  );

  Widget _tabButton(Key key, String label, _Tab tab) => _tab == tab
      ? PrimaryButton(key: key, onPressed: () {}, child: Text(label))
      : OutlineButton(
          key: key,
          onPressed: () => setState(() => _tab = tab),
          child: Text(label),
        );

  Widget _plusButton(String name, Key key, VoidCallback onPressed) => Semantics(
    label: 'Log $name',
    button: true,
    excludeSemantics: true,
    child: IconButton.ghost(
      key: key,
      icon: const Icon(LucideIcons.plus),
      onPressed: _writing || ref.read(quickLogControllerProvider).isLoading
          ? null
          : onPressed,
    ),
  );

  Widget _mealRow(Meal meal) {
    final total = meal.total;
    final kcal = '${foodKcalLabel(total.kcal, about: total.estimated)} cal';
    return Padding(
      key: Key('mealRow-${meal.id}'),
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Row(
                  spacing: 8,
                  children: [
                    Flexible(
                      child: Text(
                        meal.name,
                        style: context.steadyType.body.copyWith(
                          color: context.steadyColors.textPrimary,
                        ),
                      ),
                    ),
                    const _MealTag(),
                  ],
                ),
                Text(
                  '${FoodLogCopy.mealDetail(meal.items.length)} · $kcal',
                  style: _caption(context),
                ),
              ],
            ),
          ),
          if (widget.onEditMealRequested != null)
            Semantics(
              label: 'Edit ${meal.name}',
              button: true,
              excludeSemantics: true,
              child: IconButton.ghost(
                key: Key('mealEdit-${meal.id}'),
                icon: const Icon(LucideIcons.pencil),
                onPressed: _writing || _editing != null
                    ? null
                    : () => widget.onEditMealRequested!(meal.id),
              ),
            ),
          if (_canLog)
            _plusButton(
              meal.name,
              Key('mealLog-${meal.id}'),
              () => unawaited(
                _log(
                  () => ref
                      .read(quickLogControllerProvider.notifier)
                      .logMeal(
                        meal,
                        _portion,
                        askWrite: widget.onHealthWriteRequested!,
                      ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _row(SavedFood food) {
    final kcal = '${foodKcalLabel(food.kcal, about: food.estimated)} cal';
    final macros = foodMacrosLine(
      protein: food.proteinGrams,
      carbs: food.carbsGrams,
      fat: food.fatGrams,
    );
    return Padding(
      key: Key('savedFoodRow-${food.id}'),
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text(
                  food.name,
                  style: context.steadyType.body.copyWith(
                    color: context.steadyColors.textPrimary,
                  ),
                ),
                Text(
                  food.amount == null ? kcal : '${food.amount} · $kcal',
                  style: _caption(context),
                ),
                if (macros != null) Text(macros, style: _caption(context)),
              ],
            ),
          ),
          Semantics(
            label: 'Change ${food.name}',
            button: true,
            excludeSemantics: true,
            child: IconButton.ghost(
              key: Key('savedFoodEdit-${food.id}'),
              icon: const Icon(LucideIcons.pencil),
              onPressed: _writing || _editing != null
                  ? null
                  : () => _edit(food),
            ),
          ),
          if (_canLog)
            _plusButton(
              food.name,
              Key('savedFoodLog-${food.id}'),
              () => unawaited(
                _log(
                  () => ref
                      .read(quickLogControllerProvider.notifier)
                      .logSavedFood(
                        food,
                        _portion,
                        askWrite: widget.onHealthWriteRequested!,
                      ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _editor(SavedFood food) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: GlassCard(
      key: const Key('savedFoodEditor'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          FoodItemForm(
            initial: food.toDraft(),
            estimated: food.estimated,
            enabled: !_writing,
            onChanged: (draft) => setState(() => _draft = draft),
          ),
          if (_problem case final problem?)
            Text(
              FoodLogCopy.saveProblem(problem),
              key: const Key('savedFoodProblem'),
              style: context.steadyType.body.copyWith(
                color: context.steadyColors.textPrimary,
              ),
            ),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              PrimaryButton(
                key: const Key('savedFoodSave'),
                onPressed: _draft == null || _writing
                    ? null
                    : () => unawaited(_save(food)),
                child: const Text(FoodLogCopy.done),
              ),
              OutlineButton(
                key: const Key('savedFoodCancel'),
                onPressed: _writing ? null : () => _edit(null),
                child: const Text(FoodLogCopy.cancel),
              ),
              DestructiveButton(
                key: const Key('savedFoodDelete'),
                onPressed: _writing
                    ? null
                    : () => unawaited(
                        _write(() => _foods.deleteSavedFood(food.id)),
                      ),
                child: const Text(FoodLogCopy.deleteSavedFood),
              ),
            ],
          ),
        ],
      ),
    ),
  );

  static TextStyle _caption(BuildContext context) => TextStyle(
    fontFamilyFallback: SteadyType.fontFamilyFallback,
    fontSize: 13,
    color: context.steadyColors.textMuted,
  );
}

/// The small "Meal" tag next to a meal's name in the All list.
class _MealTag extends StatelessWidget {
  const _MealTag();

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: context.steadyColors.glassControlFill,
      borderRadius: BorderRadius.circular(SteadyRadii.pill),
      border: Border.all(color: context.steadyColors.glassControlBorder),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      child: Text(
        FoodLogCopy.mealTag,
        style: TextStyle(
          fontFamilyFallback: SteadyType.fontFamilyFallback,
          fontSize: 12,
          color: context.steadyColors.textSecondary,
        ),
      ),
    ),
  );
}
