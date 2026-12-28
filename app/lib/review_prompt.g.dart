// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'review_prompt.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// How Steady asks for a review: `null` except on the iPhone, where
/// `appProviderOverridesFor(isIOS: true)` binds it. With none, nothing asks
/// and there's no [RateSteadyCard].
///
/// `keepAlive`: cheap and stateless.

@ProviderFor(reviewRequester)
final reviewRequesterProvider = ReviewRequesterProvider._();

/// How Steady asks for a review: `null` except on the iPhone, where
/// `appProviderOverridesFor(isIOS: true)` binds it. With none, nothing asks
/// and there's no [RateSteadyCard].
///
/// `keepAlive`: cheap and stateless.

final class ReviewRequesterProvider
    extends
        $FunctionalProvider<
          ReviewRequester?,
          ReviewRequester?,
          ReviewRequester?
        >
    with $Provider<ReviewRequester?> {
  /// How Steady asks for a review: `null` except on the iPhone, where
  /// `appProviderOverridesFor(isIOS: true)` binds it. With none, nothing asks
  /// and there's no [RateSteadyCard].
  ///
  /// `keepAlive`: cheap and stateless.
  ReviewRequesterProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'reviewRequesterProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$reviewRequesterHash();

  @$internal
  @override
  $ProviderElement<ReviewRequester?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ReviewRequester? create(Ref ref) {
    return reviewRequester(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ReviewRequester? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ReviewRequester?>(value),
    );
  }
}

String _$reviewRequesterHash() => r'1787cf1fae2e5b063035abc80a220d4c53b2a2fc';

/// Decides when to ask.
///
/// `keepAlive`: it waits for a stone to land, across Today's rebuilds.

@ProviderFor(ReviewPrompt)
final reviewPromptProvider = ReviewPromptProvider._();

/// Decides when to ask.
///
/// `keepAlive`: it waits for a stone to land, across Today's rebuilds.
final class ReviewPromptProvider extends $NotifierProvider<ReviewPrompt, void> {
  /// Decides when to ask.
  ///
  /// `keepAlive`: it waits for a stone to land, across Today's rebuilds.
  ReviewPromptProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'reviewPromptProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$reviewPromptHash();

  @$internal
  @override
  ReviewPrompt create() => ReviewPrompt();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$reviewPromptHash() => r'4af6308c7ec507c932d30bf4624bfc9b68363626';

/// Decides when to ask.
///
/// `keepAlive`: it waits for a stone to land, across Today's rebuilds.

abstract class _$ReviewPrompt extends $Notifier<void> {
  void build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<void, void>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<void, void>,
              void,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Where the asks are kept. In memory by default; `main.dart` binds a
/// [FileReviewAskedStore] on [reviewPromptFile].
///
/// `keepAlive`: cheap; the file is the state.

@ProviderFor(reviewAskedStore)
final reviewAskedStoreProvider = ReviewAskedStoreProvider._();

/// Where the asks are kept. In memory by default; `main.dart` binds a
/// [FileReviewAskedStore] on [reviewPromptFile].
///
/// `keepAlive`: cheap; the file is the state.

final class ReviewAskedStoreProvider
    extends
        $FunctionalProvider<
          ReviewAskedStore,
          ReviewAskedStore,
          ReviewAskedStore
        >
    with $Provider<ReviewAskedStore> {
  /// Where the asks are kept. In memory by default; `main.dart` binds a
  /// [FileReviewAskedStore] on [reviewPromptFile].
  ///
  /// `keepAlive`: cheap; the file is the state.
  ReviewAskedStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'reviewAskedStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$reviewAskedStoreHash();

  @$internal
  @override
  $ProviderElement<ReviewAskedStore> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ReviewAskedStore create(Ref ref) {
    return reviewAskedStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ReviewAskedStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ReviewAskedStore>(value),
    );
  }
}

String _$reviewAskedStoreHash() => r'eaca9abefe0ad12af3c198f8fa105c465a749399';
