import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_presentation/src/food_item_form.dart';
import 'package:food_log_presentation/src/food_log_copy.dart';
import 'package:food_log_presentation/src/food_log_flow.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// The label step (#239): what was read from the Nutrition Facts panel, per
/// serving, for the person to check and fill in (anything Steady couldn't
/// read starts blank, and says so), then how many servings they ate.
///
/// [onNext] gets the per-serving numbers and the servings: the review comes
/// next, so nothing is saved here. [onReadAgain] opens the camera again.
/// Built from `shadcn_flutter` and `ui_kit` only.
class LabelServingsStep extends StatefulWidget {
  /// Creates the step for [step].
  const LabelServingsStep({
    required this.step,
    required this.onNext,
    required this.onReadAgain,
    super.key,
  });

  /// What was read, and the person's numbers if they're back from review.
  final FoodLogLabelRead step;

  /// On to the review.
  final void Function(FoodItemDraft perServing, double servings) onNext;

  /// Opens the camera again.
  final VoidCallback onReadAgain;

  @override
  State<LabelServingsStep> createState() => _LabelServingsStepState();
}

class _LabelServingsStepState extends State<LabelServingsStep> {
  late FoodItemDraft? _perServing = _initial;
  late double _servings = widget.step.servings;

  NutritionLabel get _label => widget.step.label;

  /// The fields' start: the person's numbers, else the label's. Valid only
  /// when calories were read (and are in Apple Health's range).
  FoodItemDraft? get _initial {
    if (widget.step.perServing case final draft?) return draft;
    final kcal = _label.kcal;
    final draft = FoodItemDraft(
      kcal: kcal ?? 0,
      proteinGrams: _label.proteinGrams,
      carbsGrams: _label.carbsGrams,
      fatGrams: _label.fatGrams,
    );
    if (kcal == null) return null;
    return validateFoodItem(
              kcal: draft.kcal,
              proteinGrams: draft.proteinGrams,
              carbsGrams: draft.carbsGrams,
              fatGrams: draft.fatGrams,
            ) ==
            null
        ? draft
        : null;
  }

  void _setServings(double servings) => setState(
    () => _servings = servings.clamp(minFoodServings, maxFoodServings),
  );

  @override
  Widget build(BuildContext context) {
    final unread = widget.step.perServing == null
        ? _label.unread
        : const <NutritionLabelField>[];
    final perServing = _perServing;
    final total = perServing == null
        ? null
        : foodForServings(perServing, servings: _servings);
    // Health takes up to 5,000 cal and 1,000 g of each macro per item.
    final tooMuch =
        total != null &&
        validateFoodItem(
              kcal: total.kcal,
              proteinGrams: total.proteinGrams,
              carbsGrams: total.carbsGrams,
              fatGrams: total.fatGrams,
            ) !=
            null;
    final whole = _label.servingsPerContainer;
    final formStart =
        widget.step.perServing ??
        FoodItemDraft(
          kcal: _label.kcal ?? 0,
          proteinGrams: _label.proteinGrams,
          carbsGrams: _label.carbsGrams,
          fatGrams: _label.fatGrams,
        );
    return ListView(
      key: const Key('labelStep'),
      padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
      children: [
        Semantics(
          header: true,
          child: Text(
            FoodLogCopy.perServing,
            style: context.steadyType.cardTitle,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          FoodLogCopy.servingSize(_label.servingSize),
          key: const Key('labelServingSize'),
          style: _caption(context),
        ),
        if (unread.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            FoodLogCopy.unreadFields(unread),
            key: const Key('labelUnread'),
            style: context.steadyType.body.copyWith(
              color: context.steadyColors.textPrimary,
            ),
          ),
        ],
        const SizedBox(height: 14),
        FoodItemForm(
          initial: formStart,
          kcalBlank: widget.step.perServing == null && _label.kcal == null,
          nameRequired: false,
          showAmount: false,
          onChanged: (draft) => setState(() => _perServing = draft),
        ),
        const SizedBox(height: 24),
        Semantics(
          header: true,
          child: Text(
            FoodLogCopy.howManyServings,
            style: context.steadyType.cardTitle,
          ),
        ),
        const SizedBox(height: 10),
        ServingsPicker(servings: _servings, onChanged: _setServings),
        if (whole != null &&
            whole >= minFoodServings &&
            whole <= maxFoodServings) ...[
          const SizedBox(height: 10),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: OutlineButton(
              key: const Key('labelWholePackage'),
              onPressed: () => _setServings(whole),
              child: Text(FoodLogCopy.wholePackage(whole)),
            ),
          ),
        ],
        if (total != null) ...[
          const SizedBox(height: 14),
          Text(
            tooMuch
                ? FoodLogCopy.tooMuchForOneItem
                : FoodLogCopy.servingsTotal(total.kcal),
            key: const Key('labelTotal'),
            style: context.steadyType.body.copyWith(
              color: context.steadyColors.textPrimary,
            ),
          ),
        ],
        const SizedBox(height: 24),
        SizedBox(
          height: 52,
          child: PrimaryButton(
            key: const Key('labelNext'),
            onPressed: perServing == null || tooMuch
                ? null
                : () => widget.onNext(perServing, _servings),
            child: const Center(child: Text(FoodLogCopy.next)),
          ),
        ),
        const SizedBox(height: 4),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: GhostButton(
              key: const Key('labelReadAgain'),
              onPressed: widget.onReadAgain,
              child: const Text(FoodLogCopy.readAgain),
            ),
          ),
        ),
      ],
    );
  }
}

