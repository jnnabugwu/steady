import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_presentation/src/food_format.dart';
import 'package:food_log_presentation/src/food_log_copy.dart';
import 'package:food_log_presentation/src/food_log_flow.dart';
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
    super.key,
  });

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
    final firstRead =
        (saved.isLoading && !saved.hasValue) ||
        (recentRead.isLoading && !recentRead.hasValue);
    final failed = saved.hasError || recentRead.hasError;
    if (!firstRead && !failed && savedFoods.isEmpty && recentFoods.isEmpty) {
      return const SizedBox.shrink();
    }
    // Searching: say nothing about a list the person isn't looking at.
    if (query != null && failed && savedFoods.isEmpty && recentFoods.isEmpty) {
      return const SizedBox.shrink();
    }
    final busy = logging.isLoading;

    final rows = <Widget>[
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
            style: _caption,
          ),
        ),
    ];

    return Column(
      key: const Key('savedFoodsSection'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
                  style: SteadyType.body.copyWith(
                    color: SteadyColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            if (savedFoods.isNotEmpty && query == null)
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
        if (logging case AsyncError(:final error)) ...[
          const SizedBox(height: 6),
          Text(
            FoodLogCopy.saveProblem(error),
            key: const Key('savedFoodsLogProblem'),
            style: SteadyType.body.copyWith(color: SteadyColors.textPrimary),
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
    child: Text(text.toUpperCase(), style: SteadyType.eyebrow),
  );

  static const _caption = TextStyle(
    fontFamilyFallback: SteadyType.fontFamilyFallback,
    fontSize: 13,
    color: SteadyColors.textMuted,
  );
}

/// One saved or recent food at the picked amount: its name, then how much
/// and its calories. A tap logs it.
class _FoodRow extends StatelessWidget {
  const _FoodRow({
    required this.food,
    required this.enabled,
    required this.onPressed,
    super.key,
  });

  /// The food at the picked amount: what a tap writes.
  final FoodItemDraft food;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final name = food.name ?? FoodLogCopy.unnamedFood;
    final kcal = '${foodKcalLabel(food.kcal, about: food.estimated)} cal';
    final detail = food.amount == null ? kcal : '${food.amount} · $kcal';
    return Semantics(
      button: true,
      enabled: enabled,
      label: 'Log $name, $detail',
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
                        style: SteadyType.body.copyWith(
                          color: SteadyColors.textPrimary,
                        ),
                      ),
                      Text(
                        detail,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: SteadyType.body,
                      ),
                    ],
                  ),
                ),
                const Icon(
                  LucideIcons.plus,
                  size: 18,
                  color: SteadyColors.textSecondary,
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
                        ? SteadyColors.coachCardFill
                        : SteadyColors.glassControlFill,
                    borderRadius: BorderRadius.circular(SteadyRadii.pill),
                    border: Border.all(
                      color: option == portion
                          ? SteadyColors.accentTeal
                          : SteadyColors.glassControlBorder,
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
                        style: SteadyType.body.copyWith(
                          color: option == portion
                              ? SteadyColors.textPrimary
                              : SteadyColors.textSecondary,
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
