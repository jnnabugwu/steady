import 'dart:async';

import 'package:analytics/analytics.dart';
import 'package:failures/failures.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_presentation/src/food_entries.dart';
import 'package:food_log_presentation/src/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'food_log_flow.g.dart';

/// One row on the review screen: what will be saved ([draft]), and how it
/// got there.
final class ReviewItem {
  /// Creates a row.
  const ReviewItem({required this.draft, this.confidence, this.edited = false});

  /// A row from the estimate, unchanged.
  ReviewItem.estimated(EstimatedItem item)
    : draft = item.toDraft(),
      confidence = item.confidence,
      edited = false;

  /// What's saved for this row, if it [isSaved].
  final FoodItemDraft draft;

  /// How sure the estimate was, or `null` for a row the person added.
  final EstimateConfidence? confidence;

  /// Whether the person changed it (or added it). Its numbers are then
  /// theirs: no "about", no "rough guess".
  final bool edited;

  /// Whether its numbers are still the estimate's: shown as "about".
  bool get isEstimate => confidence != null && !edited;

  /// Whether the estimate called it a guess and the person hasn't changed
  /// it: "rough guess", in muted text.
  bool get isRoughGuess => isEstimate && confidence == EstimateConfidence.low;

  /// Whether it's saved: an item of 0 calories (water, black coffee) isn't,
  /// since Apple Health takes at least [foodItemMinKcal] per entry and
  /// Steady never writes a number nobody gave (App Store 5.1.3(ii)). The
  /// person can type a number to save it.
  bool get isSaved => draft.kcal >= foodItemMinKcal;
}

/// Where Log food is (issue #202). A hand-written sealed state rather than
/// `AsyncValue`, like `PdfImportState` (CLAUDE.md §4): an estimate that
/// fails sends the person back to their words with a card saying why,
/// while a save that fails keeps the review on screen to try again.
///
/// ```text
/// describing ──estimateMeal──► estimating ──► reviewing ──saveMeal──► saved
///   │   ▲                          │              │
///   │   └────── problem / cancel ──┘              └── back ──► describing
///   └──startAddingByHand──► addingByHand ──addFoodByHand──► saved
///
/// readLabel ──► readingLabel ──► labelRead ──chooseLabelServings──► reviewing
///                    │   (nothing read, or the camera failed)        │
///                    └──► labelUnread ──readLabel──► …    back ◄─────┘
///
/// scanBarcode ──► scanning ──► scanning(barcode) ──► productFound
///                    │               │                     │
///                    │               │     chooseProductAmount ──► reviewing
///                    │               │                back ◄──────────┘
///                    └───────────────┴──► productMissing (camera, not
///                       found, no calories, lookup failed): readLabel,
///                       describeInstead, scanBarcode, retryProductLookup
/// ```
sealed class FoodLogState {
  const FoodLogState();
}

/// The words, typed or said (kept by the screen). [problem] says why the
/// last estimate didn't work, if it didn't.
final class FoodLogDescribing extends FoodLogState {
  /// Creates the state.
  const FoodLogDescribing({this.problem});

  /// Why the last estimate didn't work, or `null`.
  final FoodLogEstimateProblem? problem;
}

/// Why an estimate gave nothing to review.
final class FoodLogEstimateProblem {
  /// A valid answer with nothing to log (`notFood`).
  const FoodLogEstimateProblem.notFood() : failure = null, notRecorded = false;

  /// The estimate failed with [failure].
  const FoodLogEstimateProblem.failed(FoodEstimateFailure this.failure)
    : notRecorded = false;

  /// The meal couldn't be recorded on the iPhone first, so nothing was
  /// sent: every estimate goes out under a recorded meal's id, so a retry
  /// is never counted twice.
  const FoodLogEstimateProblem.notRecorded()
    : failure = null,
      notRecorded = true;

  /// The estimate's failure, or `null`.
  final FoodEstimateFailure? failure;

  /// Whether the meal couldn't be recorded (nothing was sent).
  final bool notRecorded;
}

/// The estimate is running. The meal is already recorded on the iPhone
/// (`PendingEstimate`, [mealId]), so trying again never counts twice.
final class FoodLogEstimating extends FoodLogState {
  /// Creates the state.
  const FoodLogEstimating({required this.mealId});

