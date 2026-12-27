import 'dart:async';

import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_presentation/src/code_point_limit.dart';
import 'package:food_log_presentation/src/food_format.dart';
import 'package:food_log_presentation/src/food_log_copy.dart';
import 'package:food_log_presentation/src/meal_item_picker.dart';
import 'package:food_log_presentation/src/meals.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// Create a meal, or change one (#368): a name, a totals card worked out
/// from the foods, the foods (each with a remove button), **Add items to
/// this meal** (the [MealItemPicker]) and **Save meal**. With [mealId] it
/// edits that meal, and offers **Delete meal** (asked once more).
///
/// Saving, changing or deleting a meal never touches Apple Health: what was
/// already logged from it stays as it was, and the screen says so.
///
/// Callbacks only (CLAUDE.md §5): [onBack] and [onSaved] ([onSaved] is told
/// the items' count and whether it was an edit, for the usage event). Built
/// from `shadcn_flutter` and `ui_kit` only.
class CreateMealModule extends ConsumerStatefulWidget {
  /// Creates the screen.
  const CreateMealModule({
    required this.onBack,
    this.mealId,
    this.onSaved,
    this.onDeleted,
    super.key,
  });

  /// The meal to change, or `null` to make a new one.
  final String? mealId;

  /// Back to where it was opened from.
  final VoidCallback onBack;

  /// A meal was saved, with its number of foods and whether it was an edit.
  final void Function(Meal meal, {required bool edited})? onSaved;

  /// The meal was deleted.
  final VoidCallback? onDeleted;

  @override
  ConsumerState<CreateMealModule> createState() => _CreateMealModuleState();
}

class _CreateMealModuleState extends ConsumerState<CreateMealModule> {
  final _name = TextEditingController();
  var _items = <FoodItemDraft>[];
  var _loaded = false;
  var _picking = false;
  var _confirmingDelete = false;
  var _writing = false;
  Failure? _problem;

