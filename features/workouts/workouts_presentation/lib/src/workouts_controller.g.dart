// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'workouts_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The plan, the links, the "yes" answers and the workouts logged by hand
/// (`workouts.json`).
///
/// App-scoped, since Today's card, the Week tab's view and the setup all
/// read it. Each event writes through the repository and, when it's stored,
/// moves the state to what's stored; **when it isn't, the state stays as it
/// was** and the caller gets the `Err` to show in its own place, so a failed
/// save never blanks a plan that is on screen. A plan with no `workouts.json`
/// is `WorkoutsData.empty`.

@ProviderFor(WorkoutsController)
final workoutsControllerProvider = WorkoutsControllerProvider._();

/// The plan, the links, the "yes" answers and the workouts logged by hand
/// (`workouts.json`).
///
/// App-scoped, since Today's card, the Week tab's view and the setup all
/// read it. Each event writes through the repository and, when it's stored,
/// moves the state to what's stored; **when it isn't, the state stays as it
/// was** and the caller gets the `Err` to show in its own place, so a failed
/// save never blanks a plan that is on screen. A plan with no `workouts.json`
/// is `WorkoutsData.empty`.
final class WorkoutsControllerProvider
    extends $AsyncNotifierProvider<WorkoutsController, WorkoutsData> {
  /// The plan, the links, the "yes" answers and the workouts logged by hand
  /// (`workouts.json`).
  ///
  /// App-scoped, since Today's card, the Week tab's view and the setup all
  /// read it. Each event writes through the repository and, when it's stored,
  /// moves the state to what's stored; **when it isn't, the state stays as it
  /// was** and the caller gets the `Err` to show in its own place, so a failed
  /// save never blanks a plan that is on screen. A plan with no `workouts.json`
  /// is `WorkoutsData.empty`.
  WorkoutsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: _retryUnlessFailure,
        name: r'workoutsControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$workoutsControllerHash();

  @$internal
  @override
  WorkoutsController create() => WorkoutsController();
}

String _$workoutsControllerHash() =>
    r'bf1f456a7a814bac901d6d769d01e4c9df13c734';

/// The plan, the links, the "yes" answers and the workouts logged by hand
/// (`workouts.json`).
///
/// App-scoped, since Today's card, the Week tab's view and the setup all
/// read it. Each event writes through the repository and, when it's stored,
/// moves the state to what's stored; **when it isn't, the state stays as it
/// was** and the caller gets the `Err` to show in its own place, so a failed
/// save never blanks a plan that is on screen. A plan with no `workouts.json`
/// is `WorkoutsData.empty`.

abstract class _$WorkoutsController extends $AsyncNotifier<WorkoutsData> {
  FutureOr<WorkoutsData> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<WorkoutsData>, WorkoutsData>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<WorkoutsData>, WorkoutsData>,
              AsyncValue<WorkoutsData>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
