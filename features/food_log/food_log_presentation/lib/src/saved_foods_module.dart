import 'dart:async';

import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_presentation/src/food_format.dart';
import 'package:food_log_presentation/src/food_item_form.dart';
import 'package:food_log_presentation/src/food_log_copy.dart';
import 'package:food_log_presentation/src/saved_foods.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// The saved foods screen (#237): every saved food, A to Z, each one to
/// rename, change or delete. Opened from the + sheet's "Edit" and from
/// Settings → Saved foods.
///
/// Changing or deleting a saved food never touches Apple Health: what was
/// already logged from it stays as it was (the screen says so).
///
/// Callbacks only (CLAUDE.md §5): [onBack]. Built from `shadcn_flutter`
/// and `ui_kit` only.
class SavedFoodsModule extends ConsumerStatefulWidget {
  /// Creates the screen.
  const SavedFoodsModule({required this.onBack, super.key});

  /// Back to where it was opened from.
  final VoidCallback onBack;

  @override
  ConsumerState<SavedFoodsModule> createState() => _SavedFoodsModuleState();
}

class _SavedFoodsModuleState extends ConsumerState<SavedFoodsModule> {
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
    final list = foods.value;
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
            child: ListView(
              key: const Key('savedFoodsScreen'),
              padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
              children: [
                const Text(FoodLogCopy.savedFoodsNote, style: _caption),
                const SizedBox(height: 12),
                SteadyLoading(
                  loading: foods.isLoading || _writing,
                  label: _writing
                      ? FoodLogCopy.savingLabel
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
                      style: SteadyType.body,
                    ),
                    _ when list == null => null,
                    _ when list.isEmpty => const Text(
                      FoodLogCopy.noSavedFoods,
                      key: Key('savedFoodsEmpty'),
                      style: SteadyType.body,
                    ),
                    _ => Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final food in list)
                          if (food.id == _editing)
                            _editor(food)
                          else
                            _row(food),
                      ],
                    ),
                  },
                ),
              ],
            ),
          ),
        ),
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
                  style: SteadyType.body.copyWith(
                    color: SteadyColors.textPrimary,
                  ),
                ),
                Text(
                  food.amount == null ? kcal : '${food.amount} · $kcal',
                  style: _caption,
                ),
                if (macros != null) Text(macros, style: _caption),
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
              style: SteadyType.body.copyWith(color: SteadyColors.textPrimary),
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

  static const _caption = TextStyle(
    fontFamilyFallback: SteadyType.fontFamilyFallback,
    fontSize: 13,
    color: SteadyColors.textMuted,
  );
}
