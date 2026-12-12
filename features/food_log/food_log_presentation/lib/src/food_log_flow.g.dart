// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'food_log_flow.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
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

@ProviderFor(FoodLogFlow)
final foodLogFlowProvider = FoodLogFlowProvider._();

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
final class FoodLogFlowProvider
    extends $NotifierProvider<FoodLogFlow, FoodLogState> {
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
  FoodLogFlowProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'foodLogFlowProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$foodLogFlowHash();

  @$internal
  @override
  FoodLogFlow create() => FoodLogFlow();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FoodLogState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FoodLogState>(value),
    );
  }
}

String _$foodLogFlowHash() => r'f499f144b4a591a529beb9e9f2af38fd218381fe';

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

abstract class _$FoodLogFlow extends $Notifier<FoodLogState> {
  FoodLogState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<FoodLogState, FoodLogState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<FoodLogState, FoodLogState>,
              FoodLogState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
