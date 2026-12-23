// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'reminder_settings_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The check-in reminder's setting (#211), for Settings, Today's offer
/// (#396), the promise editor and onboarding. Turning it on shows iOS's
/// notification permission sheet, always from a screen that says what the
/// reminder is first.
///
/// Each saved answer is a `checkin_reminder_answered` usage event.
///
/// Every change re-runs [ReminderSync.syncCheckInReminders], so the phone's
/// schedule follows at once.

@ProviderFor(ReminderSettingsController)
final reminderSettingsControllerProvider =
    ReminderSettingsControllerProvider._();

/// The check-in reminder's setting (#211), for Settings, Today's offer
/// (#396), the promise editor and onboarding. Turning it on shows iOS's
/// notification permission sheet, always from a screen that says what the
/// reminder is first.
///
/// Each saved answer is a `checkin_reminder_answered` usage event.
///
/// Every change re-runs [ReminderSync.syncCheckInReminders], so the phone's
/// schedule follows at once.
final class ReminderSettingsControllerProvider
    extends
        $AsyncNotifierProvider<
          ReminderSettingsController,
          ReminderSettingsView
        > {
  /// The check-in reminder's setting (#211), for Settings, Today's offer
  /// (#396), the promise editor and onboarding. Turning it on shows iOS's
  /// notification permission sheet, always from a screen that says what the
  /// reminder is first.
  ///
  /// Each saved answer is a `checkin_reminder_answered` usage event.
  ///
  /// Every change re-runs [ReminderSync.syncCheckInReminders], so the phone's
  /// schedule follows at once.
  ReminderSettingsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: _retryUnlessFailure,
        name: r'reminderSettingsControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$reminderSettingsControllerHash();

  @$internal
  @override
  ReminderSettingsController create() => ReminderSettingsController();
}

String _$reminderSettingsControllerHash() =>
    r'374ec624d17e8a0e9241a4a42a5ec4a704943418';

/// The check-in reminder's setting (#211), for Settings, Today's offer
/// (#396), the promise editor and onboarding. Turning it on shows iOS's
/// notification permission sheet, always from a screen that says what the
/// reminder is first.
///
/// Each saved answer is a `checkin_reminder_answered` usage event.
///
/// Every change re-runs [ReminderSync.syncCheckInReminders], so the phone's
/// schedule follows at once.

abstract class _$ReminderSettingsController
    extends $AsyncNotifier<ReminderSettingsView> {
  FutureOr<ReminderSettingsView> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<AsyncValue<ReminderSettingsView>, ReminderSettingsView>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<ReminderSettingsView>,
                ReminderSettingsView
              >,
              AsyncValue<ReminderSettingsView>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
