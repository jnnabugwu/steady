import 'package:flutter/services.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_presentation/src/food_log_copy.dart';
import 'package:food_log_presentation/src/food_log_flow.dart';
import 'package:food_log_presentation/src/label_steps.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// The amount step for a scanned product (#238): what Open Food Facts has
/// for it, then how much the person ate. By servings when a serving's
/// values are known, else by weight (grams, or mL for a drink); the whole
/// package when its size is known.
///
/// [onNext] gets the amount: the review comes next, so nothing is saved
/// here. [onScanAgain] opens the scanner again; `null` (a product found by
/// a search, #285) leaves that button out. Built from `shadcn_flutter` and
/// `ui_kit` only.
class ProductAmountStep extends StatefulWidget {
  /// Creates the step for [step].
  const ProductAmountStep({
    required this.step,
    required this.onNext,
    this.onScanAgain,
    super.key,
  });

  /// The product, and the amount last chosen.
  final FoodLogProductFound step;

  /// On to the review.
  final ValueChanged<FoodAmount> onNext;

  /// Opens the scanner again, or `null` for no button.
  final VoidCallback? onScanAgain;

  @override
  State<ProductAmountStep> createState() => _ProductAmountStepState();
}

class _ProductAmountStepState extends State<ProductAmountStep> {
  FoodProduct get _product => widget.step.product;

  late FoodAmount? _amount =
      widget.step.amount ??
      (_product.basis == ProductAmountBasis.servings
          ? const FoodAmount.servings(1)
          : null);

  late final _weight = TextEditingController(
    text: switch (widget.step.amount) {
      FoodAmountWeight(:final quantity) => _quantityText(quantity),
      _ => '',
    },
  );

  @override
  void dispose() {
    _weight.dispose();
    super.dispose();
  }

  static String _quantityText(double quantity) =>
      quantity == quantity.roundToDouble()
      ? '${quantity.round()}'
      : quantity.toStringAsFixed(1);

  /// The whole package, when its size is known and it's in Apple Health's
  /// range.
  bool get _packageOffered =>
      _savable(productFood(_product, const FoodAmount.package()));

  /// Whether Apple Health takes [food] as one item: 1 to 5,000 cal, each
  /// macro up to 1,000 g.
  static bool _savable(FoodItemDraft? food) =>
      food != null &&
      validateFoodItem(
            kcal: food.kcal,
            proteinGrams: food.proteinGrams,
            carbsGrams: food.carbsGrams,
            fatGrams: food.fatGrams,
          ) ==
          null;

  void _weightChanged(String text) {
    final quantity = double.tryParse(text.trim().replaceAll(',', '.'));
    setState(() {
      _amount = quantity == null ? null : FoodAmount.weight(quantity);
    });
  }

