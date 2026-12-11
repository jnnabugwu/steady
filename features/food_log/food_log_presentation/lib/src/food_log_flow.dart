import 'dart:async';

import 'package:analytics/analytics.dart';
import 'package:failures/failures.dart';
import 'package:flutter/foundation.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_presentation/src/food_entries.dart';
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

/// The review screen: [items] to check and change, eaten at [eatenAt].
final class FoodLogReviewing extends FoodLogState {
  /// Creates the state.
  const FoodLogReviewing({
    required this.items,
    required this.eatenAt,
    this.saving = false,
    this.saveFailure,
  });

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
    saving: saving ?? this.saving,
    saveFailure: saveFailure,
  );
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

  /// Back to the words, from the review or from Add by hand. An estimate
  /// is kept: Estimate with the same words shows it again without asking
  /// for another. Ignored while saving.
  void backToWords() {
    if (!ref.mounted) return;
    switch (state) {
      case FoodLogReviewing(saving: false) ||
          FoodLogAddingByHand(saving: false):
        state = const FoodLogDescribing();
      case _:
        break;
    }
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
        if (saveAs != null) await _keepAsSavedFood(items, saveAs);
        if (!ref.mounted) return false;
        if (_meal case final meal?) {
          _meal = null;
          unawaited(
            ref.read(pendingEstimateRepositoryProvider).markReviewed(meal.id),
          );
        }
        _logged(
          _spoken ? FoodLogMethod.voice : FoodLogMethod.typed,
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
  /// [saveAs] it's also kept as a saved food by that name (#237). Returns
  /// whether it was saved.
  Future<bool> addFoodByHand(
    FoodItemDraft item, {
    required DateTime eatenAt,
    required FoodWriteAccessRequest askWrite,
    String? saveAs,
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
        if (saveAs != null) {
          await _keepAsSavedFood([item.copyWith(estimated: false)], saveAs);
        }
        if (!ref.mounted) return false;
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