  /// The waiting meal's id, which names the estimate's request.
  final String mealId;
}

/// Where the numbers on the review screen came from.
enum FoodReviewSource {
  /// An estimate (paid): "about" until changed.
  estimate,

  /// A Nutrition Facts label read on the iPhone (#239; free).
  label,

  /// A scanned product from Open Food Facts (#238; free).
  barcode,
}

/// The review screen: [items] to check and change, eaten at [eatenAt].
final class FoodLogReviewing extends FoodLogState {
  /// Creates the state.
  const FoodLogReviewing({
    required this.items,
    required this.eatenAt,
    this.source = FoodReviewSource.estimate,
    this.saving = false,
    this.saveFailure,
  });

  /// Where the numbers came from.
  final FoodReviewSource source;

  /// The rows, in the estimate's order, then any added.
  final List<ReviewItem> items;

  /// When the meal was eaten: now, unless the person changed it.
  final DateTime eatenAt;

  /// Whether it's being saved to Apple Health.
  final bool saving;

  /// Why the last save didn't work, or `null`.
  final Failure? saveFailure;

  /// The rows that will be saved ([ReviewItem.isSaved]).
  List<FoodItemDraft> get toSave => [
    for (final item in items)
      if (item.isSaved) item.draft,
  ];

  /// The meal's total over [toSave]. Never compared against anything.
  int get totalKcal => toSave.fold(0, (sum, item) => sum + item.kcal);

  /// Total grams of protein, carbs and fat over [toSave], each `null` when
  /// no item has it.
  ({double? protein, double? carbs, double? fat}) get totalMacros {
    double? sum(double? Function(FoodItemDraft item) grams) {
      double? total;
      for (final item in toSave) {
        if (grams(item) case final value?) total = (total ?? 0) + value;
      }
      return total;
    }

    return (
      protein: sum((item) => item.proteinGrams),
      carbs: sum((item) => item.carbsGrams),
      fat: sum((item) => item.fatGrams),
    );
  }

  /// A copy with the given fields changed. [saveFailure] is cleared unless
  /// given.
  FoodLogReviewing copyWith({
    List<ReviewItem>? items,
    DateTime? eatenAt,
    bool? saving,
    Failure? saveFailure,
  }) => FoodLogReviewing(
    items: items ?? this.items,
    eatenAt: eatenAt ?? this.eatenAt,
    source: source,
    saving: saving ?? this.saving,
    saveFailure: saveFailure,
  );
}

/// The camera is up, or the photo's text is being read (#239).
final class FoodLogReadingLabel extends FoodLogState {
  /// Creates the state.
  const FoodLogReadingLabel();
}

/// What was read from a Nutrition Facts label, per serving ([label]), for
/// the person to check, fill in where it couldn't be read, and say how many
/// servings they ate (#239).
final class FoodLogLabelRead extends FoodLogState {
  /// Creates the state.
  const FoodLogLabelRead({
    required this.label,
    this.perServing,
    this.servings = 1,
  });

  /// What the label said. Its `null`s weren't read.
  final NutritionLabel label;

  /// The person's per-serving numbers, when they're back from the review;
  /// `null` the first time, when the fields start from [label].
  final FoodItemDraft? perServing;

  /// How many servings, as last chosen.
  final double servings;
}

/// The label couldn't be read: [failure] says why, or it's `null` when the
/// photo had no panel Steady could find.
final class FoodLogLabelUnread extends FoodLogState {
  /// Creates the state.
  const FoodLogLabelUnread({this.failure});

  /// Why, or `null` for nothing found.
  final FoodCameraFailure? failure;
}

/// The barcode scanner is up ([barcode] `null`), or [barcode] is being
/// looked up in Open Food Facts (#238).
final class FoodLogScanning extends FoodLogState {
  /// Creates the state.
  const FoodLogScanning({this.barcode});

  /// The scanned barcode being looked up, or `null` while scanning.
  final String? barcode;
}

/// A scanned product with calories recorded: the amount step (#238).
/// [amount] is the last one chosen, when back from the review.
final class FoodLogProductFound extends FoodLogState {
  /// Creates the state.
  const FoodLogProductFound({required this.product, this.amount});