  @override
  void initState() {
    super.initState();
    _loaded = widget.mealId == null;
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  /// Starts the form from the stored meal once it's read.
  void _load(Meal meal) {
    _loaded = true;
    _name.text = meal.name;
    _items = [...meal.items];
  }

  FoodItemDraft get _total => combinedFoodDraft(_items);

  bool get _canSave =>
      !_writing && _name.text.trim().isNotEmpty && _items.isNotEmpty;

  Future<void> _save() async {
    if (!_canSave) return;
    setState(() {
      _writing = true;
      _problem = null;
    });
    final result = await ref
        .read(mealsProvider.notifier)
        .saveMeal(name: _name.text, items: _items, id: widget.mealId);
    if (!mounted) return;
    switch (result) {
      case Ok(:final value):
        setState(() => _writing = false);
        widget.onSaved?.call(value, edited: widget.mealId != null);
        widget.onBack();
      case Err(:final failure):
        setState(() {
          _writing = false;
          _problem = failure;
        });
    }
  }

  Future<void> _delete() async {
    final id = widget.mealId;
    if (id == null) return;
    setState(() {
      _writing = true;
      _problem = null;
    });
    final failure = await ref.read(mealsProvider.notifier).deleteMeal(id);
    if (!mounted) return;
    setState(() {
      _writing = false;
      _problem = failure;
      _confirmingDelete = failure != null && _confirmingDelete;
    });
    if (failure == null) {
      widget.onDeleted?.call();
      widget.onBack();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_picking) {
      return MealItemPicker(
        onCancel: () => setState(() => _picking = false),
        onDone: (added) => setState(() {
          _items = [..._items, ...added];
          _picking = false;
        }),
      );
    }
    final id = widget.mealId;
    var gone = false;
    var reading = false;
    if (id != null && !_loaded) {
      final meals = ref.watch(mealsProvider);
      reading = meals.isLoading;
      if (meals.value case final list?) {
        final meal = list.where((m) => m.id == id).firstOrNull;
        if (meal == null) {
          gone = true;
        } else {
          _load(meal);
        }
      }
    }
    return Scaffold(
      headers: [
        AppBar(
          title: Text(
            id == null
                ? FoodLogCopy.createMealTitle
                : FoodLogCopy.editMealTitle,
          ),
          leading: [
            Semantics(
              label: FoodLogCopy.back,
              button: true,
              excludeSemantics: true,
              child: IconButton.ghost(
                key: const Key('createMealBack'),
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
            child: gone
                ? Padding(
                    padding: const EdgeInsets.all(22),
                    child: Text(
                      FoodLogCopy.mealGone,
                      key: const Key('createMealGone'),
                      style: context.steadyType.body,
                    ),
                  )
                : SteadyLoading(
                    loading: reading || _writing,
                    label: _writing
                        ? FoodLogCopy.savingMealLabel
                        : FoodLogCopy.createMealTitle,
                    skeleton: const Padding(
                      padding: EdgeInsets.all(22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 10,
                        children: [
                          SteadySkeleton.line(widthFactor: 0.6),
                          SteadySkeleton.line(widthFactor: 0.4),
                        ],
                      ),
                    ),
                    child: reading ? null : _form(),
                  ),
          ),
        ),
      ),
    );
  }

  Widget _form() {
    final total = _total;
    final about = _items.any((i) => i.estimated);
    final macros = foodMacrosLine(
      protein: total.proteinGrams,
      carbs: total.carbsGrams,
      fat: total.fatGrams,
    );
    return ListView(
      key: const Key('createMealScreen'),
      padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
      children: [
        Semantics(
          label: FoodLogCopy.mealNameLabel,
          textField: true,
          child: TextField(
            key: const Key('mealNameField'),
            controller: _name,
            enabled: !_writing,
            placeholder: const Text(FoodLogCopy.mealNameHint),
            inputFormatters: const [CodePointLimit(mealMaxNameChars)],
            onChanged: (_) => setState(() {}),
          ),
        ),
        const SizedBox(height: 14),
        GlassCard(
          key: const Key('mealTotals'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              Text(
                _items.isEmpty
                    ? '0 cal'
                    : '${foodKcalLabel(total.kcal, about: about)} cal',
                key: const Key('mealTotalKcal'),
                style: context.steadyType.body.copyWith(
                  color: context.steadyColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (macros != null)
                Text(
                  macros,
                  key: const Key('mealTotalMacros'),
                  style: _caption(context),
                ),
              Text(FoodLogCopy.mealTotalsCaption, style: _caption(context)),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Semantics(
          header: true,
          child: Text(
            FoodLogCopy.mealFoods.toUpperCase(),
            style: context.steadyType.eyebrow,
          ),
        ),
        const SizedBox(height: 6),
        if (_items.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              FoodLogCopy.mealNoFoods,
              key: const Key('mealNoFoods'),
              style: context.steadyType.body,
            ),
          )
        else
          for (final (i, item) in _items.indexed) _itemRow(i, item),
        const SizedBox(height: 12),
        OutlineButton(
          key: const Key('mealAddItems'),
          onPressed: _writing ? null : () => setState(() => _picking = true),
          leading: const Icon(LucideIcons.plus, size: 16),
          child: const Text(FoodLogCopy.addItemsToMeal),
        ),
        const SizedBox(height: 18),
        if (_problem case final problem?)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              FoodLogCopy.saveProblem(problem),
              key: const Key('createMealProblem'),
              style: context.steadyType.body.copyWith(
                color: context.steadyColors.textPrimary,
              ),
            ),
          ),
        PrimaryButton(
          key: const Key('mealSave'),
          onPressed: _canSave ? () => unawaited(_save()) : null,
          child: const Text(FoodLogCopy.saveMeal),
        ),
        const SizedBox(height: 12),
        Text(
          FoodLogCopy.mealStorageNote,
          key: const Key('mealStorageNote'),
          style: _caption(context),
        ),
        if (widget.mealId != null) ...[
          const SizedBox(height: 18),
          if (_confirmingDelete) ...[
            Text(
              FoodLogCopy.deleteMealAsk,
              key: const Key('mealDeleteAsk'),
              style: context.steadyType.body,
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                DestructiveButton(
                  key: const Key('mealDeleteConfirm'),
                  onPressed: _writing ? null : () => unawaited(_delete()),
                  child: const Text(FoodLogCopy.deleteMealConfirm),
                ),
                OutlineButton(
                  key: const Key('mealDeleteKeep'),
                  onPressed: () => setState(() => _confirmingDelete = false),
                  child: const Text(FoodLogCopy.keepMeal),
                ),
              ],
            ),
          ] else
            OutlineButton(
              key: const Key('mealDelete'),
              onPressed: _writing
                  ? null
                  : () => setState(() => _confirmingDelete = true),
              child: const Text(FoodLogCopy.deleteMeal),
            ),
        ],
      ],
    );
  }

  Widget _itemRow(int index, FoodItemDraft item) {
    final name = item.name ?? '';
    final kcal = '${foodKcalLabel(item.kcal, about: item.estimated)} cal';
    return Padding(
      key: Key('mealItem-$index'),
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text(
                  name,
                  style: context.steadyType.body.copyWith(
                    color: context.steadyColors.textPrimary,
                  ),
                ),
                Text(
                  item.amount == null ? kcal : '${item.amount} · $kcal',
                  style: _caption(context),
                ),
              ],
            ),
          ),
          Semantics(
            label: FoodLogCopy.removeMealItem(name),
            button: true,
            excludeSemantics: true,
            child: IconButton.ghost(
              key: Key('mealItemRemove-$index'),
              icon: const Icon(LucideIcons.x),
              onPressed: _writing
                  ? null
                  : () => setState(() => _items = [..._items]..removeAt(index)),
            ),
          ),
        ],
      ),
    );
  }

  static TextStyle _caption(BuildContext context) => TextStyle(
    fontFamilyFallback: SteadyType.fontFamilyFallback,
    fontSize: 13,
    color: context.steadyColors.textMuted,
  );
}
