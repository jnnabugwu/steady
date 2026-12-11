import 'dart:async';

import 'package:failures/failures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_presentation/src/food_format.dart';
import 'package:food_log_presentation/src/food_item_form.dart';
import 'package:food_log_presentation/src/food_log_copy.dart';
import 'package:food_log_presentation/src/food_log_flow.dart';
import 'package:food_log_presentation/src/label_steps.dart';
import 'package:food_log_presentation/src/meal_dictation.dart';
import 'package:food_log_presentation/src/meal_time.dart';
import 'package:food_log_presentation/src/product_steps.dart';
import 'package:food_log_presentation/src/providers.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// Where Log food opens.
enum FoodLogStart {
  /// "What did you eat?": type or say it, then Estimate.
  describe,

  /// Add by hand: a name (optional), calories, and the macros (optional).
  byHand,

  /// Read a label (#239): the camera opens at once, and closing it without
  /// a photo closes the screen.
  label,

  /// Scan a barcode (#238): the scanner opens at once, and closing it
  /// without a scan closes the screen.
  barcode,
}

/// The estimate's stages for the bar: the meal recorded on the iPhone, then
/// the wait on the estimate (which eases, never reaching the end until it's
/// back). Real stages only (`docs/ux_practices.md`).
const foodEstimateStages = SteadyStagedProgress([0.15, 1]);

/// Log food (issue #202): describe a meal (typed, or said on the iPhone),
/// let Steady estimate it, check and change every item, and save it to
/// Apple Health; or add it by hand, free.
///
/// Knows nothing about routing or the subscription's screens (CLAUDE.md
/// §5); the app wires each callback:
///
/// - [onUnlockRequested] before every estimate: the paywall while not
///   subscribed, then the food-estimate consent (`unlockFoodEstimate`).
///   `true` to go on.
/// - [onSubscribeRequested] when the proxy said there's no subscription
///   that counts (a lapse the store hadn't shown): read the status again,
///   then the paywall. `true` once subscribed; the estimate runs again.
/// - [onHealthWriteRequested] before every save: Apple Health's write
///   permission, asked the first time.
/// - [onOpenSettings] when Steady may not write to Health.
/// - [onSaved] once food is in Apple Health; [onClosed] from ✕.
/// - [onOpenSettings] also when Steady may not use the camera (#239).
///
/// Read a label ([FoodLogStart.label], #239) is free: the camera and Vision
/// on the iPhone, then the label step (per serving, then how many
/// servings), then the same review. Nothing goes to Steady's server or
/// Anthropic.
///
/// Scan a barcode ([FoodLogStart.barcode], #238) is free too: VisionKit on
/// the iPhone, then Open Food Facts (the barcode's number plus the
/// request's usual metadata: a User-Agent naming Steady, and the IP address
/// any server sees; no account or identifier),
/// the amount step, and the same review, credited "Product data: Open Food
/// Facts". A barcode with nothing to log offers Read the label and
/// Describe it.
///
/// [needsSubscription] shows the Subscription badge under Estimate,
/// beside a line saying it's part of the subscription. Speaking and adding
/// by hand are free.
///
/// Built from `shadcn_flutter` and `ui_kit` only. Every number is "about"
/// until changed; a low-confidence item says "rough guess" in muted text;
/// no targets, no "remaining", no red or green.
class FoodLogModule extends ConsumerStatefulWidget {
  /// Creates Log food, opening at [start].
  const FoodLogModule({
    required this.onUnlockRequested,
    required this.onSubscribeRequested,
    required this.onHealthWriteRequested,
    required this.onOpenSettings,
    required this.onSaved,
    required this.onClosed,
    this.start = FoodLogStart.describe,
    this.needsSubscription = false,
    this.photosAvailable = false,
    this.calAiNote = false,
    super.key,
  });

  /// Where it opens.
  final FoodLogStart start;

  /// Whether this Apple Account has no active subscription, as the store
  /// last said.
  final bool needsSubscription;

  /// Whether Snap a photo exists in this build (#230). Until it does, the
  /// described-limit copy doesn't offer it ("Adding by hand still works.").
  final bool photosAvailable;