  /// The product, as Open Food Facts has it.
  final FoodProduct product;

  /// The amount last chosen, or `null` the first time.
  final FoodAmount? amount;
}

/// A barcode gave nothing to log (#238): why, with the other ways to log
/// it (Read the label, Describe it).
///
/// - [failure] is a [FoodCameraFailure]: the scanner didn't work.
/// - [failure] is a [ProductLookupFailure]: the lookup failed ([barcode]
///   can be looked up again).
/// - No [failure] and no [product]: Open Food Facts doesn't have it.
/// - No [failure], a [product]: it's there, but without calories.
final class FoodLogProductMissing extends FoodLogState {
  /// Creates the state.
  const FoodLogProductMissing({this.barcode, this.product, this.failure});

  /// The scanned barcode, or `null` when the scan failed.
  final String? barcode;

  /// The product found without calories, or `null`.
  final FoodProduct? product;

  /// Why, or `null` for not found or no calories.
  final Failure? failure;
}

/// Add by hand: the form is the screen's; this holds the save's progress.
final class FoodLogAddingByHand extends FoodLogState {
  /// Creates the state.
  const FoodLogAddingByHand({this.saving = false, this.saveFailure});

  /// Whether it's being saved to Apple Health.
  final bool saving;

  /// Why the last save didn't work, or `null`.
  final Failure? saveFailure;
}

/// Saved to Apple Health: [entries], as Health has them.
final class FoodLogSaved extends FoodLogState {
  /// Creates the state.
  const FoodLogSaved(this.entries);

  /// What was saved.
  final List<FoodEntry> entries;
}

/// Asks to write food to Apple Health, if it hasn't been asked, and says
/// whether Steady may (the app wires `requestFoodWriteAccess`; CLAUDE.md
/// §1). Called before every save; it shows the sheet only the first time.
typedef FoodWriteAccessRequest = Future<Result<FoodWriteAccess>> Function();

/// Log food's flow (issue #202): describe a meal, estimate it, check every
/// item, save to Apple Health; or add it by hand. One public method per
/// domain event (CLAUDE.md §4).
///
/// **The meal is recorded before it's sent** (`PendingEstimate`, device
/// only), and its request comes from it (`PendingEstimate.estimateRequest`,
/// whose `requestId` is the meal's id): trying
/// again, or estimating the same words after Cancel, sends the same meal,
/// so it's never counted twice. Words changed since make a new meal, and
/// the old one is discarded. A meal leaves the record once it's saved, or
/// when the flow closes without saving.
///
/// Nothing reaches Apple Health without the review: only [saveMeal] and
/// [addFoodByHand] write, and only what the person saw and could change.
///
/// **Reading a label is free** (#239): [readLabel] uses the camera and Vision
/// on the iPhone (`labelReaderProvider`); nothing goes to Steady's server or
/// Anthropic (only the anonymous `food_logged` event, if usage sharing is
/// on), and no estimate,
/// consent or limit is involved. Its numbers go through the same review.
///
/// **Scanning a barcode is free too** (#238): [scanBarcode] uses VisionKit
/// on the iPhone, then looks the code up in Open Food Facts
/// (`productLookupProvider`): Open Food Facts gets the barcode's number
/// plus the request's usual metadata (a User-Agent naming Steady, and the
/// IP address any server sees), no account or identifier,
/// and no estimate, consent or limit is involved. The amount step, then the
/// same review.
///
/// Auto-dispose: it belongs to the screen.
@riverpod
class FoodLogFlow extends _$FoodLogFlow {
  /// The meal being estimated or reviewed, and the words it was made from.
  PendingEstimate? _meal;
  String? _mealWords;

  /// Whether the words were spoken (for `food_logged`'s method).
  var _spoken = false;

  /// Bumped by [cancelEstimate] and every new estimate, so an answer that
  /// arrives late is dropped.
  var _generation = 0;

  /// The label step to go back to from the review (#239), with the
  /// person's numbers and servings.
  FoodLogLabelRead? _labelStep;

  /// The amount step to go back to from the review (#238), with the amount
  /// chosen.
  FoodLogProductFound? _productStep;

