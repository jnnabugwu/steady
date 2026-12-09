// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'log_weight.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Saving a weight to Health. `AsyncData(null)` until something happens;
/// `AsyncLoading` while saving; `AsyncError` with a typed [Failure] when it
/// couldn't be saved (a [HealthWriteDeniedFailure] when writing isn't
/// allowed).
///
/// Auto-dispose: it belongs to the screen.

@ProviderFor(LogWeightController)
final logWeightControllerProvider = LogWeightControllerProvider._();

/// Saving a weight to Health. `AsyncData(null)` until something happens;
/// `AsyncLoading` while saving; `AsyncError` with a typed [Failure] when it
/// couldn't be saved (a [HealthWriteDeniedFailure] when writing isn't
/// allowed).
///
/// Auto-dispose: it belongs to the screen.
final class LogWeightControllerProvider
    extends $AsyncNotifierProvider<LogWeightController, void> {
  /// Saving a weight to Health. `AsyncData(null)` until something happens;
  /// `AsyncLoading` while saving; `AsyncError` with a typed [Failure] when it
  /// couldn't be saved (a [HealthWriteDeniedFailure] when writing isn't
  /// allowed).
  ///
  /// Auto-dispose: it belongs to the screen.
  LogWeightControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'logWeightControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$logWeightControllerHash();

  @$internal
  @override
  LogWeightController create() => LogWeightController();
}

String _$logWeightControllerHash() =>
    r'29ec776167b76d92266abef03ed403ff62c2455b';

/// Saving a weight to Health. `AsyncData(null)` until something happens;
/// `AsyncLoading` while saving; `AsyncError` with a typed [Failure] when it
/// couldn't be saved (a [HealthWriteDeniedFailure] when writing isn't
/// allowed).
///
/// Auto-dispose: it belongs to the screen.

abstract class _$LogWeightController extends $AsyncNotifier<void> {
  FutureOr<void> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<void>, void>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<void>, void>,
              AsyncValue<void>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