  /// Whether to say "Already in Cal AI? No need to log it here too." under
  /// the question: for people who answered Cal AI on onboarding screen 2,
  /// since logging the same meal in both counts it twice.
  final bool calAiNote;

  /// The paywall (while not subscribed), then consent. `true` to estimate.
  final Future<bool> Function() onUnlockRequested;

  /// The paywall after the proxy found no subscription. `true` once
  /// subscribed.
  final Future<bool> Function() onSubscribeRequested;

  /// Apple Health's write permission, asked the first time.
  final FoodWriteAccessRequest onHealthWriteRequested;

  /// Opens the Settings app.
  final VoidCallback onOpenSettings;

  /// Called once food is saved to Apple Health.
  final VoidCallback onSaved;

  /// Called from ✕ (and Back from Add by hand when it opened there).
  final VoidCallback onClosed;

  /// Keeps the screen phone-width on a wide window.
  static const double maxWidth = 480;

  @override
  ConsumerState<FoodLogModule> createState() => _FoodLogModuleState();
}

class _FoodLogModuleState extends ConsumerState<FoodLogModule> {
  final _words = TextEditingController();
  final _wordsFocus = FocusNode();
  var _spoken = false;
  var _listening = false;
  var _unlocking = false;

  /// The review row being edited, [_newItem] for an added one, or `null`.
  int? _editing;
  FoodItemDraft? _editDraft;
  static const _newItem = -1;

  /// Whether the person chose Describe it after a barcode (#238): until
  /// then, a screen opened at the scanner shows the scanner's bar, not the
  /// words.
  var _describing = false;

  /// Add by hand's fields.
  FoodItemDraft? _byHand;
  DateTime? _byHandAt;

