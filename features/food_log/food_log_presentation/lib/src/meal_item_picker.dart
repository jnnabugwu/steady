import 'dart:async';

import 'package:failures/failures.dart';
import 'package:flutter/services.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_presentation/src/code_point_limit.dart';
import 'package:food_log_presentation/src/food_format.dart';
import 'package:food_log_presentation/src/food_item_form.dart';
import 'package:food_log_presentation/src/food_log_copy.dart';
import 'package:food_log_presentation/src/providers.dart';
import 'package:food_log_presentation/src/saved_foods.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// The Add items picker (#368): the foods to put in a meal, chosen from the
/// saved and recent ones (a search field over both, **Saved | Recent**
/// tabs, a tap toggles a row), or searched for in Open Food Facts, or typed
/// in by hand. The button reads "Add N items".
///
/// A food added from search or by hand joins the meal and doesn't have to
/// be saved on its own. A saved or recent food is copied in: editing it
/// later never changes a meal that already has it.
///
/// Callbacks only (CLAUDE.md §5). Built from `shadcn_flutter` and
/// `ui_kit` only.
class MealItemPicker extends ConsumerStatefulWidget {
  /// Creates the picker.
  const MealItemPicker({
    required this.onDone,
    required this.onCancel,
    super.key,
  });

  /// The foods chosen, in the order they were picked.
  final ValueChanged<List<FoodItemDraft>> onDone;

  /// Back without adding anything.
  final VoidCallback onCancel;

  @override
  ConsumerState<MealItemPicker> createState() => _MealItemPickerState();
}

enum _PickerView { list, allFoods, byHand }

enum _PickerTab { saved, recent }

class _MealItemPickerState extends ConsumerState<MealItemPicker> {
  final _query = TextEditingController();
  final _allFoodsQuery = TextEditingController();
  _PickerView _view = _PickerView.list;
  _PickerTab _tab = _PickerTab.saved;

  /// What's picked, by row key, in the order picked.
  final _picked = <String, FoodItemDraft>{};
  var _extras = 0;

  FoodItemDraft? _typed;

  var _searching = false;
  var _looking = false;
  List<FoodSearchHit>? _hits;
  String? _problem;

  @override
  void dispose() {
    _query.dispose();
    _allFoodsQuery.dispose();
    super.dispose();
  }

  void _toggle(String key, FoodItemDraft draft) => setState(() {
    if (_picked.remove(key) == null) _picked[key] = draft;
  });

  void _addExtra(FoodItemDraft draft) => setState(() {
    _picked['extra-${_extras++}'] = draft;
    _view = _PickerView.list;
    _typed = null;
    _hits = null;
    _problem = null;
  });

  Future<void> _search() async {
    final query = foodSearchQuery(_allFoodsQuery.text);
    if (query == null || _searching) return;
    setState(() {
      _searching = true;
      _problem = null;
    });
    final result = await ref
        .read(foodSearchProvider)
        .search(query, language: Localizations.localeOf(context).languageCode);
    if (!mounted) return;
    setState(() {
      _searching = false;
      switch (result) {
        case Ok(:final value):
          _hits = value;
        case Err():
          _hits = null;
          _problem = FoodLogCopy.searchFailed;
      }
    });
  }

