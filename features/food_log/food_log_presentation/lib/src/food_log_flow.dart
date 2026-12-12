import 'dart:async';

import 'package:analytics/analytics.dart';
import 'package:failures/failures.dart';
import 'package:flutter/foundation.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_presentation/src/food_entries.dart';
import 'package:food_log_presentation/src/food_macros.dart';
import 'package:food_log_presentation/src/pending_meals.dart';
import 'package:food_log_presentation/src/providers.dart';
import 'package:food_log_presentation/src/saved_foods.dart';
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

/// Where Log food is (issues #202, #231). A hand-written sealed state
/// rather than `AsyncValue`, like `PdfImportState` (CLAUDE.md §4): a meal
/// that couldn't be recorded keeps the words on screen with a card saying
/// so, while a save that fails keeps the review on screen to try again.
///
/// ```text
/// describing ──estimateMeal──► starting ──► sent (back to Today, where
///   │   ▲                          │          the estimate runs on)
///   │   └──── not recorded ────────┘
///   └──startAddingByHand──► addingByHand ──addFoodByHand──► saved
///
/// loadingReview ──openPendingReview──► reviewing ──saveMeal──► saved
///                             └──────► reviewGone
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
///
/// search ──searchFoods──► search(searching) ──► search(hits, or why not)
///   ▲                                               │
///   │                        chooseSearchedProduct ─┴─► scanning(barcode)
///   └──────── back ◄─── productFound / productMissing ◄──┘
/// ```
sealed class FoodLogState {
  const FoodLogState();
}

/// The words, typed or said (kept by the screen). [notRecorded] when the
/// last Estimate couldn't record the meal on the iPhone, so nothing was
/// sent.
final class FoodLogDescribing extends FoodLogState {
  /// Creates the state.
  const FoodLogDescribing({this.notRecorded = false});

  /// Whether the meal couldn't be recorded (nothing was sent).
  final bool notRecorded;
}

/// Estimate was tapped: the meal is being recorded on the iPhone before
/// it's sent.
final class FoodLogStarting extends FoodLogState {
  /// Creates the state.
  const FoodLogStarting();
}

/// The meal [mealId] is recorded and its estimate runs in the background
/// (#231): the app goes back to Today, where it's a row.
final class FoodLogSent extends FoodLogState {
  /// Creates the state.
  const FoodLogSent(this.mealId);

  /// The waiting meal's id.
  final String mealId;
}

/// A waiting meal's review is being read.
final class FoodLogLoadingReview extends FoodLogState {
  /// Creates the state.
  const FoodLogLoadingReview();
}

