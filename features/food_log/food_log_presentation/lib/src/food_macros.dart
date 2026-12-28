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
      if (totals.protein case final grams?) ('Protein', grams),
      if (totals.carbs case final grams?) ('Carbs', grams),
      if (totals.fat case final grams?) ('Fat', grams),
    ];
    if (chips.isEmpty) return const SizedBox.shrink();
    final texts = [
      for (final (label, grams) in chips) '$label ${foodGramsLabel(grams)}',
    ];
    final prefix = semanticsPrefix;
    return Semantics(
      label: prefix == null ? texts.join(', ') : '$prefix: ${texts.join(', ')}',
      excludeSemantics: true,
      child: Text(
        texts.join(', '),
        style: context.steadyType.body.copyWith(
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}