  Future<void> _chooseHit(FoodSearchHit hit) async {
    if (_looking) return;
    setState(() {
      _looking = true;
      _problem = null;
    });
    final result = await ref.read(productLookupProvider).lookUp(hit.code);
    if (!mounted) return;
    final product = switch (result) {
      Ok(:final value) => value,
      Err() => null,
    };
    final food = product == null
        ? null
        : switch (product.basis) {
            ProductAmountBasis.servings => productFood(
              product,
              const FoodAmount.servings(1),
            ),
            ProductAmountBasis.weight => productFood(
              product,
              const FoodAmount.weight(100),
            ),
            ProductAmountBasis.none => null,
          };
    setState(() => _looking = false);
    if (food == null) {
      setState(
        () => _problem = result is Err
            ? FoodLogCopy.searchFailed
            : FoodLogCopy.searchNoAmount,
      );
      return;
    }
    _addExtra(food);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    headers: [
      AppBar(
        backgroundColor: context.steadyColors.bgScreen,
        title: const Text(FoodLogCopy.pickItemsTitle),
        leading: [
          Semantics(
            label: FoodLogCopy.back,
            button: true,
            excludeSemantics: true,
            child: IconButton.ghost(
              key: const Key('pickerBack'),
              icon: const Icon(LucideIcons.chevronLeft),
              onPressed: switch (_view) {
                _PickerView.list => widget.onCancel,
                _ => () => setState(() => _view = _PickerView.list),
              },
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
          child: switch (_view) {
            _PickerView.list => _list(),
            _PickerView.allFoods => _allFoods(),
            _PickerView.byHand => _byHand(),
          },
        ),
      ),
    ),
  );

  Widget _list() {
    final saved = ref.watch(savedFoodsProvider);
    final recent = ref.watch(recentFoodsProvider);
    final query = _query.text.trim();
    bool shows(String? name) => query.isEmpty || foodNameMatches(name, query);
    final rows = <(String, FoodItemDraft)>[
      if (_tab == _PickerTab.saved) ...[
        for (final food in saved.value ?? const <SavedFood>[])
          if (shows(food.name)) ('saved-${food.id}', food.toDraft()),
      ] else ...[
        for (final food in recent.value ?? const <RecentFood>[])
          if (shows(food.name)) ('recent-${food.key}', food.toDraft()),
      ],
    ];
    final empty = _tab == _PickerTab.saved
        ? FoodLogCopy.pickNoSaved
        : FoodLogCopy.pickNoRecent;
    final loading = _tab == _PickerTab.saved
        ? saved.isLoading
        : recent.isLoading;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView(
            key: const Key('mealPickerList'),
            padding: const EdgeInsets.fromLTRB(22, 12, 22, 12),
            children: [
              Semantics(
                label: FoodLogCopy.pickItemsSearch,
                textField: true,
                child: TextField(
                  key: const Key('mealPickerSearch'),
                  controller: _query,
                  placeholder: const Text(FoodLogCopy.pickItemsSearch),
                  inputFormatters: const [CodePointLimit(foodSearchMaxLength)],
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                spacing: 8,
                children: [
                  _tabButton(
                    const Key('mealPickerTabSaved'),
                    FoodLogCopy.pickSaved,
                    _PickerTab.saved,
                  ),
                  _tabButton(
                    const Key('mealPickerTabRecent'),
                    FoodLogCopy.pickRecent,
                    _PickerTab.recent,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              SteadyLoading(
                loading: loading,
                label: FoodLogCopy.pickItemsTitle,
                skeleton: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 10,
                  children: [
                    SteadySkeleton.line(widthFactor: 0.6),
                    SteadySkeleton.line(widthFactor: 0.4),
                  ],
                ),
                child: loading
                    ? null
                    : rows.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Text(
                          query.isEmpty ? empty : FoodLogCopy.pickNoMatch,
                          key: const Key('mealPickerEmpty'),
                          style: context.steadyType.body,
                        ),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final (key, draft) in rows) _row(key, draft),
                        ],
                      ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  OutlineButton(
                    key: const Key('mealPickerAllFoods'),
                    leading: const Icon(LucideIcons.search, size: 16),
                    onPressed: () =>
                        setState(() => _view = _PickerView.allFoods),
                    child: const Text(FoodLogCopy.searchAllFoods),
                  ),
                  OutlineButton(
                    key: const Key('mealPickerByHand'),
                    leading: const Icon(LucideIcons.pencil, size: 16),
                    onPressed: () => setState(() => _view = _PickerView.byHand),
                    child: const Text(FoodLogCopy.addItemByHand),
                  ),
                ],
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 6, 22, 16),
          child: PrimaryButton(
            key: const Key('mealPickerDone'),
            onPressed: _picked.isEmpty
                ? null
                : () => widget.onDone(_picked.values.toList()),
            child: Center(child: Text(FoodLogCopy.addNItems(_picked.length))),
          ),
        ),
      ],
    );
  }

  Widget _tabButton(Key key, String label, _PickerTab tab) {
    final selected = _tab == tab;
    return selected
        ? SecondaryButton(key: key, onPressed: () {}, child: Text(label))
        : OutlineButton(
            key: key,
            onPressed: () => setState(() => _tab = tab),
            child: Text(label),
          );
  }

  Widget _row(String key, FoodItemDraft draft) {
    final picked = _picked.containsKey(key);
    final name = draft.name ?? '';
    final kcal = '${foodKcalLabel(draft.kcal, about: draft.estimated)} cal';
    return Semantics(
      label: FoodLogCopy.pickItem(name),
      button: true,
      toggled: picked,
      excludeSemantics: true,
      child: GestureDetector(
        key: Key('mealPickerRow-$key'),
        behavior: HitTestBehavior.opaque,
        onTap: () => _toggle(key, draft),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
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
                        draft.amount == null ? kcal : '${draft.amount}, $kcal',
                        style: _caption(context),
                      ),
                    ],
                  ),
                ),
                Icon(
                  picked ? LucideIcons.check : LucideIcons.plus,
                  key: Key(picked ? 'picked-$key' : 'unpicked-$key'),
                  size: 20,
                  color: picked
                      ? context.steadyColors.textPrimary
                      : context.steadyColors.textMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _allFoods() {
    final canSearch =
        !_searching && foodSearchQuery(_allFoodsQuery.text) != null;
    final hits = _hits;
    return ListView(
      key: const Key('mealPickerAllFoodsScreen'),
      padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
      children: [
        Semantics(
          label: FoodLogCopy.searchAllFoodsHint,
          textField: true,
          child: TextField(
            key: const Key('mealPickerAllFoodsField'),
            controller: _allFoodsQuery,
            autofocus: true,
            placeholder: const Text(FoodLogCopy.searchAllFoodsHint),
            inputFormatters: const [CodePointLimit(foodSearchMaxLength)],
            textInputAction: TextInputAction.search,
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) {
              if (canSearch) unawaited(_search());
            },
          ),
        ),
        const SizedBox(height: 10),
        OutlineButton(
          key: const Key('mealPickerAllFoodsSubmit'),
          onPressed: canSearch ? () => unawaited(_search()) : null,
          child: const Center(child: Text(FoodLogCopy.searchOpenFoodFacts)),
        ),
        const SizedBox(height: 12),
        SteadyLoading(
          loading: _searching || _looking,
          label: FoodLogCopy.searchingOpenFoodFacts,
          skeleton: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: [
              SteadySkeleton.line(widthFactor: 0.6),
              SteadySkeleton.line(widthFactor: 0.4),
            ],
          ),
          child: _searching || _looking
              ? null
              : _problem != null
              ? Text(
                  _problem!,
                  key: const Key('mealPickerAllFoodsProblem'),
                  style: context.steadyType.body,
                )
              : hits == null
              ? null
              : hits.isEmpty
              ? Text(
                  FoodLogCopy.pickNoMatch,
                  key: const Key('mealPickerAllFoodsNothing'),
                  style: context.steadyType.body,
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final hit in hits)
                      GestureDetector(
                        key: Key('mealPickerHit-${hit.code}'),
                        behavior: HitTestBehavior.opaque,
                        onTap: () => unawaited(_chooseHit(hit)),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 44),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: 2,
                              children: [
                                Text(
                                  hit.displayName ?? hit.code,
                                  style: context.steadyType.body.copyWith(
                                    color: context.steadyColors.textPrimary,
                                  ),
                                ),
                                if (hit.brand != null)
                                  Text(hit.brand!, style: _caption(context)),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _byHand() => ListView(
    key: const Key('mealPickerByHandScreen'),
    padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
    children: [
      FoodItemForm(
        autofocus: true,
        onChanged: (draft) => setState(() => _typed = draft),
      ),
      const SizedBox(height: 14),
      PrimaryButton(
        key: const Key('mealPickerAddTyped'),
        onPressed: _typed == null ? null : () => _addExtra(_typed!),
        child: const Text(FoodLogCopy.addTypedItem),
      ),
    ],
  );

  static TextStyle _caption(BuildContext context) => TextStyle(
    fontFamilyFallback: SteadyType.fontFamilyFallback,
    fontSize: 13,
    color: context.steadyColors.textMuted,
  );
}
