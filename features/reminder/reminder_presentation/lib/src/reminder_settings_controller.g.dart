// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'reminder_settings_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Settings → Check-in reminder (#211). Turning it on is the only thing in
/// Steady that shows iOS's notification permission sheet, and only from
/// this card, which says what the reminder is first.
///
/// Every change re-runs [ReminderSync.syncCheckInReminders], so the phone's
/// schedule follows at once.

@ProviderFor(ReminderSettingsController)
final reminderSettingsControllerProvider =
    ReminderSettingsControllerProvider._();

/// Settings → Check-in reminder (#211). Turning it on is the only thing in
/// Steady that shows iOS's notification permission sheet, and only from
/// this card, which says what the reminder is first.
///
/// Every change re-runs [ReminderSync.syncCheckInReminders], so the phone's
/// schedule follows at once.
final class ReminderSettingsControllerProvider
    extends
        $AsyncNotifierProvider<
          ReminderSettingsController,
          ReminderSettingsView
        > {
  /// Settings → Check-in reminder (#211). Turning it on is the only thing in
  /// Steady that shows iOS's notification permission sheet, and only from
  /// this card, which says what the reminder is first.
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
    r'196fd8b36b36aa683304950b7c7ed4dc1e8a1658';

/// Settings → Check-in reminder (#211). Turning it on is the only thing in
/// Steady that shows iOS's notification permission sheet, and only from
/// this card, which says what the reminder is first.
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
