import 'package:flutter/services.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_presentation/src/food_log_copy.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// The item [name], [amount], [kcal] and macros typed into a
/// [FoodItemForm], as a draft, or `null` when they aren't valid yet:
/// calories a whole number from [minKcal] to [foodItemMaxKcal], each macro
/// blank or from 0 to [foodItemMaxGrams], and a name when [nameRequired].
FoodItemDraft? foodItemDraftFrom({
  required String name,
  required String amount,
  required String kcal,
  required String protein,
  required String carbs,
  required String fat,
  required int minKcal,
  required bool nameRequired,
  required bool estimated,
}) {
  final calories = int.tryParse(kcal.trim());
  if (calories == null || calories < minKcal || calories > foodItemMaxKcal) {
    return null;
  }
  if (nameRequired && name.trim().isEmpty) return null;
  final grams = <double?>[];
  for (final text in [protein, carbs, fat]) {
    final trimmed = text.trim().replaceAll(',', '.');
    if (trimmed.isEmpty) {
      grams.add(null);
      continue;
    }
    final value = double.tryParse(trimmed);
    if (value == null ||
        !value.isFinite ||
        value < 0 ||
        value > foodItemMaxGrams) {
      return null;
    }
    grams.add(value);
  }
  String? text(String value) => value.trim().isEmpty ? null : value.trim();
  return FoodItemDraft(
    name: text(name),
    amount: text(amount),
    kcal: calories,
    proteinGrams: grams[0],
    carbsGrams: grams[1],
    fatGrams: grams[2],
    estimated: estimated,
  );
}

/// The fields for one food item: what it was, how much, calories, and
/// protein, carbs and fat. Calls [onChanged] with the draft on every change,
/// or `null` while it isn't valid ([foodItemDraftFrom]).
///
/// Used on the review screen (an item's ✎), by Add by hand, and to edit a
/// saved entry. [minKcal] is 0 on the review screen, where an item of 0
/// calories is shown but not saved, and [foodItemMinKcal] where it's saved
/// as it is.
class FoodItemForm extends StatefulWidget {
  /// Creates the fields, starting from [initial] (blank when `null`).
  const FoodItemForm({
    required this.onChanged,
    this.initial,
    this.minKcal = foodItemMinKcal,
    this.nameRequired = true,
    this.showAmount = true,
    this.estimated = false,
    this.autofocus = false,
    this.enabled = true,
    this.kcalBlank = false,
    super.key,
  });

  /// Where the fields start.
  final FoodItemDraft? initial;

  /// Whether calories start blank whatever [initial] says: a label whose
  /// calories couldn't be read (#239), left for the person to type.
  final bool kcalBlank;

  /// The draft after each change, or `null` while it isn't valid.
  final ValueChanged<FoodItemDraft?> onChanged;

  /// The fewest calories the field takes.
  final int minKcal;

  /// Whether a name is needed (adding by hand: no).
  final bool nameRequired;

  /// Whether the amount field shows.
  final bool showAmount;

  /// What the draft's `estimated` is.
  final bool estimated;

  /// Whether the first field takes the keyboard at once.
  final bool autofocus;

  /// Whether the fields can be typed in.
  final bool enabled;

  @override
  State<FoodItemForm> createState() => _FoodItemFormState();
}

class _FoodItemFormState extends State<FoodItemForm> {
  late final _name = TextEditingController(text: widget.initial?.name ?? '');
  late final _amount = TextEditingController(
    text: widget.initial?.amount ?? '',
  );
  late final _kcal = TextEditingController(
    text: widget.initial == null || widget.kcalBlank
        ? ''
        : '${widget.initial!.kcal}',
  );
  late final _protein = TextEditingController(
    text: _grams(widget.initial?.proteinGrams),
  );
  late final _carbs = TextEditingController(
    text: _grams(widget.initial?.carbsGrams),
  );
  late final _fat = TextEditingController(
    text: _grams(widget.initial?.fatGrams),
  );