  /// Where Add by hand was opened from, when Back should return there
  /// rather than to the words (a label that couldn't be read).
  FoodLogState? _byHandFrom;

  @override
  FoodLogState build() {
    final pending = ref.read(pendingEstimateRepositoryProvider);
    ref.onDispose(() {
      // Closed without saving: the meal isn't waiting for anything now.
      // Estimates in the background, which keep it, are #231.
      if (_meal case final meal?) unawaited(pending.discard(meal.id));
    });
    return const FoodLogDescribing();
  }

  /// Domain event: MealEstimated. Sends [words] (typed, or [spoken]) for an
  /// estimate in [locale], then shows the review, or goes back to the words
  /// with why it didn't work (`notFood` included). The same words as the
  /// meal already waiting reuse it: its estimate if it's back, else the
  /// same request again.
  Future<void> estimateMeal(
    String words, {
    required String locale,
    bool spoken = false,
  }) async {
    if (!ref.mounted || state is FoodLogEstimating) return;
    final text = words.trim();
    if (text.isEmpty) return;
    _spoken = spoken;
    final generation = ++_generation;
    final pending = ref.read(pendingEstimateRepositoryProvider);

    var meal = _meal;
    if (meal != null && _mealWords != text) {
      unawaited(pending.discard(meal.id));
      meal = _meal = _mealWords = null;
    }
    if (meal?.estimate case final estimate?) {
      state = _answerOf(estimate);
      return;
    }
    if (meal == null) {
      final started = await pending.start(
        kind: FoodEstimateKind.described,
        locale: locale,
        text: text,
      );
      if (!ref.mounted || generation != _generation) return;
      switch (started) {
        case Ok(:final value):
          meal = _meal = value;
          _mealWords = text;
        case Err():
          state = const FoodLogDescribing(
            problem: FoodLogEstimateProblem.notRecorded(),
          );
          return;
      }
    }
    state = FoodLogEstimating(mealId: meal.id);

    final result = switch (meal.estimateRequest()) {
      Ok(value: final request) =>
        await ref.read(foodEstimatorProvider).estimate(request),
      Err(:final failure) => Err<FoodEstimate>(
        FoodEstimateBadRequestFailure(message: failure.message, cause: failure),
      ),
    };
    if (!ref.mounted || generation != _generation) return;
    switch (result) {
      case Ok(:final value):
        if (_meal?.id == meal.id) {
          final ready = await pending.markReady(meal.id, value);
          if (!ref.mounted || generation != _generation) return;
          _meal = ready.fold((_) => meal!.copyWith(estimate: value), (m) => m);
        }
        state = _answerOf(value);
      case Err(:final failure):
        state = FoodLogDescribing(
          problem: FoodLogEstimateProblem.failed(
            failure is FoodEstimateFailure
                ? failure
                : FoodEstimateServerFailure(cause: failure),
          ),
        );
    }
  }

  /// Domain event: MealEstimateCancelled. Stops waiting and goes back to the
  /// words, which stay. The meal is kept, so estimating the same words
  /// again sends the same request.
  void cancelEstimate() {
    if (!ref.mounted || state is! FoodLogEstimating) return;
    _generation++;
    state = const FoodLogDescribing();
  }

  /// Back from the review or from Add by hand: to the words, or, for a
  /// label's review, to the label step with the person's numbers and
  /// servings kept. From Add by hand opened on a label that couldn't be
  /// read, back to that card. An estimate is kept: Estimate with the same
  /// words shows it again without asking for another. Ignored while saving.
  void backToWords() {
    if (!ref.mounted) return;
    switch (state) {
      case FoodLogReviewing(saving: false, source: FoodReviewSource.label)
          when _labelStep != null:
        state = _labelStep!;
      case FoodLogReviewing(saving: false, source: FoodReviewSource.barcode)
          when _productStep != null:
        state = _productStep!;
      case FoodLogAddingByHand(saving: false) when _byHandFrom != null:
        state = _byHandFrom!;
      case FoodLogReviewing(saving: false) ||
          FoodLogAddingByHand(saving: false):
        state = const FoodLogDescribing();
      case _:
        break;
    }
  }

