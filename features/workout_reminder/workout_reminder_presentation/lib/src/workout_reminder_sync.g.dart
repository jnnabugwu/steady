// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'workout_reminder_sync.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Brings the phone's workout notifications in line with Steady (#295). Run
/// at launch, on every return to the app, after every answer or workout
/// read, and when an answer arrives while Steady is running:
///
/// 1. **Saves "Yes, I did" answers given on the lock screen** as "yes"
///    answers for each item they asked about, through the workout week's
///    own controller (so the card and Week update). Each is cleared only
///    once every item is saved, so a failure leaves it for next time. This
///    happens even when the reminders have since been turned off. "Not
///    today" was never kept: it saves nothing.
/// 2. **Schedules the next week** ([workoutReminderNotices]), from the plan,
///    what Health recorded and the "yes" answers; or none while both are
///    off. If the settings, the plan or Health can't be read, the schedule
///    is left as it is until the next sync: a locked iPhone can't read
///    Health, and counting that as no workouts would say the whole plan is
///    left.
///
/// Runs one at a time: a call made while one is running runs after it, so
/// two never read the same answers.
///
/// `keepAlive`: app-scoped, like the reminders themselves.

@ProviderFor(WorkoutReminderSync)
final workoutReminderSyncProvider = WorkoutReminderSyncProvider._();

/// Brings the phone's workout notifications in line with Steady (#295). Run
/// at launch, on every return to the app, after every answer or workout
/// read, and when an answer arrives while Steady is running:
///
/// 1. **Saves "Yes, I did" answers given on the lock screen** as "yes"
///    answers for each item they asked about, through the workout week's
///    own controller (so the card and Week update). Each is cleared only
///    once every item is saved, so a failure leaves it for next time. This
///    happens even when the reminders have since been turned off. "Not
///    today" was never kept: it saves nothing.
/// 2. **Schedules the next week** ([workoutReminderNotices]), from the plan,
///    what Health recorded and the "yes" answers; or none while both are
///    off. If the settings, the plan or Health can't be read, the schedule
///    is left as it is until the next sync: a locked iPhone can't read
///    Health, and counting that as no workouts would say the whole plan is
///    left.
///
/// Runs one at a time: a call made while one is running runs after it, so
/// two never read the same answers.
///
/// `keepAlive`: app-scoped, like the reminders themselves.
final class WorkoutReminderSyncProvider
    extends $NotifierProvider<WorkoutReminderSync, void> {
  /// Brings the phone's workout notifications in line with Steady (#295). Run
  /// at launch, on every return to the app, after every answer or workout
  /// read, and when an answer arrives while Steady is running:
  ///
  /// 1. **Saves "Yes, I did" answers given on the lock screen** as "yes"
  ///    answers for each item they asked about, through the workout week's
  ///    own controller (so the card and Week update). Each is cleared only
  ///    once every item is saved, so a failure leaves it for next time. This
  ///    happens even when the reminders have since been turned off. "Not
  ///    today" was never kept: it saves nothing.
  /// 2. **Schedules the next week** ([workoutReminderNotices]), from the plan,
  ///    what Health recorded and the "yes" answers; or none while both are
  ///    off. If the settings, the plan or Health can't be read, the schedule
  ///    is left as it is until the next sync: a locked iPhone can't read
  ///    Health, and counting that as no workouts would say the whole plan is
  ///    left.
  ///
  /// Runs one at a time: a call made while one is running runs after it, so
  /// two never read the same answers.
  ///
  /// `keepAlive`: app-scoped, like the reminders themselves.
  WorkoutReminderSyncProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'workoutReminderSyncProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$workoutReminderSyncHash();

  @$internal
  @override
  WorkoutReminderSync create() => WorkoutReminderSync();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$workoutReminderSyncHash() =>
    r'924f97b659351be67406a72ae8fdac394a5456b8';

/// Brings the phone's workout notifications in line with Steady (#295). Run
/// at launch, on every return to the app, after every answer or workout
/// read, and when an answer arrives while Steady is running:
///
/// 1. **Saves "Yes, I did" answers given on the lock screen** as "yes"
///    answers for each item they asked about, through the workout week's
///    own controller (so the card and Week update). Each is cleared only
///    once every item is saved, so a failure leaves it for next time. This
///    happens even when the reminders have since been turned off. "Not
///    today" was never kept: it saves nothing.
/// 2. **Schedules the next week** ([workoutReminderNotices]), from the plan,
///    what Health recorded and the "yes" answers; or none while both are
///    off. If the settings, the plan or Health can't be read, the schedule
///    is left as it is until the next sync: a locked iPhone can't read
///    Health, and counting that as no workouts would say the whole plan is
///    left.
///
/// Runs one at a time: a call made while one is running runs after it, so
/// two never read the same answers.
///
/// `keepAlive`: app-scoped, like the reminders themselves.

abstract class _$WorkoutReminderSync extends $Notifier<void> {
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
