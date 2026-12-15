// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'workout_reminder_settings_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The workout reminders' switches (#295): Settings, the plan screens' setup
/// and onboarding's screen 9 all change them through this.
///
/// Turning one on is the only thing that shows iOS's notification permission
/// sheet for the workout reminders, and the screen that offers the switch
/// says first what it sends (`WorkoutReminderCopy.morningLine`,
/// `eveningLine`). Every change re-runs
/// `WorkoutReminderSync.syncWorkoutReminders`, so the phone's schedule
/// follows at once.
///
/// `keepAlive`: the app layer calls it from a route callback with no widget
/// watching, and it must outlive that call; the settings file is the state.

@ProviderFor(WorkoutReminderSettingsController)
final workoutReminderSettingsControllerProvider =
    WorkoutReminderSettingsControllerProvider._();

/// The workout reminders' switches (#295): Settings, the plan screens' setup
/// and onboarding's screen 9 all change them through this.
///
/// Turning one on is the only thing that shows iOS's notification permission
/// sheet for the workout reminders, and the screen that offers the switch
/// says first what it sends (`WorkoutReminderCopy.morningLine`,
/// `eveningLine`). Every change re-runs
/// `WorkoutReminderSync.syncWorkoutReminders`, so the phone's schedule
/// follows at once.
///
/// `keepAlive`: the app layer calls it from a route callback with no widget
/// watching, and it must outlive that call; the settings file is the state.
final class WorkoutReminderSettingsControllerProvider
    extends
        $AsyncNotifierProvider<
          WorkoutReminderSettingsController,
          WorkoutReminderSettingsView
        > {
  /// The workout reminders' switches (#295): Settings, the plan screens' setup
  /// and onboarding's screen 9 all change them through this.
  ///
  /// Turning one on is the only thing that shows iOS's notification permission
  /// sheet for the workout reminders, and the screen that offers the switch
  /// says first what it sends (`WorkoutReminderCopy.morningLine`,
  /// `eveningLine`). Every change re-runs
  /// `WorkoutReminderSync.syncWorkoutReminders`, so the phone's schedule
  /// follows at once.
  ///
  /// `keepAlive`: the app layer calls it from a route callback with no widget
  /// watching, and it must outlive that call; the settings file is the state.
  WorkoutReminderSettingsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: _retryUnlessFailure,
        name: r'workoutReminderSettingsControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() =>
      _$workoutReminderSettingsControllerHash();

  @$internal
  @override
  WorkoutReminderSettingsController create() =>
      WorkoutReminderSettingsController();
}

String _$workoutReminderSettingsControllerHash() =>
    r'170b3034f5dcac01e91f3e9ee046dede27d05b3e';

/// The workout reminders' switches (#295): Settings, the plan screens' setup
/// and onboarding's screen 9 all change them through this.
///
/// Turning one on is the only thing that shows iOS's notification permission
/// sheet for the workout reminders, and the screen that offers the switch
/// says first what it sends (`WorkoutReminderCopy.morningLine`,
/// `eveningLine`). Every change re-runs
/// `WorkoutReminderSync.syncWorkoutReminders`, so the phone's schedule
/// follows at once.
///
/// `keepAlive`: the app layer calls it from a route callback with no widget
/// watching, and it must outlive that call; the settings file is the state.

abstract class _$WorkoutReminderSettingsController
    extends $AsyncNotifier<WorkoutReminderSettingsView> {
  FutureOr<WorkoutReminderSettingsView> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              AsyncValue<WorkoutReminderSettingsView>,
              WorkoutReminderSettingsView
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<WorkoutReminderSettingsView>,
                WorkoutReminderSettingsView
              >,
              AsyncValue<WorkoutReminderSettingsView>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