  /// Domain event: LabelRead. Opens the camera and reads the Nutrition
  /// Facts panel the person photographs, on the iPhone (#239): the label
  /// step, or why it couldn't be read. Free: nothing is sent.
  ///
  /// Returns `false` when the person closed the camera without a photo;
  /// the screen goes back to where it was.
  Future<bool> readLabel() async {
    if (!ref.mounted) return false;
    final before = state;
    if (before is FoodLogReadingLabel ||
        before is FoodLogScanning ||
        before is FoodLogEstimating) {
      return false;
    }
    if (before case FoodLogReviewing(saving: true)) return false;
    if (before case FoodLogAddingByHand(saving: true)) return false;
    _generation++;
    state = const FoodLogReadingLabel();
    final read = await ref.read(labelReaderProvider).readLabel();
    if (!ref.mounted || state is! FoodLogReadingLabel) return false;
    switch (read) {
      case Ok(value: null):
        state = before;
        return false;
      case Ok(value: final label?) when label.isEmpty:
        state = const FoodLogLabelUnread();
      case Ok(value: final label?):
        _labelStep = null;
        state = FoodLogLabelRead(label: label);
      case Err(:final failure):
        state = FoodLogLabelUnread(
          failure: failure is FoodCameraFailure
              ? failure
              : FoodCameraFailedFailure(cause: failure),
        );
    }
    return true;
  }

  /// Domain event: LabelServingsChosen. The person ate [servings] servings
  /// of [perServing] (the label's numbers, as they checked and filled them
  /// in): the review, with one item. Nothing is saved yet.
  void chooseLabelServings(FoodItemDraft perServing, double servings) {
    if (!ref.mounted) return;
    final step = state;
    if (step is! FoodLogLabelRead) return;
    if (servings < minFoodServings || servings > maxFoodServings) return;
    _labelStep = FoodLogLabelRead(
      label: step.label,
      perServing: perServing,
      servings: servings,
    );
    final item = foodForServings(
      perServing,
      servings: servings,
      servingSize: step.label.servingSize,
    );
    _reviewedCount = 1;
    state = FoodLogReviewing(
      items: [ReviewItem(draft: item)],
      eatenAt: ref.read(foodLogClockProvider)(),
      source: FoodReviewSource.label,
    );
  }

  /// Domain event: BarcodeScanned. Opens the scanner (#238), then looks the
  /// barcode up in Open Food Facts: the amount step, or why there's nothing
  /// to log, with the other ways to log it. Free: Open Food Facts gets the
  /// barcode's number plus the request's usual metadata (User-Agent, IP
  /// address), and no account or identifier.
  ///
  /// Returns `false` when the person closed the scanner without scanning;
  /// the screen goes back to where it was.
  Future<bool> scanBarcode() async {
    if (!ref.mounted) return false;
    final before = state;
    if (before is FoodLogScanning ||
        before is FoodLogReadingLabel ||
        before is FoodLogEstimating) {
      return false;
    }
    if (before case FoodLogReviewing(saving: true)) return false;
    if (before case FoodLogAddingByHand(saving: true)) return false;
    final generation = ++_generation;
    state = const FoodLogScanning();
    final scanned = await ref.read(barcodeScannerProvider).scanBarcode();
    if (!ref.mounted ||
        generation != _generation ||
        state is! FoodLogScanning) {
      return false;
    }
    switch (scanned) {
      case Ok(value: null):
        state = before;
        return false;
      case Ok(value: final barcode?):
        await _lookUp(barcode);
      case Err(:final failure):
        state = FoodLogProductMissing(
          failure: failure is FoodCameraFailure
              ? failure
              : FoodCameraFailedFailure(cause: failure),
        );
    }
    return true;
  }

  /// Domain event: ProductLookedUp, again: after a lookup failed (offline,
  /// a timeout, Open Food Facts' error), the same barcode once more.
  Future<void> retryProductLookup() async {
    if (!ref.mounted) return;
    if (state case FoodLogProductMissing(
      :final barcode?,
      failure: ProductLookupFailure(),
    )) {
      await _lookUp(barcode);
    }
  }