/// The review was opened for a meal that isn't waiting any more, or has
/// nothing to review.
final class FoodLogReviewGone extends FoodLogState {
  /// Creates the state.
  const FoodLogReviewGone();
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
  FoodMacroTotals get totalMacros {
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

  /// Whether [toSave] can be kept as one saved food (the Save switch,
  /// #237): its added-up calories and macros are what one Health entry
  /// takes ([validateFoodItem]), and its amount fits a saved food
  /// ([savedFoodAmountFits]; see [saveAmountTooLong]).
  bool get canKeepAsOneFood {
    final items = toSave;
    if (items.isEmpty) return false;
    final food = combinedFoodDraft(items);
    return !saveAmountTooLong &&
        validateFoodItem(
              kcal: food.kcal,
              proteinGrams: food.proteinGrams,
              carbsGrams: food.carbsGrams,
              fatGrams: food.fatGrams,
            ) ==
            null;
  }

  /// Whether [toSave]'s amount is what stops it being kept as a saved food:
  /// longer than [savedFoodMaxTextChars]. The amount is only kept for one
  /// item, and the review lets the person shorten it.
  bool get saveAmountTooLong {
    final items = toSave;
    return items.isNotEmpty &&
        !savedFoodAmountFits(combinedFoodDraft(items).amount);
  }

  /// The name the Save switch suggests (#237): the item's name for one
  /// item, the names joined for several ("Eggs, toast, latte"), cut to what
  /// a saved food's name takes.
  String get suggestedSaveName {
    final names = [
      for (final item in toSave)
        if (item.name?.trim() case final name? when name.isNotEmpty) name,
    ];
    return capSavedFoodText(names.join(', '));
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

/// Search foods (#285). Saved and recent foods are matched as the person
/// types (the screen's); this holds the Open Food Facts search, sent only
/// on submit: [query] once submitted, [searching] while it's out, then
/// [hits] (maybe none) or [failure].
final class FoodLogSearch extends FoodLogState {
  /// Creates the state.
  const FoodLogSearch({
    this.query,
    this.searching = false,
    this.hits,
    this.failure,
  });

  /// What was last searched for, or `null` before any search.
  final String? query;

  /// Whether Open Food Facts is being searched.
  final bool searching;

  /// What it found with calories, best first, or `null` before an answer.
  final List<FoodSearchHit>? hits;

  /// Why the search didn't work, or `null`.
  final ProductLookupFailure? failure;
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

/// Log food's flow (issues #202, #231): describe a meal and send it for an
/// estimate in the background, or add it by hand; and review a waiting
/// meal's estimate and save it to Apple Health. One public method per
/// domain event (CLAUDE.md §4).
///
/// **The person never waits on an estimate.** Estimate records the meal
/// on the iPhone and hands it to [PendingMeals], which sends it in the
/// background; the screen then closes ([FoodLogSent]) and the meal is a
/// row on Today. Its Review opens this flow again on that meal
/// ([openPendingReview]).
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
/// **Searching by name is free too** (#285): [searchFoods] sends the typed
/// text to Open Food Facts (`foodSearchProvider`), only when the person
/// submits it, with the same metadata as a barcode; a result chosen
/// ([chooseSearchedProduct]) is looked up by its barcode, then the same
/// amount step and review. Back from those returns to the results.
///
/// Auto-dispose: it belongs to the screen. Closing it without saving
/// leaves a waiting meal waiting.
@riverpod
class FoodLogFlow extends _$FoodLogFlow {
  /// The waiting meal being reviewed.
  PendingEstimate? _meal;

  /// The label step to go back to from the review (#239), with the
  /// person's numbers and servings.
  FoodLogLabelRead? _labelStep;

  /// The amount step to go back to from the review (#238), with the amount
  /// chosen.
  FoodLogProductFound? _productStep;

  /// The search to go back to from a product chosen from it (#285).
  FoodLogSearch? _searchStep;

  /// Where Add by hand was opened from, when Back should return there
  /// rather than to the words (a label that couldn't be read).
  FoodLogState? _byHandFrom;

  /// Bumped whenever the person moves on, so a scan or lookup still in
  /// flight from before is dropped when it answers.
  var _generation = 0;

  @override
  FoodLogState build() => const FoodLogDescribing();

  /// Domain event: MealEstimateStarted. Records [words] (typed, or
  /// [spoken]) as a meal on this iPhone and sends it for an estimate in
  /// [locale], in the background ([PendingMeals.estimateMealInBackground]).
  /// Then [FoodLogSent], or back to the words if it couldn't be recorded.
  Future<void> estimateMeal(
    String words, {
    required String locale,
    bool spoken = false,
  }) async {
    if (!ref.mounted || state is! FoodLogDescribing) return;
    final text = words.trim();
    if (text.isEmpty) return;
    state = const FoodLogStarting();
    final started = await ref
        .read(pendingMealsProvider.notifier)
        .estimateMealInBackground(
          kind: FoodEstimateKind.described,
          locale: locale,
          text: text,
          spoken: spoken,
        );
    if (!ref.mounted) return;
    state = switch (started) {
      Ok(value: final meal) => FoodLogSent(meal.id),
      Err() => const FoodLogDescribing(notRecorded: true),
    };
  }

  /// Opens the review of the waiting meal [mealId] (its row's Review, the
  /// banner, or its notification): [FoodLogReviewing] when its estimate is
  /// back with items, else [FoodLogReviewGone].
  Future<void> openPendingReview(String mealId) async {
    if (!ref.mounted) return;
    state = const FoodLogLoadingReview();
    final meals = await ref.read(pendingEstimateRepositoryProvider).pending();
    if (!ref.mounted) return;
    // One reviewed or discarded this run counts as gone, even if the store
    // hasn't taken it yet, so it's never saved twice.
    final left = ref.read(pendingMealsProvider.notifier).hasLeft(mealId);
    final meal = switch (meals) {
      Ok(:final value) when !left =>
        value.where((m) => m.id == mealId).firstOrNull,
      _ => null,
    };
    final estimate = meal?.estimate;
    if (meal == null ||
        estimate == null ||
        estimate.notFood ||
        estimate.items.isEmpty) {
      state = const FoodLogReviewGone();
      return;
    }
    _meal = meal;
    ref.read(readyEstimateBannerProvider.notifier).clearFor(mealId);
    state = _reviewOf(estimate);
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
        before is FoodLogStarting) {
      return false;
    }
    if (before case FoodLogReviewing(saving: true)) return false;
    if (before case FoodLogAddingByHand(saving: true)) return false;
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
        before is FoodLogStarting) {
      return false;
    }
    if (before case FoodLogReviewing(saving: true)) return false;
    if (before case FoodLogAddingByHand(saving: true)) return false;
    final generation = ++_generation;
    _searchStep = null;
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

  /// Domain event: FoodsSearched. Searches Open Food Facts for [text]
  /// (#285), in [language] and English: the results, or why there are
  /// none. Only when the person submits it (Open Food Facts allows about 10
  /// searches a minute, and asks apps not to search as people type). Free:
  /// Open Food Facts gets the text plus the request's usual metadata
  /// (User-Agent, IP address), and no account or identifier. Text under 2
  /// or over 100 characters isn't sent ([foodSearchQuery]).
  Future<void> searchFoods(String text, {String? language}) async {
    if (!ref.mounted) return;
    final before = state;
    if (before is! FoodLogDescribing && before is! FoodLogSearch) return;
    if (before case FoodLogSearch(searching: true)) return;
    final query = foodSearchQuery(text);
    if (query == null) return;
    final generation = ++_generation;
    state = FoodLogSearch(query: query, searching: true);
    final found = await ref
        .read(foodSearchProvider)
        .search(query, language: language);
    if (!ref.mounted || generation != _generation || state is! FoodLogSearch) {
      return;
    }
    state = switch (found) {
      Ok(:final value) => FoodLogSearch(query: query, hits: value),
      Err(:final failure) => FoodLogSearch(
        query: query,
        failure: failure is ProductLookupFailure
            ? failure
            : ProductLookupServerFailure(cause: failure),
      ),
    };
  }

  /// Domain event: SearchedProductChosen. The person picked [hit] from the
  /// search's results (#285): it's looked up by its barcode, as if scanned,
  /// for the amount step (or why there's nothing to log). Back returns to
  /// the results.
  Future<void> chooseSearchedProduct(FoodSearchHit hit) async {
    if (!ref.mounted) return;
    final search = state;
    if (search is! FoodLogSearch || search.searching) return;
    _searchStep = search;
    await _lookUp(hit.code);
  }

  /// "Describe it" when a barcode, or a search (#285), gave nothing to
  /// log: the words, empty.
  void describeInstead() {
    if (!ref.mounted) return;
    if (state is! FoodLogProductMissing && state is! FoodLogSearch) return;
    _searchStep = null;
    _generation++;
    state = const FoodLogDescribing();
  }

  /// The not-recorded card's Edit: back to the words without the card.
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
    // From a label that couldn't be read, or a search (#285), Back returns
    // there.
    _byHandFrom = switch (state) {
      FoodLogLabelUnread() => state,
      FoodLogSearch(searching: false) => state,
      FoodLogSearch() => const FoodLogSearch(),
      _ => null,
    };
    state = const FoodLogAddingByHand();
  }

  /// Back from Add by hand: to the words, or, opened on a label that
  /// couldn't be read, to that card. Back from a label's review: to the
  /// label step with the person's numbers and servings kept (#239); from a
  /// barcode's review, to its amount step (#238); from a product chosen
  /// from a search, to the results (#285). Ignored while saving.
  void backToWords() {
    if (!ref.mounted) return;
    switch (state) {
      case FoodLogReviewing(saving: false, source: FoodReviewSource.label)
          when _labelStep != null:
        state = _labelStep!;
      case FoodLogReviewing(saving: false, source: FoodReviewSource.barcode)
          when _productStep != null:
        state = _productStep!;
      case FoodLogProductFound() ||
              FoodLogProductMissing() ||
              FoodLogScanning(barcode: _?)
          when _searchStep != null:
        _generation++;
        state = _searchStep!;
      case FoodLogAddingByHand(saving: false) when _byHandFrom != null:
        state = _byHandFrom!;
      case FoodLogAddingByHand(saving: false):
        state = const FoodLogDescribing();
      case _:
        break;
    }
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
  /// the first time). With [saveAs] (the Save switch on, #237), the meal is
  /// also kept as one saved food by that name ([combinedFoodDraft]), once
  /// it's in Health. Returns whether it was saved.
  Future<bool> saveMeal({
    required FoodWriteAccessRequest askWrite,
    String? saveAs,
  }) async {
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
        final pending = ref.read(pendingMealsProvider.notifier);
        var method = FoodLogMethod.typed;
        if (_meal case final meal?) {
          _meal = null;
          if (meal.kind == FoodEstimateKind.photo) {
            method = FoodLogMethod.photo;
          } else if (pending.wasSpoken(meal.id)) {
            method = FoodLogMethod.voice;
          }
          // Saved to Health: the meal stops waiting, so it counts once.
          // If the store can't take that, PendingMeals still hides it, won't
          // open its review again, and writes it on the next resume.
          await pending.markMealReviewed(meal.id);
          if (!ref.mounted) return true;
        }
        if (saveAs != null) {
          await _keepAsSavedFood(items, saveAs);
          if (!ref.mounted) return true;
        }
        _logged(
          switch (review.source) {
            FoodReviewSource.estimate => method,
            FoodReviewSource.label => FoodLogMethod.label,
            FoodReviewSource.barcode =>
              _searchStep == null
                  ? FoodLogMethod.barcode
                  : FoodLogMethod.search,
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
  /// the anonymous `food_logged` usage event, if sharing is on). With
  /// [saveAs] it's also kept as a saved food by that name (#237). When it
  /// [replaces] a waiting meal (its row's Add by hand), that meal is
  /// discarded once this is saved. Returns whether it was saved.
  Future<bool> addFoodByHand(
    FoodItemDraft item, {
    required DateTime eatenAt,
    required FoodWriteAccessRequest askWrite,
    String? saveAs,
    String? replaces,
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
        if (replaces != null) {
          // As with a review: a failed discard still takes the meal off
          // Today, and PendingMeals writes it again on the next resume.
          await ref
              .read(pendingMealsProvider.notifier)
              .discardPendingMeal(replaces);
          if (!ref.mounted) return true;
        }
        if (saveAs != null) {
          await _keepAsSavedFood([item.copyWith(estimated: false)], saveAs);
          if (!ref.mounted) return true;
        }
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

  /// The review of [estimate], eaten when the meal was taken or described
  /// (no later than now).
  FoodLogReviewing _reviewOf(FoodEstimate estimate) {
    _reviewedCount = estimate.items.length;
    final now = ref.read(foodLogClockProvider)();
    final taken = _meal?.createdAt.toLocal();
    return FoodLogReviewing(
      items: [for (final item in estimate.items) ReviewItem.estimated(item)],
      eatenAt: taken == null || taken.isAfter(now) ? now : taken,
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

  /// Keeps [items], just saved to Health, as one saved food named [name]
  /// (#237). The food is in Health either way, so a failure here doesn't
  /// undo that: it's reported (`FlutterError.reportError`) and the screen
  /// closes as usual. The Save switch is only offered for names, amounts
  /// and numbers that pass [validateSavedFood] (see
  /// `FoodLogReviewing.canKeepAsOneFood`; names are capped at
  /// [savedFoodMaxTextChars]), so what's left is a file-system error.
  Future<void> _keepAsSavedFood(List<FoodItemDraft> items, String name) async {
    final food = combinedFoodDraft(items, name: name);
    final kept = await ref.read(savedFoodRepositoryProvider).addSavedFood(food);
    if (!ref.mounted) return;
    switch (kept) {
      case Ok():
        ref.invalidate(savedFoodsProvider);
      case Err(:final failure):
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: failure,
            library: 'food_log_presentation',
            context: ErrorDescription('while keeping a saved food'),
          ),
        );
    }
  }

  void _logged(FoodLogMethod method, int items, {required bool edited}) => ref
      .read(analyticsProvider)
      .record(
        AnalyticsEvent.foodLogged(method: method, items: items, edited: edited),
      );
}
