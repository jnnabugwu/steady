import 'dart:async';

import 'package:failures/failures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_presentation/src/food_format.dart';
import 'package:food_log_presentation/src/food_item_form.dart';
import 'package:food_log_presentation/src/food_log_copy.dart';
import 'package:food_log_presentation/src/food_log_flow.dart';
import 'package:food_log_presentation/src/food_macros.dart';
import 'package:food_log_presentation/src/food_search_step.dart';
import 'package:food_log_presentation/src/label_steps.dart';
import 'package:food_log_presentation/src/meal_dictation.dart';
import 'package:food_log_presentation/src/meal_time.dart';
import 'package:food_log_presentation/src/product_steps.dart';
import 'package:food_log_presentation/src/providers.dart';
import 'package:food_log_presentation/src/save_food_field.dart';
import 'package:food_log_presentation/src/saved_foods.dart';
import 'package:food_log_presentation/src/saved_foods_section.dart';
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

  /// Search foods (#285): saved and recent foods as the person types, and
  /// Open Food Facts when they search.
  search,

  /// The review of a waiting meal's estimate (#231): its row's Review, the
  /// banner, or its notification. Needs [FoodLogModule.mealId].
  review,
}

/// The estimate's stages for the bar: the meal recorded on the iPhone, then
/// the wait on the estimate (which eases, never reaching the end until it's
/// back). Real stages only (`docs/ux_practices.md`). A waiting meal's row on
/// Today shows the second.
const foodEstimateStages = SteadyStagedProgress([0.15, 1]);

/// Log food (issues #202, #231): describe a meal (typed, or said on the
/// iPhone) and send it for an estimate, which runs in the background while
/// the person is back on Today ([onEstimateStarted]); or add it by hand,
/// free. Opened at [FoodLogStart.review] for a waiting meal ([mealId]), it's
/// the review: check and change every item, and save it to Apple Health.
///
/// Knows nothing about routing or the subscription's screens (CLAUDE.md
/// §5); the app wires each callback:
///
/// - [onUnlockRequested] before every estimate: the paywall while not
///   subscribed, then the food-estimate consent (`unlockFoodEstimate`).
///   `true` to go on.
/// - [onEstimateStarted] once the meal is recorded and its estimate is
///   running: back to Today, where it's a row.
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
/// Search foods ([FoodLogStart.search], #285) is free too: the saved and
/// recent foods that match, as the person types (logged in one tap, then
/// [onQuickLogged]), and Open Food Facts' products once they search (the
/// typed text, with the same metadata as a barcode). A product picked goes
/// through the barcode's lookup, amount step and review; Back returns to
/// the results.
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
    required this.onEstimateStarted,
    required this.onHealthWriteRequested,
    required this.onOpenSettings,
    required this.onSaved,
    required this.onClosed,
    this.start = FoodLogStart.describe,
    this.mealId,
    this.replacesMealId,
    this.needsSubscription = false,
    this.onQuickLogged,
    super.key,
  }) : assert(
         start != FoodLogStart.review || mealId != null,
         'A review needs the waiting meal',
       );

  /// Where it opens.
  final FoodLogStart start;

  /// The waiting meal to review, for [FoodLogStart.review].
  final String? mealId;

  /// The waiting meal that Add by hand replaces (its row's Add by hand):
  /// discarded once the food is saved.
  final String? replacesMealId;

  /// Whether this Apple Account has no active subscription, as the store
  /// last said.
  final bool needsSubscription;

  /// The paywall (while not subscribed), then consent. `true` to estimate.
  final Future<bool> Function() onUnlockRequested;

  /// The meal (by id) is recorded and estimating in the background.
  final ValueChanged<String> onEstimateStarted;

  /// Apple Health's write permission, asked the first time.
  final FoodWriteAccessRequest onHealthWriteRequested;

  /// Opens the Settings app.
  final VoidCallback onOpenSettings;

  /// Called once food is saved to Apple Health.
  final VoidCallback onSaved;

  /// Called from ✕ (and Back from Add by hand when it opened there).
  final VoidCallback onClosed;

  /// Called once a saved or recent food found by Search foods (#285) is in
  /// Apple Health, with what was logged (the app closes the screen and
  /// shows the undo banner). `null` leaves those foods out of the search.
  final ValueChanged<QuickLogged>? onQuickLogged;

  /// Keeps the screen phone-width on a wide window.
  static const double maxWidth = 480;

  @override
  ConsumerState<FoodLogModule> createState() => _FoodLogModuleState();
}