  Future<void> _lookUp(String barcode) async {
    final generation = ++_generation;
    state = FoodLogScanning(barcode: barcode);
    final found = await ref.read(productLookupProvider).lookUp(barcode);
    if (!ref.mounted ||
        generation != _generation ||
        state is! FoodLogScanning) {
      return;
    }
    switch (found) {
      case Ok(value: final product?) when productHasSavableAmount(product):
        _productStep = null;
        state = FoodLogProductFound(product: product);
      case Ok(:final value):
        state = FoodLogProductMissing(barcode: barcode, product: value);
      case Err(:final failure):
        state = FoodLogProductMissing(
          barcode: barcode,
          failure: failure is ProductLookupFailure
              ? failure
              : ProductLookupServerFailure(cause: failure),
        );
    }
  }

  /// Domain event: ProductAmountChosen. The person ate [amount] of the
  /// scanned product: the review, with one item. Nothing is saved yet.
  void chooseProductAmount(FoodAmount amount) {
    if (!ref.mounted) return;
    final step = state;
    if (step is! FoodLogProductFound) return;
    final item = productFood(step.product, amount);
    if (item == null) return;
    _productStep = FoodLogProductFound(product: step.product, amount: amount);
    _reviewedCount = 1;
    state = FoodLogReviewing(
      items: [ReviewItem(draft: item)],
      eatenAt: ref.read(foodLogClockProvider)(),
      source: FoodReviewSource.barcode,
    );
  }

  /// "Describe it" when a barcode gave nothing to log: the words, empty.
  void describeInstead() {
    if (!ref.mounted || state is! FoodLogProductMissing) return;
    _generation++;
    state = const FoodLogDescribing();
  }

  /// The problem card's Edit: back to the words without the card.
  void dismissProblem() {
    if (!ref.mounted || state is! FoodLogDescribing) return;
    state = const FoodLogDescribing();
  }

  /// "Add by hand instead": the free path, with no estimate.
  void startAddingByHand() {
    if (!ref.mounted) return;
    if (state case FoodLogReviewing(saving: true)) return;
    if (state case FoodLogAddingByHand()) return;
    _generation++;
    // From a label that couldn't be read, Back returns to its card.
    _byHandFrom = state is FoodLogLabelUnread ? state : null;
    state = const FoodLogAddingByHand();
  }

  /// Review: item [index] is now [draft].
  void editReviewItem(int index, FoodItemDraft draft) => _changeItems((items) {
    if (index < 0 || index >= items.length) return;
    // Changed by the person: the numbers are theirs now, not the
    // estimate's, so it's saved (and read back) as typed.
    items[index] = ReviewItem(
      draft: draft.copyWith(estimated: false),
      confidence: items[index].confidence,
      edited: true,
    );
  });

  /// Review: item [index] is taken out of the meal.
  void removeReviewItem(int index) => _changeItems((items) {
    if (index >= 0 && index < items.length) items.removeAt(index);
  });

  /// Review: [draft] is added to the meal.
  void addReviewItem(FoodItemDraft draft) => _changeItems(
    (items) => items.add(
      ReviewItem(draft: draft.copyWith(estimated: false), edited: true),
    ),
  );

  /// Review: the meal was eaten at [eatenAt].
  void changeMealTime(DateTime eatenAt) {
    if (state case final FoodLogReviewing review when !review.saving) {
      state = review.copyWith(eatenAt: eatenAt);
    }
  }

  /// Domain event: MealSaved. Saves the reviewed items that have calories
  /// to Apple Health as one meal, after [askWrite] (the permission sheet,
  /// the first time). Returns whether it was saved.
  Future<bool> saveMeal({required FoodWriteAccessRequest askWrite}) async {
    if (!ref.mounted) return false;
    final review = state;
    if (review is! FoodLogReviewing || review.saving) return false;
    final items = review.toSave;
    if (items.isEmpty) return false;
    state = review.copyWith(saving: true);
    final saved = await _save(items, review.eatenAt, askWrite);
    if (!ref.mounted) return false;
    switch (saved) {
      case Ok(:final value):
        if (_meal case final meal?
            when review.source == FoodReviewSource.estimate) {
          _meal = null;
          unawaited(
            ref.read(pendingEstimateRepositoryProvider).markReviewed(meal.id),
          );
        }
        _logged(
          switch (review.source) {
            FoodReviewSource.estimate =>
              _spoken ? FoodLogMethod.voice : FoodLogMethod.typed,
            FoodReviewSource.label => FoodLogMethod.label,
            FoodReviewSource.barcode => FoodLogMethod.barcode,
          },
          value.length,
          edited:
              review.items.any((item) => item.edited) ||
              review.items.length != (_reviewedCount ?? review.items.length),
        );
        state = FoodLogSaved(value);
        return true;
      case Err(:final failure):
        if (state case final FoodLogReviewing current) {
          state = current.copyWith(saving: false, saveFailure: failure);
        }
        return false;
    }
  }