  static String _grams(double? grams) => switch (grams) {
    null => '',
    final g when g == g.roundToDouble() => '${g.round()}',
    final g => '$g',
  };

  FoodItemDraft? get _draft => foodItemDraftFrom(
    name: _name.text,
    amount: _amount.text,
    kcal: _kcal.text,
    protein: _protein.text,
    carbs: _carbs.text,
    fat: _fat.text,
    minKcal: widget.minKcal,
    nameRequired: widget.nameRequired,
    estimated: widget.estimated,
  );

  bool get _kcalBad {
    final text = _kcal.text.trim();
    if (text.isEmpty) return false;
    final value = int.tryParse(text);
    return value == null || value < widget.minKcal || value > foodItemMaxKcal;
  }

  bool get _gramsBad => [_protein, _carbs, _fat].any((field) {
    final text = field.text.trim().replaceAll(',', '.');
    if (text.isEmpty) return false;
    final value = double.tryParse(text);
    return value == null || value < 0 || value > foodItemMaxGrams;
  });

  void _changed(String _) {
    setState(() {});
    widget.onChanged(_draft);
  }

  @override
  void dispose() {
    for (final field in [_name, _amount, _kcal, _protein, _carbs, _fat]) {
      field.dispose();
    }
    super.dispose();
  }

  Widget _field(
    String label,
    TextEditingController controller, {
    required Key key,
    TextInputType? keyboardType,
    List<TextInputFormatter>? formatters,
    bool autofocus = false,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 4,
    children: [
      Text(label, style: _labelStyle(context)),
      TextField(
        key: key,
        controller: controller,
        enabled: widget.enabled,
        autofocus: autofocus,
        keyboardType: keyboardType,
        inputFormatters: formatters,
        onChanged: _changed,
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    const grams = TextInputType.numberWithOptions(decimal: true);
    final gramsOnly = [FilteringTextInputFormatter.allow(RegExp('[0-9.,]'))];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        _field(
          widget.nameRequired
              ? FoodLogCopy.nameLabel
              : FoodLogCopy.nameOptionalLabel,
          _name,
          key: const Key('foodItemName'),
          autofocus: widget.autofocus,
        ),
        if (widget.showAmount)
          _field(
            FoodLogCopy.amountLabel,
            _amount,
            key: const Key('foodItemAmount'),
          ),
        _field(
          FoodLogCopy.caloriesLabel,
          _kcal,
          key: const Key('foodItemKcal'),
          keyboardType: TextInputType.number,
          formatters: [FilteringTextInputFormatter.digitsOnly],
        ),
        if (_kcalBad)
          Text(
            FoodLogCopy.caloriesRange(widget.minKcal),
            key: const Key('foodItemKcalRange'),
            style: context.steadyType.body,
          ),
        if (!widget.nameRequired)
          Text(FoodLogCopy.macrosOptional, style: _labelStyle(context)),
        Row(
          spacing: 8,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _field(
                FoodLogCopy.proteinLabel,
                _protein,
                key: const Key('foodItemProtein'),
                keyboardType: grams,
                formatters: gramsOnly,
              ),
            ),
            Expanded(
              child: _field(
                FoodLogCopy.carbsLabel,
                _carbs,
                key: const Key('foodItemCarbs'),
                keyboardType: grams,
                formatters: gramsOnly,
              ),
            ),
            Expanded(
              child: _field(
                FoodLogCopy.fatLabel,
                _fat,
                key: const Key('foodItemFat'),
                keyboardType: grams,
                formatters: gramsOnly,
              ),
            ),
          ],
        ),
        if (_gramsBad)
          Text(
            FoodLogCopy.gramsRange,
            key: const Key('foodItemGramsRange'),
            style: context.steadyType.body,
          ),
      ],
    );
  }

  static TextStyle _labelStyle(BuildContext context) => TextStyle(
    fontFamilyFallback: SteadyType.fontFamilyFallback,
    fontSize: 13,
    fontWeight: FontWeight.w500,
    color: context.steadyColors.textSecondary,
  );
}