  @override
  Widget build(BuildContext context) {
    final product = _product;
    final byServings = product.basis == ProductAmountBasis.servings;
    final values = byServings ? product.serving! : product.per100!;
    final amount = _amount;
    final food = amount == null ? null : productFood(product, amount);
    final valid = _savable(food);
    // Worked out, with calories, but past Health's per-item limits.
    final tooMuch = food != null && food.kcal >= foodItemMinKcal && !valid;
    final packageChosen = amount is FoodAmountPackage;
    final notRecorded = FoodLogCopy.productNotRecorded(values);
    final package = product.packageQuantity;
    return ListView(
      key: const Key('productStep'),
      padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
      children: [
        Semantics(
          header: true,
          child: Text(
            product.displayName ?? FoodLogCopy.unnamedFood,
            key: const Key('productName'),
            style: context.steadyType.cardTitle,
          ),
        ),
        const SizedBox(height: 4),
        Text(FoodLogCopy.barcode(product.code), style: _caption(context)),
        const SizedBox(height: 14),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 6,
            children: [
              Text(
                byServings
                    ? FoodLogCopy.perServingOf(product.servingSize)
                    : FoodLogCopy.per100(product.unit),
                style: _caption(context),
              ),
              Text(
                FoodLogCopy.productValues(values),
                key: const Key('productValues'),
                style: context.steadyType.body.copyWith(
                  color: context.steadyColors.textPrimary,
                ),
              ),
              if (notRecorded.isNotEmpty)
                Text(
                  notRecorded,
                  key: const Key('productNotRecorded'),
                  style: _caption(context),
                ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Semantics(
          header: true,
          child: Text(FoodLogCopy.howMuch, style: context.steadyType.cardTitle),
        ),
        const SizedBox(height: 10),
        if (packageChosen && package != null) ...[
          Text(
            FoodLogCopy.wholeProductChosen(
              package,
              product.unit,
              byServings ? product.servingsPerPackage : null,
            ),
            key: const Key('productPackageChosen'),
            style: context.steadyType.body.copyWith(
              color: context.steadyColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: OutlineButton(
              key: const Key('productChooseAmount'),
              onPressed: () => setState(
                () =>
                    _amount = byServings ? const FoodAmount.servings(1) : null,
              ),
              child: const Text(FoodLogCopy.chooseAmountInstead),
            ),
          ),
        ] else if (byServings)
          ServingsPicker(
            servings: switch (amount) {
              FoodAmountServings(:final servings) => servings,
              _ => 1,
            },
            onChanged: (servings) => setState(
              () => _amount = FoodAmount.servings(
                servings.clamp(minFoodServings, maxFoodServings),
              ),
            ),
          )
        else
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 4,
            children: [
              Text(
                FoodLogCopy.amountIn(product.unit),
                style: _fieldLabel(context),
              ),
              TextField(
                key: const Key('productWeight'),
                controller: _weight,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp('[0-9.,]')),
                ],
                onChanged: _weightChanged,
              ),
            ],
          ),
        if (_packageOffered && package != null && !packageChosen) ...[
          const SizedBox(height: 10),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: OutlineButton(
              key: const Key('productWholePackage'),
              onPressed: () => setState(() {
                _amount = const FoodAmount.package();
                _weight.clear();
              }),
              child: Text(FoodLogCopy.wholeProduct(package, product.unit)),
            ),
          ),
        ],
        if (valid || tooMuch) ...[
          const SizedBox(height: 14),
          Text(
            tooMuch
                ? FoodLogCopy.productTooMuch
                : FoodLogCopy.servingsTotal(food!.kcal),
            key: const Key('productTotal'),
            style: context.steadyType.body.copyWith(
              color: context.steadyColors.textPrimary,
            ),
          ),
        ],
        const SizedBox(height: 24),
        SizedBox(
          height: 52,
          child: PrimaryButton(
            key: const Key('productNext'),
            onPressed: valid ? () => widget.onNext(amount!) : null,
            child: const Center(child: Text(FoodLogCopy.next)),
          ),
        ),
        const SizedBox(height: 4),
        if (widget.onScanAgain case final scanAgain?)
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: GhostButton(
                key: const Key('productScanAgain'),
                onPressed: scanAgain,
                child: const Text(FoodLogCopy.scanAgain),
              ),
            ),
          ),
        const SizedBox(height: 12),
        Text(
          FoodLogCopy.productCredit,
          key: const Key('productCredit'),
          textAlign: TextAlign.center,
          style: _caption(context),
        ),
      ],
    );
  }
}

/// A barcode gave nothing to log (#238): why, with Read the label and
/// Describe it, and Scan again (or Try again, for a lookup that failed;
/// Open Settings, for the camera). Reached from a search (#285), there's
/// no Scan again ([onScanAgain] `null`).
class ProductMissingCard extends StatelessWidget {
  /// Creates the card.
  const ProductMissingCard({
    required this.missing,
    required this.onReadLabel,
    required this.onDescribe,
    required this.onTryAgain,
    required this.onOpenSettings,
    this.onScanAgain,
    super.key,
  });

  /// Why.
  final FoodLogProductMissing missing;

  /// Reads the Nutrition Facts label instead (#239).
  final VoidCallback onReadLabel;