class _FoodLogModuleState extends ConsumerState<FoodLogModule> {
  final _words = TextEditingController();
  final _wordsFocus = FocusNode();
  final _searchText = TextEditingController();
  final _searchFocus = FocusNode();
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

  /// The Save switch (#237): the name to keep the food as, or `null` while
  /// it's off. Empty while it's on with no name, which holds the save.
  String? _saveAs;

  bool get _saveAsBlank => _saveAs?.isEmpty ?? false;

  @override
  void initState() {
    super.initState();
    // Search foods: the matching saved and recent foods follow the text.
    _searchText.addListener(() {
      if (mounted) setState(() {});
    });
    switch (widget.start) {
      case FoodLogStart.byHand:
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _flow.startAddingByHand();
        });
      case FoodLogStart.review:
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) unawaited(_flow.openPendingReview(widget.mealId!));
        });
      case FoodLogStart.label:
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) unawaited(_readLabel());
        });
      case FoodLogStart.barcode:
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) unawaited(_scanBarcode());
        });
      case FoodLogStart.describe || FoodLogStart.search:
        break;
    }
  }

  @override
  void dispose() {
    _words.dispose();
    _wordsFocus.dispose();
    _searchText.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  FoodLogFlow get _flow => ref.read(foodLogFlowProvider.notifier);

  /// Opened at the scanner, and the person hasn't chosen to describe it.
  bool get _openedAtScanner =>
      widget.start == FoodLogStart.barcode && !_describing;

  /// Opened at Search foods, and the person hasn't chosen to describe it.
  bool get _openedAtSearch =>
      widget.start == FoodLogStart.search && !_describing;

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

  /// Searches Open Food Facts for the field's text, in the person's
  /// language and English.
  Future<void> _search() async {
    _searchFocus.unfocus();
    final language = View.of(context).platformDispatcher.locale.languageCode;
    await _flow.searchFoods(_searchText.text, language: language);
  }

  void _describeInstead() {
    setState(() => _describing = true);
    _flow.describeInstead();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(foodLogFlowProvider, (previous, next) {
      if (next is FoodLogSaved && previous is! FoodLogSaved) widget.onSaved();
      if (next is FoodLogSent && previous is! FoodLogSent) {
        widget.onEstimateStarted(next.mealId);
      }
      if (next is FoodLogAddingByHand && previous is! FoodLogAddingByHand) {
        _byHand = null;
        _byHandAt = _now;
        _saveAs = null;
      }
      if (next is FoodLogReviewing && previous is! FoodLogReviewing) {
        _editing = null;
        _saveAs = null;
      }
      // Leaving the words disposes the mic, which cancels any listening.
      if (next is! FoodLogDescribing) _listening = false;
    });
    final state = ref.watch(foodLogFlowProvider);

    final title = switch (state) {
      FoodLogReviewing() ||
      FoodLogLoadingReview() ||
      FoodLogReviewGone() => FoodLogCopy.review,
      FoodLogAddingByHand() => FoodLogCopy.addByHand,
      FoodLogReadingLabel() || FoodLogLabelUnread() => FoodLogCopy.readALabel,
      FoodLogLabelRead() => FoodLogCopy.fromTheLabel,
      FoodLogSearch() => FoodLogCopy.searchFoods,
      FoodLogScanning() ||
      FoodLogProductMissing() when _openedAtSearch => FoodLogCopy.searchFoods,
      FoodLogScanning() || FoodLogProductMissing() => FoodLogCopy.scanABarcode,
      FoodLogProductFound() => FoodLogCopy.fromOpenFoodFacts,
      // Opened at the camera: nothing of Log food's words shows under it.
      FoodLogDescribing() when widget.start == FoodLogStart.label =>
        FoodLogCopy.readALabel,
      FoodLogDescribing() when _openedAtScanner => FoodLogCopy.scanABarcode,
      FoodLogDescribing() when _openedAtSearch => FoodLogCopy.searchFoods,
      _ => FoodLogCopy.title,
    };
    // Back to the words from Add by hand when it was reached from them, or
    // to the label's card or step (#239) or the barcode's amount step
    // (#238) from Add by hand or their review; ✕ everywhere else (an
    // estimate's review closes: the meal keeps waiting on Today).
    final back = switch (state) {
      FoodLogReviewing(source: FoodReviewSource.label) ||
      FoodLogReviewing(source: FoodReviewSource.barcode) => _flow.backToWords,
      // A product picked from Search foods: back to the results (#285).
      FoodLogProductFound() ||
      FoodLogProductMissing() ||
      FoodLogScanning(barcode: _?) when _openedAtSearch => _flow.backToWords,
      FoodLogAddingByHand()
          when widget.start == FoodLogStart.describe ||
              widget.start == FoodLogStart.label ||
              widget.start == FoodLogStart.barcode ||
              widget.start == FoodLogStart.search =>
        _flow.backToWords,
      _ => null as VoidCallback?,
    };
    final saving = switch (state) {
      FoodLogReviewing(:final saving) ||
      FoodLogAddingByHand(:final saving) => saving,
      _ => false,
    };

    return SteadyFlatSections(
      child: Scaffold(
        headers: [
          AppBar(
            backgroundColor: context.steadyColors.bgScreen,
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
              constraints: const BoxConstraints(
                maxWidth: FoodLogModule.maxWidth,
              ),
              child: switch (state) {
                // Opened at the camera: the reading's bar until it's back.
                FoodLogDescribing() when widget.start == FoodLogStart.label =>
                  const LabelReading(),
                FoodLogDescribing() when _openedAtScanner =>
                  const ProductLookingUp(lookingUp: false),
                FoodLogDescribing() when _openedAtSearch => _searchStep(
                  const FoodLogSearch(),
                ),
                final FoodLogSearch search => _searchStep(search),
                FoodLogDescribing(:final notRecorded) => _describe(
                  notRecorded: notRecorded,
                ),
                FoodLogStarting() => _describe(starting: true),
                FoodLogLoadingReview() => _loadingReview(),
                FoodLogReviewGone() => _reviewGone(),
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
                  onScanAgain: _openedAtSearch
                      ? null
                      : () => unawaited(_scanBarcode()),
                ),
                final FoodLogProductMissing missing => ProductMissingCard(
                  missing: missing,
                  onReadLabel: () => unawaited(_readLabel()),
                  onDescribe: _describeInstead,
                  onScanAgain: _openedAtSearch
                      ? null
                      : () => unawaited(_scanBarcode()),
                  onTryAgain: () => unawaited(_flow.retryProductLookup()),
                  onOpenSettings: widget.onOpenSettings,
                ),
                // Saved, or sent to estimate: the app closes the screen
                // (onSaved, onEstimateStarted); until it does, nothing
                // changes under the person's finger.
                FoodLogSaved() || FoodLogSent() => const SizedBox.shrink(),
              },
            ),
          ),
        ),
      ),
    );
  }

  // Search foods (#285).

  Widget _searchStep(FoodLogSearch search) {
    final onQuickLogged = widget.onQuickLogged;
    // Matching on the phone needs only some text; the 2-character minimum
    // is for what's sent to Open Food Facts (foodSearchQuery).
    final text = _searchText.text.trim();
    final query = text.isEmpty ? null : text;
    return FoodSearchStep(
      controller: _searchText,
      focusNode: _searchFocus,
      search: search,
      savedFoods: onQuickLogged == null || query == null
          ? null
          : SavedFoodsSection(
              key: const Key('foodSearchSavedFoods'),
              query: query,
              onLogged: onQuickLogged,
              // No Edit while searching (SavedFoodsSection.query).
              onEditRequested: () {},
              onHealthWriteRequested: widget.onHealthWriteRequested,
              onOpenSettings: widget.onOpenSettings,
            ),
      onSearch: () => unawaited(_search()),
      onChoose: (hit) {
        _searchFocus.unfocus();
        unawaited(_flow.chooseSearchedProduct(hit));
      },
      onAddByHand: _flow.startAddingByHand,
      onDescribe: _describeInstead,
    );
  }

  // Describe.

  Widget _describe({bool notRecorded = false, bool starting = false}) {
    final recognizer = ref.watch(foodSpeechRecognizerProvider);
    final hasWords = _words.text.trim().isNotEmpty;
    return ListView(
      key: const Key('foodLogDescribe'),
      padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
      children: [
        Semantics(
          header: true,
          child: Text(FoodLogCopy.prompt, style: context.steadyType.headline),
        ),
        const SizedBox(height: 14),
        TextField(
          key: const Key('foodLogWords'),
          controller: _words,
          focusNode: _wordsFocus,
          placeholder: const Text(FoodLogCopy.placeholder),
          borderRadius: BorderRadius.circular(SteadyRadii.textArea),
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
            enabled: !_unlocking && !starting,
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
        if (notRecorded) ...[const SizedBox(height: 18), _notRecordedCard()],
        const SizedBox(height: 24),
        SteadyLoading(
          loading: starting,
          label: FoodLogCopy.estimatingLabel,
          child: SizedBox(
            height: 52,
            child: PrimaryButton(
              key: const Key('foodLogEstimate'),
              onPressed: hasWords && !_listening && !_unlocking && !starting
                  ? () => unawaited(_estimate())
                  : null,
              child: const Center(child: Text(FoodLogCopy.estimate)),
            ),
          ),
        ),
        if (widget.needsSubscription) ...[
          const SizedBox(height: 10),
          // Beside the line, not on the teal button, where its teal text
          // wouldn't read.
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              const PaidBadge(),
              Text(
                FoodLogCopy.estimateIsPaid,
                key: const Key('foodLogEstimateIsPaid'),
                textAlign: TextAlign.center,
                style: _caption(context),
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
              onPressed: _listening || _unlocking || starting
                  ? null
                  : _flow.startAddingByHand,
              child: const Text(FoodLogCopy.addByHandInstead),
            ),
          ),
        ),
      ],
    );
  }

  /// The meal couldn't be recorded on the iPhone, so nothing was sent.
  Widget _notRecordedCard() => GlassCard(
    key: const Key('foodLogProblem'),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        Text(
          FoodLogCopy.notRecorded,
          key: const Key('foodLogProblemText'),
          style: context.steadyType.body.copyWith(
            color: context.steadyColors.textPrimary,
          ),
        ),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            PrimaryButton(
              key: const Key('foodLogProblemRetry'),
              onPressed: _unlocking ? null : () => unawaited(_estimate()),
              child: const Text(FoodLogCopy.tryAgain),
            ),
            OutlineButton(
              key: const Key('foodLogProblemByHand'),
              onPressed: _unlocking ? null : _flow.startAddingByHand,
              child: const Text(FoodLogCopy.addByHand),
            ),
          ],
        ),
      ],
    ),
  );

  // A waiting meal's review.

  Widget _loadingReview() => ListView(
    key: const Key('foodLogLoadingReview'),
    padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
    children: const [
      SteadyLoading(
        loading: true,
        label: FoodLogCopy.loadingReviewLabel,
        skeleton: _ReviewSkeleton(),
      ),
    ],
  );

  Widget _reviewGone() => ListView(
    key: const Key('foodLogReviewGone'),
    padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
    children: [
      Text(
        FoodLogCopy.reviewGone,
        style: context.steadyType.body.copyWith(
          color: context.steadyColors.textPrimary,
        ),
      ),
      const SizedBox(height: 20),
      SizedBox(
        height: 48,
        child: OutlineButton(
          key: const Key('foodLogReviewGoneClose'),
          onPressed: widget.onClosed,
          child: const Center(child: Text(FoodLogCopy.backToToday)),
        ),
      ),
    ],
  );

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
          style: context.steadyType.cardTitle,
        ),
        if (!foodMacrosAreEmpty(macros)) ...[
          const SizedBox(height: 8),
          FoodMacroChips(
            key: const Key('foodLogMacroTotals'),
            totals: macros,
            semanticsPrefix: FoodLogCopy.mealMacros,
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
          style: _caption(context),
        ),
        // The credit Open Food Facts' licence (ODbL) asks for (#238).
        if (review.source == FoodReviewSource.barcode) ...[
          const SizedBox(height: 6),
          Text(
            FoodLogCopy.productCredit,
            key: const Key('foodLogProductCredit'),
            style: _caption(context),
          ),
        ],
        if (review.toSave.isEmpty) ...[
          const SizedBox(height: 10),
          Text(
            FoodLogCopy.nothingToSave,
            key: const Key('foodLogNothingToSave'),
            style: context.steadyType.body,
          ),
        ],
        if (review.toSave.isNotEmpty) ...[
          const SizedBox(height: 16),
          SaveFoodField(
            // The name follows the items until the person types one.
            suggestedName: review.suggestedSaveName,
            enabled: !review.saving,
            unavailableReason: review.canKeepAsOneFood
                ? null
                : review.saveAmountTooLong
                ? FoodLogCopy.amountTooLongToSave
                : FoodLogCopy.tooMuchToSave,
            onChanged: (name) => setState(() => _saveAs = name),
          ),
        ],
        if (review.saveFailure case final failure?) ...[
          const SizedBox(height: 16),
          _saveProblem(failure),
        ],
        const SizedBox(height: 20),
        _saveButton(
          saving: review.saving,
          onPressed: canSave && _editing == null && !_saveAsBlank
              ? () => unawaited(
                  _flow.saveMeal(
                    askWrite: widget.onHealthWriteRequested,
                    saveAs: review.canKeepAsOneFood ? _saveAs : null,
                  ),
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
        child: Text(FoodLogCopy.remove, style: context.steadyType.body),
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
                    style: context.steadyType.body.copyWith(
                      color: context.steadyColors.textPrimary,
                    ),
                  ),
                  if (draft.amount case final amount?)
                    Text(amount, style: _caption(context)),
                  if (macros != null) Text(macros, style: _caption(context)),
                  if (!item.isSaved)
                    Text(FoodLogCopy.noCalories, style: _caption(context)),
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
                  style: context.steadyType.body.copyWith(
                    color: context.steadyColors.textPrimary,
                  ),
                ),
                if (item.isRoughGuess)
                  Text(
                    FoodLogCopy.roughGuess,
                    key: Key('foodLogItemRoughGuess$index'),
                    style: _caption(context),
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
        const SizedBox(height: 16),
        SaveFoodField(
          suggestedName: capSavedFoodText(_byHand?.name ?? ''),
          enabled: !state.saving,
          onChanged: (name) => setState(() => _saveAs = name),
        ),
        if (state.saveFailure case final failure?) ...[
          const SizedBox(height: 16),
          _saveProblem(failure),
        ],
        const SizedBox(height: 24),
        _saveButton(
          saving: state.saving,
          onPressed: _byHand == null || state.saving || _saveAsBlank
              ? null
              : () => unawaited(
                  _flow.addFoodByHand(
                    _byHand!,
                    eatenAt: at,
                    askWrite: widget.onHealthWriteRequested,
                    saveAs: _saveAs,
                    replaces: widget.replacesMealId,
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
          style: context.steadyType.body.copyWith(
            color: context.steadyColors.textPrimary,
          ),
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

  static TextStyle _caption(BuildContext context) => TextStyle(
    fontFamilyFallback: SteadyType.fontFamilyFallback,
    fontSize: 13,
    color: context.steadyColors.textMuted,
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