/// How many servings: − and + in halves, from [minFoodServings] to
/// [maxFoodServings], with the count between ("1½ servings").
class ServingsPicker extends StatelessWidget {
  /// Creates the picker.
  const ServingsPicker({
    required this.servings,
    required this.onChanged,
    super.key,
  });

  /// The count shown.
  final double servings;

  /// The new count.
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final halves = servings * 2;
    final fewer = halves.ceil() > 1 ? (halves.ceil() - 1) / 2 : null;
    final more = (halves.floor() + 1) / 2;
    return Row(
      spacing: 16,
      children: [
        Semantics(
          label: FoodLogCopy.fewerServings,
          button: true,
          excludeSemantics: true,
          child: IconButton.outline(
            key: const Key('servingsFewer'),
            icon: const Icon(LucideIcons.minus),
            onPressed: fewer == null ? null : () => onChanged(fewer),
          ),
        ),
        Semantics(
          liveRegion: true,
          child: Text(
            FoodLogCopy.servings(servings),
            key: const Key('servingsValue'),
            style: context.steadyType.body.copyWith(
              color: context.steadyColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Semantics(
          label: FoodLogCopy.moreServings,
          button: true,
          excludeSemantics: true,
          child: IconButton.outline(
            key: const Key('servingsMore'),
            icon: const Icon(LucideIcons.plus),
            onPressed: more > maxFoodServings ? null : () => onChanged(more),
          ),
        ),
      ],
    );
  }
}

/// The label couldn't be read (#239): why ([failure], or `null` for no
/// panel found), with Try again (or Open Settings, for the camera) and Add
/// by hand.
class LabelUnreadCard extends StatelessWidget {
  /// Creates the card.
  const LabelUnreadCard({
    required this.failure,
    required this.onTryAgain,
    required this.onAddByHand,
    required this.onOpenSettings,
    super.key,
  });

  /// Why, or `null` for no panel found.
  final FoodCameraFailure? failure;

  /// Opens the camera again.
  final VoidCallback onTryAgain;

  /// The free path, by hand.
  final VoidCallback onAddByHand;

  /// Opens the Settings app (the camera's switch).
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) => ListView(
    key: const Key('labelUnreadScreen'),
    padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
    children: [
      GlassCard(
        key: const Key('labelProblem'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 14,
          children: [
            Text(
              FoodLogCopy.labelProblem(failure),
              key: const Key('labelProblemText'),
              style: context.steadyType.body.copyWith(
                color: context.steadyColors.textPrimary,
              ),
            ),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                switch (failure) {
                  FoodCameraDeniedFailure() => PrimaryButton(
                    key: const Key('labelOpenSettings'),
                    onPressed: onOpenSettings,
                    child: const Text(FoodLogCopy.openSettings),
                  ),
                  FoodCameraUnavailableFailure() => const SizedBox.shrink(),
                  _ => PrimaryButton(
                    key: const Key('labelTryAgain'),
                    onPressed: onTryAgain,
                    child: const Text(FoodLogCopy.tryAgain),
                  ),
                },
                OutlineButton(
                  key: const Key('labelAddByHand'),
                  onPressed: onAddByHand,
                  child: const Text(FoodLogCopy.addByHand),
                ),
              ],
            ),
          ],
        ),
      ),
    ],
  );
}

/// While the camera is up and its photo is read: the bar, and the label
/// step's fields as a skeleton.
class LabelReading extends StatelessWidget {
  /// Creates it.
  const LabelReading({super.key});

  @override
  Widget build(BuildContext context) => ListView(
    key: const Key('labelReading'),
    padding: const EdgeInsets.fromLTRB(22, 28, 22, 24),
    children: [
      Text(
        FoodLogCopy.readingLabelText,
        textAlign: TextAlign.center,
        style: context.steadyType.body.copyWith(
          color: context.steadyColors.textPrimary,
        ),
      ),
      const SizedBox(height: 22),
      SteadyLoading(
        loading: true,
        label: FoodLogCopy.readingLabel,
        skeleton: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 14,
          children: [
            const SteadySkeleton.line(widthFactor: 0.35),
            const SteadySkeleton.line(widthFactor: 0.55),
            for (var i = 0; i < 3; i++)
              const SteadySkeleton.box(width: double.infinity, height: 40),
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
