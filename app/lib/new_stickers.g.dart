// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'new_stickers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Whether tonight's stone is still landing, or Charles is still reacting to
/// it.
///
/// `keepAlive`: it holds a timer that Today's rebuilds must not lose.

@ProviderFor(StoneLanding)
final stoneLandingProvider = StoneLandingProvider._();

/// Whether tonight's stone is still landing, or Charles is still reacting to
/// it.
///
/// `keepAlive`: it holds a timer that Today's rebuilds must not lose.
final class StoneLandingProvider extends $NotifierProvider<StoneLanding, bool> {
  /// Whether tonight's stone is still landing, or Charles is still reacting to
  /// it.
  ///
  /// `keepAlive`: it holds a timer that Today's rebuilds must not lose.
  StoneLandingProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'stoneLandingProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$stoneLandingHash();

  @$internal
  @override
  StoneLanding create() => StoneLanding();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$stoneLandingHash() => r'c2cccfc854d2a7754ab1505276dbc41eba31f60b';

/// Whether tonight's stone is still landing, or Charles is still reacting to
/// it.
///
/// `keepAlive`: it holds a timer that Today's rebuilds must not lose.

abstract class _$StoneLanding extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