  @override
  void initState() {
    super.initState();
    if (widget.start == FoodLogStart.byHand) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ref.read(foodLogFlowProvider.notifier).startAddingByHand();
      });
    }
    if (widget.start == FoodLogStart.label) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_readLabel());
      });
    }
    if (widget.start == FoodLogStart.barcode) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_scanBarcode());
      });
    }
  }

  @override
  void dispose() {
    _words.dispose();
    _wordsFocus.dispose();
    super.dispose();
  }

  FoodLogFlow get _flow => ref.read(foodLogFlowProvider.notifier);

  /// Opened at the scanner, and the person hasn't chosen to describe it.
  bool get _openedAtScanner =>
      widget.start == FoodLogStart.barcode && !_describing;

  DateTime get _now => ref.read(foodLogClockProvider)();

  String get _locale =>
      View.of(context).platformDispatcher.locale.toLanguageTag();

  Future<void> _estimate() async {
    if (_unlocking) return;
    setState(() => _unlocking = true);
    final unlocked = await widget.onUnlockRequested();
    if (!mounted) return;
    setState(() => _unlocking = false);
    // Only from the words: the person may have moved on meanwhile.
    if (!unlocked || ref.read(foodLogFlowProvider) is! FoodLogDescribing) {
      return;
    }
    _wordsFocus.unfocus();
    await _flow.estimateMeal(_words.text, locale: _locale, spoken: _spoken);
  }

  /// The camera, then the label step. Closing the camera without a photo
  /// goes back where it was: out of the screen, when it opened at the
  /// camera.
  Future<void> _readLabel() async {
    final read = await _flow.readLabel();
    if (!mounted || read) return;
    if (widget.start == FoodLogStart.label &&
        ref.read(foodLogFlowProvider) is FoodLogDescribing) {
      widget.onClosed();
    }
  }

  /// The scanner, then the lookup and the amount step. Closing the scanner
  /// without a scan goes back where it was: out of the screen, when it
  /// opened at the scanner.
  Future<void> _scanBarcode() async {
    final scanned = await _flow.scanBarcode();
    if (!mounted || scanned) return;
    if (widget.start == FoodLogStart.barcode &&
        !_describing &&
        ref.read(foodLogFlowProvider) is FoodLogDescribing) {
      widget.onClosed();
    }
  }

  void _describeInstead() {
    setState(() => _describing = true);
    _flow.describeInstead();
  }

  Future<void> _subscribeThenEstimate() async {
    if (_unlocking) return;
    setState(() => _unlocking = true);
    final subscribed = await widget.onSubscribeRequested();
    if (!mounted) return;
    setState(() => _unlocking = false);
    if (subscribed) await _estimate();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(foodLogFlowProvider, (previous, next) {
      if (next is FoodLogSaved && previous is! FoodLogSaved) widget.onSaved();
      if (next is FoodLogAddingByHand && previous is! FoodLogAddingByHand) {
        _byHand = null;
        _byHandAt = _now;
      }
      if (next is FoodLogReviewing && previous is! FoodLogReviewing) {
        _editing = null;
      }
      // Leaving the words disposes the mic, which cancels any listening.
      if (next is! FoodLogDescribing) _listening = false;
    });
    final state = ref.watch(foodLogFlowProvider);

    final title = switch (state) {
      FoodLogReviewing() => FoodLogCopy.review,
      FoodLogAddingByHand() => FoodLogCopy.addByHand,
      FoodLogReadingLabel() || FoodLogLabelUnread() => FoodLogCopy.readALabel,
      FoodLogLabelRead() => FoodLogCopy.fromTheLabel,
      FoodLogScanning() || FoodLogProductMissing() => FoodLogCopy.scanABarcode,
      FoodLogProductFound() => FoodLogCopy.fromOpenFoodFacts,
      // Opened at the camera: nothing of Log food's words shows under it.
      FoodLogDescribing() when widget.start == FoodLogStart.label =>
        FoodLogCopy.readALabel,
      FoodLogDescribing() when _openedAtScanner => FoodLogCopy.scanABarcode,
      _ => FoodLogCopy.title,
    };
    // Back to the words from the review, or from Add by hand when it was
    // reached from them; ✕ everywhere else.
    final back = switch (state) {
      FoodLogReviewing() => _flow.backToWords,
      FoodLogAddingByHand() when widget.start != FoodLogStart.byHand =>
        _flow.backToWords,
      _ => null as VoidCallback?,
    };
    final saving = switch (state) {
      FoodLogReviewing(:final saving) ||
      FoodLogAddingByHand(:final saving) => saving,
      _ => false,
    };

    return Scaffold(
      headers: [
        AppBar(
          title: Text(title),
          leading: [
            if (back == null)
              Semantics(
                label: 'Close',
                button: true,
                excludeSemantics: true,
                child: IconButton.ghost(
                  key: const Key('foodLogClose'),
                  icon: const Icon(LucideIcons.x),
                  onPressed: saving ? null : widget.onClosed,
                ),
              )
            else
              Semantics(
                label: FoodLogCopy.back,
                button: true,
                excludeSemantics: true,
                child: IconButton.ghost(
                  key: const Key('foodLogBack'),
                  icon: const Icon(LucideIcons.chevronLeft),
                  onPressed: saving ? null : back,
                ),
              ),
          ],
        ),
      ],
      child: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: FoodLogModule.maxWidth),
            child: switch (state) {
              // Opened at the camera: the reading's bar until it's back.
              FoodLogDescribing() when widget.start == FoodLogStart.label =>
                const LabelReading(),
              FoodLogDescribing() when _openedAtScanner =>
                const ProductLookingUp(lookingUp: false),
              FoodLogDescribing(:final problem) => _describe(problem),
              FoodLogEstimating() => _estimating(),
              final FoodLogReviewing review => _review(review),
              final FoodLogAddingByHand byHand => _addByHand(byHand),
              FoodLogReadingLabel() => const LabelReading(),
              final FoodLogLabelRead step => LabelServingsStep(
                key: ValueKey(step),
                step: step,
                onNext: _flow.chooseLabelServings,
                onReadAgain: () => unawaited(_readLabel()),
              ),
              FoodLogLabelUnread(:final failure) => LabelUnreadCard(
                failure: failure,
                onTryAgain: () => unawaited(_readLabel()),
                onAddByHand: _flow.startAddingByHand,
                onOpenSettings: widget.onOpenSettings,
              ),
              FoodLogScanning(:final barcode) => ProductLookingUp(
                lookingUp: barcode != null,
              ),
              final FoodLogProductFound step => ProductAmountStep(
                key: ValueKey(step),
                step: step,
                onNext: _flow.chooseProductAmount,
                onScanAgain: () => unawaited(_scanBarcode()),
              ),
              final FoodLogProductMissing missing => ProductMissingCard(
                missing: missing,
                onReadLabel: () => unawaited(_readLabel()),
                onDescribe: _describeInstead,
                onScanAgain: () => unawaited(_scanBarcode()),
                onTryAgain: () => unawaited(_flow.retryProductLookup()),
                onOpenSettings: widget.onOpenSettings,
              ),
              // Saved: the app closes the screen (onSaved); until it does,
              // nothing changes under the person's finger.
              FoodLogSaved() => const SizedBox.shrink(),
            },
          ),
        ),
      ),
    );
  }

  // Describe.

  Widget _describe(FoodLogEstimateProblem? problem) {
    final recognizer = ref.watch(foodSpeechRecognizerProvider);
    final hasWords = _words.text.trim().isNotEmpty;
    return ListView(
      key: const Key('foodLogDescribe'),
      padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
      children: [
        Semantics(
          header: true,
          child: const Text(FoodLogCopy.prompt, style: SteadyType.headline),
        ),
        if (widget.calAiNote) ...[
          const SizedBox(height: 6),
          const Text(
            FoodLogCopy.alreadyInCalAi,
            key: Key('foodLogCalAiNote'),
            style: _caption,
          ),
        ],
        const SizedBox(height: 14),
        TextField(
          key: const Key('foodLogWords'),
          controller: _words,
          focusNode: _wordsFocus,
          placeholder: const Text(FoodLogCopy.placeholder),
          minLines: 3,
          maxLines: 6,
          maxLength: foodEstimateMaxTextChars,
          maxLengthEnforcement: MaxLengthEnforcement.enforced,
          enabled: !_listening,
          textCapitalization: TextCapitalization.sentences,
          onChanged: (text) => setState(() {
            // Cleared: what comes next is typed, unless spoken again.
            if (text.trim().isEmpty) _spoken = false;
          }),
        ),
        if (recognizer != null) ...[
          const SizedBox(height: 18),
          MealDictation(
            recognizer: recognizer,
            currentText: () => _words.text,
            enabled: !_unlocking,
            onText: (text) => setState(() {
              _words.value = TextEditingValue(
                text: text,
                selection: TextSelection.collapsed(offset: text.length),
              );
              _spoken = true;
            }),
            onListeningChanged: (listening) =>
                setState(() => _listening = listening),
          ),
        ],
        if (problem != null) ...[
          const SizedBox(height: 18),
          _problemCard(problem),
        ],
        const SizedBox(height: 24),
        SizedBox(
          height: 52,
          child: PrimaryButton(
            key: const Key('foodLogEstimate'),
            onPressed: hasWords && !_listening && !_unlocking
                ? () => unawaited(_estimate())
                : null,
            child: const Center(child: Text(FoodLogCopy.estimate)),
          ),
        ),
        if (widget.needsSubscription) ...[
          const SizedBox(height: 10),
          // Beside the line, not on the teal button, where its teal text
          // wouldn't read.
          const Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              PaidBadge(),
              Text(
                FoodLogCopy.estimateIsPaid,
                key: Key('foodLogEstimateIsPaid'),
                textAlign: TextAlign.center,
                style: _caption,
              ),
            ],
          ),
        ],
        const SizedBox(height: 4),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: GhostButton(
              key: const Key('foodLogByHandInstead'),
              onPressed: _listening || _unlocking
                  ? null
                  : _flow.startAddingByHand,
              child: const Text(FoodLogCopy.addByHandInstead),
            ),
          ),
        ),
      ],
    );
  }

  Widget _problemCard(FoodLogEstimateProblem problem) {
    final failure = problem.failure;
    final byHand = OutlineButton(
      key: const Key('foodLogProblemByHand'),
      onPressed: _unlocking ? null : _flow.startAddingByHand,
      child: const Text(FoodLogCopy.addByHand),
    );
    final retry = PrimaryButton(
      key: const Key('foodLogProblemRetry'),
      onPressed: () => unawaited(_estimate()),
      child: const Text(FoodLogCopy.tryAgain),
    );
    final actions = <Widget>[
      ...switch (failure) {
        _ when problem.notRecorded => [retry],
        null ||
        FoodEstimateRefusalFailure() ||
        FoodEstimateBadRequestFailure() => [
          PrimaryButton(
            key: const Key('foodLogProblemEdit'),
            onPressed: () {
              _flow.dismissProblem();
              _wordsFocus.requestFocus();
            },
            child: const Text(FoodLogCopy.editWords),
          ),
        ],
        FoodEstimateOfflineFailure() || FoodEstimateServerFailure() => [retry],
        FoodEstimateNotSubscribedFailure() => [
          PrimaryButton(
            key: const Key('foodLogProblemSeePlans'),
            onPressed: () => unawaited(_subscribeThenEstimate()),
            child: const Text(FoodLogCopy.seePlans),
          ),
        ],
        FoodEstimateConsentNotGivenFailure() => [
          PrimaryButton(
            key: const Key('foodLogProblemTurnOn'),
            onPressed: () => unawaited(_estimate()),
            child: const Text(FoodLogCopy.turnOn),
          ),
        ],
        _ => const <Widget>[],
      },
      byHand,
    ];
    return GlassCard(
      key: const Key('foodLogProblem'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          Text(
            problem.notRecorded
                ? FoodLogCopy.notRecorded
                : FoodLogCopy.estimateProblem(
                    failure,
                    otherLimitReached: !widget.photosAvailable,
                  ),
            key: const Key('foodLogProblemText'),
            style: SteadyType.body.copyWith(color: SteadyColors.textPrimary),
          ),
          Wrap(spacing: 10, runSpacing: 10, children: actions),
        ],
      ),
    );
  }

  // Estimating.

  Widget _estimating() {
    return ListView(
      key: const Key('foodLogEstimating'),
      padding: const EdgeInsets.fromLTRB(22, 28, 22, 24),
      children: [
        const Center(
          child: SteadyTortoise(
            size: 96,
            animateStones: false,
            semanticsLabel: 'A tortoise, waiting calmly',
          ),
        ),
        const SizedBox(height: 18),
        Text(
          FoodLogCopy.estimating,
          textAlign: TextAlign.center,
          style: SteadyType.body.copyWith(color: SteadyColors.textPrimary),
        ),
        const SizedBox(height: 22),
        const SteadyLoading(
          loading: true,
          label: FoodLogCopy.estimatingLabel,
          stages: foodEstimateStages,
          stage: 1,
          skeleton: _ReviewSkeleton(),
        ),
        const SizedBox(height: 24),
        Center(
          child: SizedBox(
            height: 48,
            child: OutlineButton(
              key: const Key('foodLogCancel'),
              onPressed: _flow.cancelEstimate,
              child: const Text(FoodLogCopy.cancel),
            ),
          ),
        ),
      ],
    );
  }

  // Review.

  Widget _review(FoodLogReviewing review) {
    final now = _now;
    final macros = review.totalMacros;
    final canSave = !review.saving && review.toSave.isNotEmpty;
    return ListView(
      key: const Key('foodLogReview'),
      padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
      children: [
        MealTimeRow(
          at: review.eatenAt,
          now: now,
          enabled: !review.saving,
          onChanged: _flow.changeMealTime,
        ),
        const SizedBox(height: 8),
        for (var i = 0; i < review.items.length; i++)
          if (_editing == i)
            _itemEditor(i, review.items[i].draft)
          else
            _reviewRow(i, review.items[i], enabled: !review.saving),
        if (_editing == _newItem)
          _itemEditor(_newItem, null)
        else
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: GhostButton(
                key: const Key('foodLogAddItem'),
                onPressed: review.saving || _editing != null
                    ? null
                    : () => setState(() {
                        _editing = _newItem;
                        _editDraft = null;
                      }),
                leading: const Icon(LucideIcons.plus),
                child: const Text(FoodLogCopy.addItem),
              ),
            ),
          ),
        const SizedBox(height: 14),
        Text(
          foodTotalLabel(
            review.totalKcal,
            about: review.source == FoodReviewSource.estimate,
          ),
          key: const Key('foodLogTotal'),
          style: SteadyType.cardTitle,
        ),
        if (foodMacrosLine(
              protein: macros.protein,
              carbs: macros.carbs,
              fat: macros.fat,
            )
            case final line?) ...[
          const SizedBox(height: 8),
          Wrap(
            key: const Key('foodLogMacroTotals'),
            spacing: 8,
            runSpacing: 8,
            children: [for (final part in line.split(' · ')) _MacroChip(part)],
          ),
        ],
        const SizedBox(height: 10),
        Text(
          switch (review.source) {
            FoodReviewSource.estimate => FoodLogCopy.estimatesCanBeOff,
            FoodReviewSource.label => FoodLogCopy.fromLabelCheck,
            FoodReviewSource.barcode => FoodLogCopy.fromProductCheck,
          },
          key: const Key('foodLogReviewNote'),
          style: _caption,
        ),
        // The credit Open Food Facts' licence (ODbL) asks for (#238).
        if (review.source == FoodReviewSource.barcode) ...[
          const SizedBox(height: 6),
          const Text(
            FoodLogCopy.productCredit,
            key: Key('foodLogProductCredit'),
            style: _caption,
          ),
        ],
        if (review.toSave.isEmpty) ...[
          const SizedBox(height: 10),
          const Text(
            FoodLogCopy.nothingToSave,
            key: Key('foodLogNothingToSave'),
            style: SteadyType.body,
          ),
        ],
        if (review.saveFailure case final failure?) ...[
          const SizedBox(height: 16),
          _saveProblem(failure),
        ],
        const SizedBox(height: 20),
        _saveButton(
          saving: review.saving,
          onPressed: canSave && _editing == null
              ? () => unawaited(
                  _flow.saveMeal(askWrite: widget.onHealthWriteRequested),
                )
              : null,
        ),
      ],
    );
  }

  Widget _reviewRow(int index, ReviewItem item, {required bool enabled}) {
    final draft = item.draft;
    final macros = foodMacrosLine(
      protein: draft.proteinGrams,
      carbs: draft.carbsGrams,
      fat: draft.fatGrams,
    );
    return Dismissible(
      key: ValueKey('foodLogItem-$index-${draft.hashCode}'),
      direction: enabled && _editing == null
          ? DismissDirection.endToStart
          : DismissDirection.none,
      onDismissed: (_) => _flow.removeReviewItem(index),
      background: const SizedBox.shrink(),
      secondaryBackground: Container(
        alignment: AlignmentDirectional.centerEnd,
        padding: const EdgeInsetsDirectional.only(end: 16),
        child: const Text(FoodLogCopy.remove, style: SteadyType.body),
      ),
      child: Padding(
        key: Key('foodLogItem$index'),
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
                    draft.name ?? FoodLogCopy.unnamedFood,
                    style: SteadyType.body.copyWith(
                      color: SteadyColors.textPrimary,
                    ),
                  ),
                  if (draft.amount case final amount?)
                    Text(amount, style: _caption),
                  if (macros != null) Text(macros, style: _caption),
                  if (!item.isSaved)
                    const Text(FoodLogCopy.noCalories, style: _caption),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  foodKcalLabel(draft.kcal, about: item.isEstimate),
                  key: Key('foodLogItemKcal$index'),
                  style: SteadyType.body.copyWith(
                    color: SteadyColors.textPrimary,
                  ),
                ),
                if (item.isRoughGuess)
                  Text(
                    FoodLogCopy.roughGuess,
                    key: Key('foodLogItemRoughGuess$index'),
                    style: _caption,
                  ),
              ],
            ),
            Semantics(
              label: 'Change ${draft.name ?? FoodLogCopy.unnamedFood}',
              button: true,
              excludeSemantics: true,
              child: IconButton.ghost(
                key: Key('foodLogItemEdit$index'),
                icon: const Icon(LucideIcons.pencil),
                onPressed: enabled && _editing == null
                    ? () => setState(() {
                        _editing = index;
                        _editDraft = draft;
                      })
                    : null,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _itemEditor(int index, FoodItemDraft? initial) {
    final adding = index == _newItem;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: GlassCard(
        key: const Key('foodLogItemEditor'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 14,
          children: [
            FoodItemForm(
              initial: initial,
              minKcal: 0,
              estimated: !adding,
              autofocus: adding,
              onChanged: (draft) => setState(() => _editDraft = draft),
            ),
            Row(
              spacing: 10,
              children: [
                PrimaryButton(
                  key: const Key('foodLogItemDone'),
                  onPressed: _editDraft == null
                      ? null
                      : () {
                          final draft = _editDraft!;
                          if (adding) {
                            _flow.addReviewItem(draft);
                          } else if (draft != initial) {
                            _flow.editReviewItem(index, draft);
                          }
                          setState(() => _editing = null);
                        },
                  child: const Text(FoodLogCopy.done),
                ),
                OutlineButton(
                  key: const Key('foodLogItemRemove'),
                  onPressed: () {
                    if (!adding) _flow.removeReviewItem(index);
                    setState(() => _editing = null);
                  },
                  child: Text(adding ? FoodLogCopy.cancel : FoodLogCopy.remove),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // Add by hand.

  Widget _addByHand(FoodLogAddingByHand state) {
    final at = _byHandAt ?? _now;
    return ListView(
      key: const Key('foodLogByHand'),
      padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
      children: [
        FoodItemForm(
          nameRequired: false,
          showAmount: false,
          autofocus: true,
          enabled: !state.saving,
          onChanged: (draft) => setState(() => _byHand = draft),
        ),
        const SizedBox(height: 16),
        MealTimeRow(
          at: at,
          now: _now,
          enabled: !state.saving,
          onChanged: (time) => setState(() => _byHandAt = time),
        ),
        if (state.saveFailure case final failure?) ...[
          const SizedBox(height: 16),
          _saveProblem(failure),
        ],
        const SizedBox(height: 24),
        _saveButton(
          saving: state.saving,
          onPressed: _byHand == null || state.saving
              ? null
              : () => unawaited(
                  _flow.addFoodByHand(
                    _byHand!,
                    eatenAt: at,
                    askWrite: widget.onHealthWriteRequested,
                  ),
                ),
        ),
      ],
    );
  }

  // Shared.

  Widget _saveProblem(Failure failure) => GlassCard(
    key: const Key('foodLogSaveProblem'),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        Text(
          FoodLogCopy.saveProblem(failure),
          key: const Key('foodLogSaveProblemText'),
          style: SteadyType.body.copyWith(color: SteadyColors.textPrimary),
        ),
        if (failure is FoodLogWriteDeniedFailure)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: OutlineButton(
              key: const Key('foodLogOpenSettings'),
              onPressed: widget.onOpenSettings,
              child: const Text(FoodLogCopy.openSettings),
            ),
          ),
      ],
    ),
  );

  Widget _saveButton({required bool saving, VoidCallback? onPressed}) =>
      SteadyLoading(
        loading: saving,
        label: FoodLogCopy.savingLabel,
        child: SizedBox(
          height: 52,
          child: PrimaryButton(
            key: const Key('foodLogSave'),
            onPressed: onPressed,
            child: const Center(child: Text(FoodLogCopy.save)),
          ),
        ),
      );

  static const _caption = TextStyle(
    fontFamilyFallback: SteadyType.fontFamilyFallback,
    fontSize: 13,
    color: SteadyColors.textMuted,
  );
}

/// A total ("Protein 26 g") in a quiet glass chip: labelled, never coloured
/// to judge.
class _MacroChip extends StatelessWidget {
  const _MacroChip(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: SteadyColors.glassControlFill,
      borderRadius: BorderRadius.circular(SteadyRadii.pill),
      border: Border.all(color: SteadyColors.glassControlBorder),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      child: Text(
        text,
        style: const TextStyle(
          fontFamilyFallback: SteadyType.fontFamilyFallback,
          fontSize: 13,
          color: SteadyColors.textSecondary,
        ),
      ),
    ),
  );
}

/// The review screen's rows while the estimate runs: a name and an amount
/// on the left, a number on the right, three times.
class _ReviewSkeleton extends StatelessWidget {
  const _ReviewSkeleton();

  @override
  Widget build(BuildContext context) => Column(
    spacing: 18,
    children: [
      for (final width in const [0.62, 0.48, 0.7])
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 6,
                children: [
                  SteadySkeleton.line(widthFactor: width),
                  const SteadySkeleton.line(widthFactor: 0.3),
                ],
              ),
            ),
            const SizedBox(width: 24),
            const SteadySkeleton.box(width: 64, height: 14),
          ],
        ),
    ],
  );
}
