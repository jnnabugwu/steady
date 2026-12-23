// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'week_promise_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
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
    r'329baa193f8212f1ed74caaee39b9c9f248f1835';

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
