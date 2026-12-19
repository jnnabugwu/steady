// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'health_nudge.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Where the card's "Not now" is remembered. In memory by default;
/// `main.dart` binds a [FileCalAiCardSnoozeStore] on [healthNudgeSnoozeFile].
///
/// `keepAlive`: cheap and stateless (D6).

@ProviderFor(healthNudgeSnoozeStore)
final healthNudgeSnoozeStoreProvider = HealthNudgeSnoozeStoreProvider._();

/// Where the card's "Not now" is remembered. In memory by default;
/// `main.dart` binds a [FileCalAiCardSnoozeStore] on [healthNudgeSnoozeFile].
///
/// `keepAlive`: cheap and stateless (D6).

final class HealthNudgeSnoozeStoreProvider
    extends
        $FunctionalProvider<
          CalAiCardSnoozeStore,
          CalAiCardSnoozeStore,
          CalAiCardSnoozeStore
        >
    with $Provider<CalAiCardSnoozeStore> {
  /// Where the card's "Not now" is remembered. In memory by default;
  /// `main.dart` binds a [FileCalAiCardSnoozeStore] on [healthNudgeSnoozeFile].
  ///
  /// `keepAlive`: cheap and stateless (D6).
  HealthNudgeSnoozeStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'healthNudgeSnoozeStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$healthNudgeSnoozeStoreHash();

  @$internal
  @override
  $ProviderElement<CalAiCardSnoozeStore> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  CalAiCardSnoozeStore create(Ref ref) {
    return healthNudgeSnoozeStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CalAiCardSnoozeStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CalAiCardSnoozeStore>(value),
    );
  }
}

String _$healthNudgeSnoozeStoreHash() =>
    r'f3f904e7ae1a270b04ecfe0c4688f4aadd12f5be';

/// When the card's "Not now" was last tapped, or `null`.
///
/// `keepAlive`: it has to outlive Today's rebuilds, and it's one value.

@ProviderFor(HealthNudgeSnooze)
final healthNudgeSnoozeProvider = HealthNudgeSnoozeProvider._();

/// When the card's "Not now" was last tapped, or `null`.
///
/// `keepAlive`: it has to outlive Today's rebuilds, and it's one value.
final class HealthNudgeSnoozeProvider
    extends $AsyncNotifierProvider<HealthNudgeSnooze, DateTime?> {
  /// When the card's "Not now" was last tapped, or `null`.
  ///
  /// `keepAlive`: it has to outlive Today's rebuilds, and it's one value.
  HealthNudgeSnoozeProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'healthNudgeSnoozeProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$healthNudgeSnoozeHash();

  @$internal
  @override
  HealthNudgeSnooze create() => HealthNudgeSnooze();
}

String _$healthNudgeSnoozeHash() => r'8effeec11702b2ef01a366e828a640dea92ec935';

/// When the card's "Not now" was last tapped, or `null`.
///
/// `keepAlive`: it has to outlive Today's rebuilds, and it's one value.

abstract class _$HealthNudgeSnooze extends $AsyncNotifier<DateTime?> {
  FutureOr<DateTime?> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<DateTime?>, DateTime?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<DateTime?>, DateTime?>,
              AsyncValue<DateTime?>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