  /// Domain event: FoodAddedByHand. Saves [item], typed by the person,
  /// eaten at [eatenAt], to Apple Health after [askWrite]. Free: nothing is
  /// estimated, and nothing goes to the estimate service or Anthropic (only
  /// the anonymous `food_logged` usage event, if sharing is on). Returns
  /// whether it was saved.
  Future<bool> addFoodByHand(
    FoodItemDraft item, {
    required DateTime eatenAt,
    required FoodWriteAccessRequest askWrite,
  }) async {
    if (!ref.mounted) return false;
    if (state case FoodLogAddingByHand(saving: true)) return false;
    if (state is! FoodLogAddingByHand) return false;
    state = const FoodLogAddingByHand(saving: true);
    final saved = await _save(
      [item.copyWith(estimated: false)],
      eatenAt,
      askWrite,
    );
    if (!ref.mounted) return false;
    switch (saved) {
      case Ok(:final value):
        _logged(FoodLogMethod.manual, value.length, edited: false);
        state = FoodLogSaved(value);
        return true;
      case Err(:final failure):
        state = FoodLogAddingByHand(saveFailure: failure);
        return false;
    }
  }

  /// How many rows the estimate gave, to tell whether any were removed or
  /// added.
  int? _reviewedCount;

  /// The review of [estimate], or the not-food card when it has nothing to
  /// log.
  FoodLogState _answerOf(FoodEstimate estimate) =>
      estimate.notFood || estimate.items.isEmpty
      ? const FoodLogDescribing(problem: FoodLogEstimateProblem.notFood())
      : _reviewOf(estimate);

  FoodLogReviewing _reviewOf(FoodEstimate estimate) {
    _reviewedCount = estimate.items.length;
    return FoodLogReviewing(
      items: [for (final item in estimate.items) ReviewItem.estimated(item)],
      eatenAt: ref.read(foodLogClockProvider)(),
    );
  }

  void _changeItems(void Function(List<ReviewItem> items) change) {
    if (!ref.mounted) return;
    if (state case final FoodLogReviewing review when !review.saving) {
      final items = [...review.items];
      change(items);
      state = review.copyWith(items: items);
    }
  }

  Future<Result<List<FoodEntry>>> _save(
    List<FoodItemDraft> items,
    DateTime eatenAt,
    FoodWriteAccessRequest askWrite,
  ) async {
    final now = ref.read(foodLogClockProvider)();
    if (validateFoodMeal(items, eatenAt: eatenAt, now: now) case final bad?) {
      return Err(bad);
    }
    final access = await askWrite();
    if (!ref.mounted) return const Err(FoodLogHealthFailure('Closed'));
    switch (access) {
      case Err(:final failure):
        return Err(failure);
      case Ok(value: FoodWriteAccess.denied):
        return const Err(FoodLogWriteDeniedFailure());
      case Ok(value: FoodWriteAccess.unavailable):
        return const Err(FoodLogHealthUnavailableFailure());
      case Ok():
        break;
    }
    final saved = await ref
        .read(foodLogRepositoryProvider)
        .saveMeal(items, eatenAt: eatenAt);
    if (saved is Ok && ref.mounted) ref.invalidate(foodEntriesForDayProvider);
    return saved;
  }

  void _logged(FoodLogMethod method, int items, {required bool edited}) => ref
      .read(analyticsProvider)
      .record(
        AnalyticsEvent.foodLogged(method: method, items: items, edited: edited),
      );
}
