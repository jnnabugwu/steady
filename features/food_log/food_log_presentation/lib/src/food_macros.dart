import 'package:food_log_presentation/src/food_format.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// Grams of protein, carbs and fat eaten, each `null` when there's none to
/// show: a meal's on the review screen, or a day's on Today's food card.
/// Only ever what was eaten: never a target, a "left" or a comparison.
typedef FoodMacroTotals = ({double? protein, double? carbs, double? fat});

/// Whether [totals] has none of the three.
bool foodMacrosAreEmpty(FoodMacroTotals totals) =>
    totals.protein == null && totals.carbs == null && totals.fat == null;

/// Protein, carbs and fat as quiet glass chips ("Protein 26 g"), each with
/// its `ui_kit` swatch (`SteadyColors.protein`, `carbs`, `fat`), leaving
/// out what [totals] doesn't have; nothing at all when it has none.
///
/// Every number is labelled, so colour is never the only cue, and no chip
/// is ever coloured to judge (no red, no green, no "left").
class FoodMacroChips extends StatelessWidget {
  /// Creates the chips for [totals].
  const FoodMacroChips({required this.totals, this.semanticsPrefix, super.key});

  /// What to show.
  final FoodMacroTotals totals;

  /// Read before the chips by a screen reader ("Eaten today"), or `null`.
  final String? semanticsPrefix;

  @override
  Widget build(BuildContext context) {
    final chips = [
      if (totals.protein case final grams?)
        ('Protein', grams, context.steadyColors.protein),
      if (totals.carbs case final grams?)
        ('Carbs', grams, context.steadyColors.carbs),
      if (totals.fat case final grams?)
        ('Fat', grams, context.steadyColors.fat),
    ];
    if (chips.isEmpty) return const SizedBox.shrink();
    final texts = [
      for (final (label, grams, _) in chips) '$label ${foodGramsLabel(grams)}',
    ];
    final prefix = semanticsPrefix;
    return Semantics(
      label: prefix == null ? texts.join(', ') : '$prefix: ${texts.join(', ')}',
      excludeSemantics: true,
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final (i, (label, _, colour)) in chips.indexed)
            _MacroChip(
              key: Key('foodMacro$label'),
              text: texts[i],
              colour: colour,
            ),
        ],
      ),
    );
  }
}

/// One total in a glass pill, with its swatch.
class _MacroChip extends StatelessWidget {
  const _MacroChip({required this.text, required this.colour, super.key});

  final String text;
  final Color colour;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: context.steadyColors.glassControlFill,
      borderRadius: BorderRadius.circular(SteadyRadii.pill),
      border: Border.all(color: context.steadyColors.glassControlBorder),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          SizedBox.square(
            dimension: 8,
            child: DecoratedBox(
              decoration: BoxDecoration(color: colour, shape: BoxShape.circle),
            ),
          ),
          Text(
            text,
            style: TextStyle(
              fontFamilyFallback: SteadyType.fontFamilyFallback,
              fontSize: 13,
              color: context.steadyColors.textSecondary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    ),
  );
}
