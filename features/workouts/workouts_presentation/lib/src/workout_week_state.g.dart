// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'workout_week_state.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// What Apple Health recorded from [first] to [last] (local midnights,
/// inclusive), oldest first, read live and held in memory only (CLAUDE.md
/// §1, §7). Empty where there's no Health. A failed read is empty too, but
/// says so ([RecordedWorkouts.failed]): the plan and the person's own "yes"
/// answers still show without it, and the question stays quiet.
///
/// Auto-dispose, so the workouts live only while a screen shows them. The
/// app invalidates it on every return to the foreground, so a workout
/// recorded while Steady was away shows up.

@ProviderFor(recordedWorkouts)
final recordedWorkoutsProvider = RecordedWorkoutsFamily._();

/// What Apple Health recorded from [first] to [last] (local midnights,
/// inclusive), oldest first, read live and held in memory only (CLAUDE.md
/// §1, §7). Empty where there's no Health. A failed read is empty too, but
/// says so ([RecordedWorkouts.failed]): the plan and the person's own "yes"
/// answers still show without it, and the question stays quiet.
///
/// Auto-dispose, so the workouts live only while a screen shows them. The
/// app invalidates it on every return to the foreground, so a workout
/// recorded while Steady was away shows up.

final class RecordedWorkoutsProvider
    extends
        $FunctionalProvider<
          AsyncValue<RecordedWorkouts>,
          RecordedWorkouts,
          FutureOr<RecordedWorkouts>
        >
    with $FutureModifier<RecordedWorkouts>, $FutureProvider<RecordedWorkouts> {
  /// What Apple Health recorded from [first] to [last] (local midnights,
  /// inclusive), oldest first, read live and held in memory only (CLAUDE.md
  /// §1, §7). Empty where there's no Health. A failed read is empty too, but
  /// says so ([RecordedWorkouts.failed]): the plan and the person's own "yes"
  /// answers still show without it, and the question stays quiet.
  ///
  /// Auto-dispose, so the workouts live only while a screen shows them. The
  /// app invalidates it on every return to the foreground, so a workout
  /// recorded while Steady was away shows up.
  RecordedWorkoutsProvider._({
    required RecordedWorkoutsFamily super.from,
    required (DateTime, DateTime) super.argument,
  }) : super(
         retry: null,
         name: r'recordedWorkoutsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$recordedWorkoutsHash();

  @override
  String toString() {
    return r'recordedWorkoutsProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $FutureProviderElement<RecordedWorkouts> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<RecordedWorkouts> create(Ref ref) {
    final argument = this.argument as (DateTime, DateTime);
    return recordedWorkouts(ref, argument.$1, argument.$2);
  }

  @override
  bool operator ==(Object other) {
    return other is RecordedWorkoutsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$recordedWorkoutsHash() => r'004c87f904a8a5b2c9a9609cb9d9df908b60e348';

/// What Apple Health recorded from [first] to [last] (local midnights,
/// inclusive), oldest first, read live and held in memory only (CLAUDE.md
/// §1, §7). Empty where there's no Health. A failed read is empty too, but
/// says so ([RecordedWorkouts.failed]): the plan and the person's own "yes"
/// answers still show without it, and the question stays quiet.
///
/// Auto-dispose, so the workouts live only while a screen shows them. The
/// app invalidates it on every return to the foreground, so a workout
/// recorded while Steady was away shows up.

final class RecordedWorkoutsFamily extends $Family
    with
        $FunctionalFamilyOverride<
          FutureOr<RecordedWorkouts>,
          (DateTime, DateTime)
        > {
  RecordedWorkoutsFamily._()
    : super(
        retry: null,
        name: r'recordedWorkoutsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// What Apple Health recorded from [first] to [last] (local midnights,
  /// inclusive), oldest first, read live and held in memory only (CLAUDE.md
  /// §1, §7). Empty where there's no Health. A failed read is empty too, but
  /// says so ([RecordedWorkouts.failed]): the plan and the person's own "yes"
  /// answers still show without it, and the question stays quiet.
  ///
  /// Auto-dispose, so the workouts live only while a screen shows them. The
  /// app invalidates it on every return to the foreground, so a workout
  /// recorded while Steady was away shows up.

  RecordedWorkoutsProvider call(DateTime first, DateTime last) =>
      RecordedWorkoutsProvider._(argument: (first, last), from: this);

  @override
  String toString() => r'recordedWorkoutsProvider';
}

/// The workout week around [day] (normalised to local midnight inside):
/// the stored plan, links and answers with Health's workouts. Recomputes
/// after every answer ([workoutsControllerProvider]) without reading
/// Health again; Health is read again when [recordedWorkoutsProvider] is
/// invalidated.
///
/// Throws the storage's `Failure` into `AsyncError` when the plan can't be
/// read.

@ProviderFor(workoutWeekState)
final workoutWeekStateProvider = WorkoutWeekStateFamily._();

/// The workout week around [day] (normalised to local midnight inside):
/// the stored plan, links and answers with Health's workouts. Recomputes
/// after every answer ([workoutsControllerProvider]) without reading
/// Health again; Health is read again when [recordedWorkoutsProvider] is
/// invalidated.
///
/// Throws the storage's `Failure` into `AsyncError` when the plan can't be
/// read.

final class WorkoutWeekStateProvider
    extends
        $FunctionalProvider<
          AsyncValue<WorkoutWeekState>,
          WorkoutWeekState,
          FutureOr<WorkoutWeekState>
        >
    with $FutureModifier<WorkoutWeekState>, $FutureProvider<WorkoutWeekState> {
  /// The workout week around [day] (normalised to local midnight inside):
  /// the stored plan, links and answers with Health's workouts. Recomputes
  /// after every answer ([workoutsControllerProvider]) without reading
  /// Health again; Health is read again when [recordedWorkoutsProvider] is
  /// invalidated.
  ///
  /// Throws the storage's `Failure` into `AsyncError` when the plan can't be
  /// read.
  WorkoutWeekStateProvider._({
    required WorkoutWeekStateFamily super.from,
    required DateTime super.argument,
  }) : super(
         retry: _retryUnlessFailure,
         name: r'workoutWeekStateProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$workoutWeekStateHash();

  @override
  String toString() {
    return r'workoutWeekStateProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<WorkoutWeekState> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<WorkoutWeekState> create(Ref ref) {
    final argument = this.argument as DateTime;
    return workoutWeekState(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is WorkoutWeekStateProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$workoutWeekStateHash() => r'f505e1431fc733733c981745f9aa72bc6e261136';

/// The workout week around [day] (normalised to local midnight inside):
/// the stored plan, links and answers with Health's workouts. Recomputes
/// after every answer ([workoutsControllerProvider]) without reading
/// Health again; Health is read again when [recordedWorkoutsProvider] is
/// invalidated.
///
/// Throws the storage's `Failure` into `AsyncError` when the plan can't be
/// read.

final class WorkoutWeekStateFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<WorkoutWeekState>, DateTime> {
  WorkoutWeekStateFamily._()
    : super(
        retry: _retryUnlessFailure,
        name: r'workoutWeekStateProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The workout week around [day] (normalised to local midnight inside):
  /// the stored plan, links and answers with Health's workouts. Recomputes
  /// after every answer ([workoutsControllerProvider]) without reading
  /// Health again; Health is read again when [recordedWorkoutsProvider] is
  /// invalidated.
  ///
  /// Throws the storage's `Failure` into `AsyncError` when the plan can't be
  /// read.

  WorkoutWeekStateProvider call(DateTime day) =>
      WorkoutWeekStateProvider._(argument: day, from: this);

  @override
  String toString() => r'workoutWeekStateProvider';
}

/// Whether Today shows the workout card for [day]: only where the workout
/// week is bound and there's a plan or a workout this week (or it's still
/// reading). The app leaves the card out of Today's column otherwise, so a
/// hidden card takes no spacing.

@ProviderFor(todayWorkoutsVisible)
final todayWorkoutsVisibleProvider = TodayWorkoutsVisibleFamily._();

/// Whether Today shows the workout card for [day]: only where the workout
/// week is bound and there's a plan or a workout this week (or it's still
/// reading). The app leaves the card out of Today's column otherwise, so a
/// hidden card takes no spacing.

final class TodayWorkoutsVisibleProvider
    extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// Whether Today shows the workout card for [day]: only where the workout
  /// week is bound and there's a plan or a workout this week (or it's still
  /// reading). The app leaves the card out of Today's column otherwise, so a
  /// hidden card takes no spacing.
  TodayWorkoutsVisibleProvider._({
    required TodayWorkoutsVisibleFamily super.from,
    required DateTime super.argument,
  }) : super(
         retry: null,
         name: r'todayWorkoutsVisibleProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$todayWorkoutsVisibleHash();

  @override
  String toString() {
    return r'todayWorkoutsVisibleProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    final argument = this.argument as DateTime;
    return todayWorkoutsVisible(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is TodayWorkoutsVisibleProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$todayWorkoutsVisibleHash() =>
    r'574844654ce6ff71f3d53c34d6a7ea10229a183a';

/// Whether Today shows the workout card for [day]: only where the workout
/// week is bound and there's a plan or a workout this week (or it's still
/// reading). The app leaves the card out of Today's column otherwise, so a
/// hidden card takes no spacing.

final class TodayWorkoutsVisibleFamily extends $Family
    with $FunctionalFamilyOverride<bool, DateTime> {
  TodayWorkoutsVisibleFamily._()
    : super(
        retry: null,
        name: r'todayWorkoutsVisibleProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Whether Today shows the workout card for [day]: only where the workout
  /// week is bound and there's a plan or a workout this week (or it's still
  /// reading). The app leaves the card out of Today's column otherwise, so a
  /// hidden card takes no spacing.

  TodayWorkoutsVisibleProvider call(DateTime day) =>
      TodayWorkoutsVisibleProvider._(argument: day, from: this);

  @override
  String toString() => r'todayWorkoutsVisibleProvider';
}

/// The plan items the person answered "Not today" to, for one day: so the
/// question is gone after one answer.
///
/// In memory only, like Today's "Not tonight" for the coach: "no" isn't
/// kept anywhere, and a relaunch asks again. `keepAlive`, so it outlives
/// Today's rebuilds.

@ProviderFor(WorkoutQuestionDismissals)
final workoutQuestionDismissalsProvider = WorkoutQuestionDismissalsProvider._();

/// The plan items the person answered "Not today" to, for one day: so the
/// question is gone after one answer.
///
/// In memory only, like Today's "Not tonight" for the coach: "no" isn't
/// kept anywhere, and a relaunch asks again. `keepAlive`, so it outlives
/// Today's rebuilds.
final class WorkoutQuestionDismissalsProvider
    extends
        $NotifierProvider<
          WorkoutQuestionDismissals,
          Map<DateTime, Set<String>>
        > {
  /// The plan items the person answered "Not today" to, for one day: so the
  /// question is gone after one answer.
  ///
  /// In memory only, like Today's "Not tonight" for the coach: "no" isn't
  /// kept anywhere, and a relaunch asks again. `keepAlive`, so it outlives
  /// Today's rebuilds.
  WorkoutQuestionDismissalsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'workoutQuestionDismissalsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$workoutQuestionDismissalsHash();

  @$internal
  @override
  WorkoutQuestionDismissals create() => WorkoutQuestionDismissals();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Map<DateTime, Set<String>> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Map<DateTime, Set<String>>>(value),
    );
  }
}

String _$workoutQuestionDismissalsHash() =>
    r'a031cda81b14d2c4df18edf3262129f798494216';

/// The plan items the person answered "Not today" to, for one day: so the
/// question is gone after one answer.
///
/// In memory only, like Today's "Not tonight" for the coach: "no" isn't
/// kept anywhere, and a relaunch asks again. `keepAlive`, so it outlives
/// Today's rebuilds.

abstract class _$WorkoutQuestionDismissals
    extends $Notifier<Map<DateTime, Set<String>>> {
  Map<DateTime, Set<String>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<Map<DateTime, Set<String>>, Map<DateTime, Set<String>>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                Map<DateTime, Set<String>>,
                Map<DateTime, Set<String>>
              >,
              Map<DateTime, Set<String>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