  /// Describes it instead.
  final VoidCallback onDescribe;

  /// Opens the scanner again, or `null` for no button.
  final VoidCallback? onScanAgain;

  /// Looks the same barcode up again.
  final VoidCallback onTryAgain;

  /// Opens the Settings app (the camera's switch).
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final failure = missing.failure;
    return ListView(
      key: const Key('productMissingScreen'),
      padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
      children: [
        GlassCard(
          key: const Key('productProblem'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 14,
            children: [
              if (missing.product?.displayName case final name?)
                Text(name, style: context.steadyType.cardTitle),
              Text(
                FoodLogCopy.productProblem(missing),
                key: const Key('productProblemText'),
                style: context.steadyType.body.copyWith(
                  color: context.steadyColors.textPrimary,
                ),
              ),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  switch (failure) {
                    ProductLookupFailure() => PrimaryButton(
                      key: const Key('productTryAgain'),
                      onPressed: onTryAgain,
                      child: const Text(FoodLogCopy.tryAgain),
                    ),
                    FoodCameraDeniedFailure() => PrimaryButton(
                      key: const Key('productOpenSettings'),
                      onPressed: onOpenSettings,
                      child: const Text(FoodLogCopy.openSettings),
                    ),
                    _ => PrimaryButton(
                      key: const Key('productReadLabel'),
                      onPressed: onReadLabel,
                      child: const Text(FoodLogCopy.readTheLabel),
                    ),
                  },
                  if (failure is ProductLookupFailure)
                    OutlineButton(
                      key: const Key('productReadLabel'),
                      onPressed: onReadLabel,
                      child: const Text(FoodLogCopy.readTheLabel),
                    ),
                  OutlineButton(
                    key: const Key('productDescribe'),
                    onPressed: onDescribe,
                    child: const Text(FoodLogCopy.describeIt),
                  ),
                  if (onScanAgain case final scanAgain?
                      when failure is! FoodCameraDeniedFailure &&
                          failure is! FoodCameraUnavailableFailure)
                    GhostButton(
                      key: const Key('productScanAgain'),
                      onPressed: scanAgain,
                      child: const Text(FoodLogCopy.scanAgain),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// While the scanner is up, or the barcode is looked up: the bar, and the
/// amount step's shape as a skeleton.
class ProductLookingUp extends StatelessWidget {
  /// Creates it; [lookingUp] once there's a barcode.
  const ProductLookingUp({required this.lookingUp, super.key});

  /// Whether a barcode is being looked up (else the scanner is up).
  final bool lookingUp;

  @override
  Widget build(BuildContext context) => ListView(
    key: const Key('productLookingUp'),
    padding: const EdgeInsets.fromLTRB(22, 28, 22, 24),
    children: [
      if (lookingUp)
        Text(
          FoodLogCopy.lookingUpText,
          textAlign: TextAlign.center,
          style: context.steadyType.body.copyWith(
            color: context.steadyColors.textPrimary,
          ),
        ),
      const SizedBox(height: 22),
      SteadyLoading(
        loading: true,
        label: lookingUp ? FoodLogCopy.lookingUp : FoodLogCopy.scanning,
        skeleton: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 14,
          children: [
            SteadySkeleton.line(widthFactor: 0.6),
            SteadySkeleton.line(widthFactor: 0.35),
            SteadySkeleton.box(width: double.infinity, height: 64),
            SteadySkeleton.box(width: double.infinity, height: 40),
          ],
        ),
      ),
    ],
  );
}

TextStyle _caption(BuildContext context) => TextStyle(
  fontFamilyFallback: SteadyType.fontFamilyFallback,
  fontSize: 13,
  color: context.steadyColors.textMuted,
);

TextStyle _fieldLabel(BuildContext context) => TextStyle(
  fontFamilyFallback: SteadyType.fontFamilyFallback,
  fontSize: 13,
  fontWeight: FontWeight.w500,
  color: context.steadyColors.textSecondary,
);
