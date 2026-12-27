import 'package:flutter/services.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_presentation/src/code_point_limit.dart';
import 'package:food_log_presentation/src/food_log_copy.dart';
import 'package:food_log_presentation/src/food_log_flow.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// Search foods (#285): a field, the saved and recent foods that match it
/// as the person types ([savedFoods], matched on the phone), then Open
/// Food Facts' results once the person searches ([onSearch], the
/// keyboard's Search or the button).
///
/// Nothing is sent as the person types: Open Food Facts allows about 10
/// searches a minute and asks apps not to. Each result shows its brand and
/// calories, since a search for "banana" also finds banana candy.
///
/// Callbacks only (CLAUDE.md §5). Built from `shadcn_flutter` and
/// `ui_kit` only.
class FoodSearchStep extends StatelessWidget {
  /// Creates the step.
  const FoodSearchStep({
    required this.controller,
    required this.search,
    required this.onSearch,
    required this.onChoose,
    required this.onAddByHand,
    required this.onDescribe,
    this.focusNode,
    this.savedFoods,
    super.key,
  });

  /// The field's text (kept by the screen, so it outlives a product step).
  final TextEditingController controller;

  /// The field's focus.
  final FocusNode? focusNode;

  /// Open Food Facts' search: none yet, out, or answered.
  final FoodLogSearch search;

  /// The saved and recent foods matching the text, or `null`.
  final Widget? savedFoods;

  /// Searches Open Food Facts for the field's text.
  final VoidCallback onSearch;

  /// A result was picked.
  final ValueChanged<FoodSearchHit> onChoose;

  /// Add by hand instead.
  final VoidCallback onAddByHand;

  /// Describe it instead (an estimate).
  final VoidCallback onDescribe;

  @override
  Widget build(BuildContext context) {
    final canSearch =
        !search.searching && foodSearchQuery(controller.text) != null;
    final hits = search.hits;
    final failure = search.failure;
    final query = search.query;
    return ListView(
      key: const Key('foodSearchScreen'),
      padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
      children: [
        Semantics(
          label: FoodLogCopy.searchFieldLabel,
          textField: true,
          child: TextField(
            key: const Key('foodSearchField'),
            controller: controller,
            focusNode: focusNode,
            // Back from a result, the keyboard stays down.
            autofocus: search.query == null,
            placeholder: const Text(FoodLogCopy.searchHint),
            inputFormatters: const [CodePointLimit(foodSearchMaxLength)],
            textInputAction: TextInputAction.search,
            onSubmitted: (_) {
              if (canSearch) onSearch();
            },
          ),
        ),
        const SizedBox(height: 10),
        OutlineButton(
          key: const Key('foodSearchSubmit'),
          onPressed: canSearch ? onSearch : null,
          leading: const Icon(LucideIcons.search, size: 16),
          child: const Text(FoodLogCopy.searchOpenFoodFacts),
        ),
        ?savedFoods,
        const SizedBox(height: 14),
        if (query == null)
          Text(
            FoodLogCopy.searchHowTo,
            key: const Key('foodSearchHowTo'),
            style: _caption(context),
          )
        else ...[
          Semantics(
            header: true,
            child: Text(
              FoodLogCopy.inOpenFoodFacts.toUpperCase(),
              style: context.steadyType.eyebrow,
            ),
          ),
          const SizedBox(height: 6),
          SteadyLoading(
            loading: search.searching,
            label: FoodLogCopy.searchingOpenFoodFacts,
            skeleton: const _HitsSkeleton(),
            child: search.searching
                ? null
                : failure != null
                ? _Problem(
                    key: const Key('foodSearchProblem'),
                    text: FoodLogCopy.searchProblem(failure),
                    primary: (FoodLogCopy.tryAgain, onSearch),
                    onAddByHand: onAddByHand,
                  )
                : hits == null || hits.isEmpty
                ? _Problem(
                    key: const Key('foodSearchNothing'),
                    text: FoodLogCopy.searchNothing(query),
                    primary: (FoodLogCopy.addByHand, onAddByHand),
                    onDescribe: onDescribe,
                  )
                : Column(
                    key: const Key('foodSearchHits'),
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final hit in hits)
                        _HitRow(
                          key: Key('foodSearchHit-${hit.code}'),
                          hit: hit,
                          onPressed: () => onChoose(hit),
                        ),
                      const SizedBox(height: 10),
                      Text(
                        FoodLogCopy.searchCredit,
                        key: const Key('foodSearchCredit'),
                        style: _caption(context),
                      ),
                    ],
                  ),
          ),
        ],
      ],
    );
  }
}

/// Why there are no results, and what to do instead.
class _Problem extends StatelessWidget {
  const _Problem({
    required this.text,
    required this.primary,
    this.onAddByHand,
    this.onDescribe,
    super.key,
  });

  final String text;
  final (String, VoidCallback) primary;
  final VoidCallback? onAddByHand;
  final VoidCallback? onDescribe;

  @override
  Widget build(BuildContext context) => GlassCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        Text(
          text,
          style: context.steadyType.body.copyWith(
            color: context.steadyColors.textPrimary,
          ),
        ),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            PrimaryButton(
              key: const Key('foodSearchPrimary'),
              onPressed: primary.$2,
              child: Text(primary.$1),
            ),
            if (onAddByHand case final byHand?)
              OutlineButton(
                key: const Key('foodSearchAddByHand'),
                onPressed: byHand,
                child: const Text(FoodLogCopy.addByHand),
              ),
            if (onDescribe case final describe?)
              OutlineButton(
                key: const Key('foodSearchDescribe'),
                onPressed: describe,
                child: const Text(FoodLogCopy.describeIt),
              ),
          ],
        ),
      ],
    ),
  );
}

/// One result: its name, then its brand and calories. A tap looks it up.
class _HitRow extends StatelessWidget {
  const _HitRow({required this.hit, required this.onPressed, super.key});

  final FoodSearchHit hit;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final name = hit.displayName ?? FoodLogCopy.unnamedFood;
    final detail = FoodLogCopy.searchHitDetail(hit);
    return Semantics(
      button: true,
      label: '$name, $detail',
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Clickable(
          onPressed: onPressed,
          mouseCursor: const WidgetStatePropertyAll(SystemMouseCursors.click),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(0, 7, 8, 7),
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
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: context.steadyType.body.copyWith(
                          color: context.steadyColors.textPrimary,
                        ),
                      ),
                      Text(
                        detail,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: context.steadyType.body,
                      ),
                    ],
                  ),
                ),
                Icon(
                  LucideIcons.chevronRight,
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

/// The results while Open Food Facts is searched: a name over a line,
/// three times.
class _HitsSkeleton extends StatelessWidget {
  const _HitsSkeleton();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Column(
      spacing: 14,
      children: [
        for (final width in const [0.6, 0.45, 0.55])
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 6,
            children: [
              SteadySkeleton.line(widthFactor: width),
              const SteadySkeleton.line(widthFactor: 0.35),
            ],
          ),
      ],
    ),
  );
}

TextStyle _caption(BuildContext context) => TextStyle(
  fontFamilyFallback: SteadyType.fontFamilyFallback,
  fontSize: 13,
  color: context.steadyColors.textMuted,
);
