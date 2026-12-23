// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'week_promise_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The promise of the week starting [weekStart], for screens that only need
/// to word a check-in: `null` for none, while it's read, when it can't be
/// read, and where there are no promises ([promiseSupportAvailableProvider]).

@ProviderFor(weekPromise)
final weekPromiseProvider = WeekPromiseFamily._();

/// The promise of the week starting [weekStart], for screens that only need
/// to word a check-in: `null` for none, while it's read, when it can't be
/// read, and where there are no promises ([promiseSupportAvailableProvider]).

final class WeekPromiseProvider
    extends $FunctionalProvider<WeekPromise?, WeekPromise?, WeekPromise?>
    with $Provider<WeekPromise?> {
  /// The promise of the week starting [weekStart], for screens that only need
  /// to word a check-in: `null` for none, while it's read, when it can't be
  /// read, and where there are no promises ([promiseSupportAvailableProvider]).
  WeekPromiseProvider._({
    required WeekPromiseFamily super.from,
    required DateTime super.argument,
  }) : super(
         retry: null,
         name: r'weekPromiseProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$weekPromiseHash();

  @override
  String toString() {
    return r'weekPromiseProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<WeekPromise?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  WeekPromise? create(Ref ref) {
    final argument = this.argument as DateTime;
    return weekPromise(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(WeekPromise? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<WeekPromise?>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is WeekPromiseProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$weekPromiseHash() => r'0f6d80f95d7b22af1da7a49950243490d7337c14';

/// The promise of the week starting [weekStart], for screens that only need
/// to word a check-in: `null` for none, while it's read, when it can't be
/// read, and where there are no promises ([promiseSupportAvailableProvider]).

final class WeekPromiseFamily extends $Family
    with $FunctionalFamilyOverride<WeekPromise?, DateTime> {
  WeekPromiseFamily._()
    : super(
        retry: null,
        name: r'weekPromiseProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The promise of the week starting [weekStart], for screens that only need
  /// to word a check-in: `null` for none, while it's read, when it can't be
  /// read, and where there are no promises ([promiseSupportAvailableProvider]).

  WeekPromiseProvider call(DateTime weekStart) =>
      WeekPromiseProvider._(argument: weekStart, from: this);

  @override
  String toString() => r'weekPromiseProvider';
}

/// The promise for the week starting [weekStart] (a Friday, local midnight).

@ProviderFor(WeekPromiseController)
final weekPromiseControllerProvider = WeekPromiseControllerFamily._();

/// The promise for the week starting [weekStart] (a Friday, local midnight).
final class WeekPromiseControllerProvider
    extends $AsyncNotifierProvider<WeekPromiseController, WeekPromises> {
  /// The promise for the week starting [weekStart] (a Friday, local midnight).
  WeekPromiseControllerProvider._({
    required WeekPromiseControllerFamily super.from,
    required DateTime super.argument,
  }) : super(
         retry: retryUnlessFailure,
         name: r'weekPromiseControllerProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$weekPromiseControllerHash();

  @override
  String toString() {
    return r'weekPromiseControllerProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  WeekPromiseController create() => WeekPromiseController();

  @override
  bool operator ==(Object other) {
    return other is WeekPromiseControllerProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$weekPromiseControllerHash() =>
    r'b590f3a8324d43415dcd6a6f0a1ce473e1178fbc';

/// The promise for the week starting [weekStart] (a Friday, local midnight).

final class WeekPromiseControllerFamily extends $Family
    with
        $ClassFamilyOverride<
          WeekPromiseController,
          AsyncValue<WeekPromises>,
          WeekPromises,
          FutureOr<WeekPromises>,
          DateTime
        > {
  WeekPromiseControllerFamily._()
    : super(
        retry: retryUnlessFailure,
        name: r'weekPromiseControllerProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The promise for the week starting [weekStart] (a Friday, local midnight).

  WeekPromiseControllerProvider call(DateTime weekStart) =>
      WeekPromiseControllerProvider._(argument: weekStart, from: this);

  @override
  String toString() => r'weekPromiseControllerProvider';
}

/// The promise for the week starting [weekStart] (a Friday, local midnight).

abstract class _$WeekPromiseController extends $AsyncNotifier<WeekPromises> {
  late final _$args = ref.$arg as DateTime;
  DateTime get weekStart => _$args;

  FutureOr<WeekPromises> build(DateTime weekStart);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<WeekPromises>, WeekPromises>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<WeekPromises>, WeekPromises>,
              AsyncValue<WeekPromises>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}
