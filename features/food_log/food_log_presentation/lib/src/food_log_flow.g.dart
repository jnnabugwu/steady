// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'food_log_flow.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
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

@ProviderFor(FoodLogFlow)
final foodLogFlowProvider = FoodLogFlowProvider._();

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
final class FoodLogFlowProvider
    extends $NotifierProvider<FoodLogFlow, FoodLogState> {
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

String _$foodLogFlowHash() => r'bf642011167b1786acc846a888480a91ce0c4de6';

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
