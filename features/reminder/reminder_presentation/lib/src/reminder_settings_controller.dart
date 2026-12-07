import 'package:failures/failures.dart';
import 'package:reminder_domain/reminder_domain.dart';
import 'package:reminder_presentation/src/providers.dart';
import 'package:reminder_presentation/src/reminder_sync.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'reminder_settings_controller.g.dart';

/// What Settings → Check-in reminder shows: the setting and whether iOS
/// lets Steady show notifications.
typedef ReminderSettingsView = ({
  ReminderSettings settings,
  ReminderPermission permission,
});

Duration? _retryUnlessFailure(int retryCount, Object error) =>
    error is Failure ? null : ProviderContainer.defaultRetry(retryCount, error);

/// Settings → Check-in reminder (#211). Turning it on is the only thing in
/// Steady that shows iOS's notification permission sheet, and only from
/// this card, which says what the reminder is first.
///
/// Every change re-runs [ReminderSync.syncCheckInReminders], so the phone's
/// schedule follows at once.
@Riverpod(retry: _retryUnlessFailure)
class ReminderSettingsController extends _$ReminderSettingsController {
  @override
  Future<ReminderSettingsView> build() async {
    final settings = switch (await ref
        .watch(reminderSettingsRepositoryProvider)
        .read()) {
      Ok(:final value) => value,
      Err(:final failure) => throw failure,
    };
    final permission = switch (await ref
        .watch(reminderSchedulerProvider)
        .permission()) {
      Ok(:final value) => value,
      Err(:final failure) => throw failure,
    };
    return (settings: settings, permission: permission);
  }

  /// Domain event: CheckInReminderTurnedOn.
  ///
  /// Asks iOS first (the sheet shows only if it never has). Only a yes
  /// turns the reminder on; a no leaves it off and the card points to iOS
  /// Settings.
  Future<void> turnOnCheckInReminder() async {
    final current = state.value;
    if (!ref.mounted || state.isLoading || current == null) return;
    state = const AsyncLoading();
    final asked = await ref.read(reminderSchedulerProvider).requestPermission();
    if (!ref.mounted) return;
    switch (asked) {
      case Err(:final failure):
        state = AsyncError(failure, StackTrace.current);
      case Ok(value: final permission)
          when permission != ReminderPermission.allowed:
        state = AsyncData((settings: current.settings, permission: permission));
      case Ok(value: final permission):
        await _save(
          current.settings.copyWith(enabled: true),
          permission: permission,
        );
    }
  }

  /// Domain event: CheckInReminderTurnedOff.
  Future<void> turnOffCheckInReminder() async {
    final current = state.value;
    if (!ref.mounted || state.isLoading || current == null) return;
    state = const AsyncLoading();
    await _save(
      current.settings.copyWith(enabled: false),
      permission: current.permission,
    );
  }

  /// Domain event: CheckInReminderTimeChanged.
  Future<void> changeCheckInReminderTime({
    required int hour,
    required int minute,
  }) async {
    final current = state.value;
    if (!ref.mounted || state.isLoading || current == null) return;
    state = const AsyncLoading();
    await _save(
      current.settings.copyWith(hour: hour, minute: minute),
      permission: current.permission,
    );
  }

  /// Opens Steady's page in iOS Settings, where notifications can be
  /// turned back on. Returns whether it opened.
  Future<bool> openNotificationSettings() async =>
      await ref.read(reminderSchedulerProvider).openNotificationSettings()
          is Ok;

  Future<void> _save(
    ReminderSettings next, {
    required ReminderPermission permission,
  }) async {
    final saved = await ref.read(reminderSettingsRepositoryProvider).save(next);
    if (!ref.mounted) return;
    switch (saved) {
      case Ok(:final value):
        await ref.read(reminderSyncProvider.notifier).syncCheckInReminders();
        if (!ref.mounted) return;
        state = AsyncData((settings: value, permission: permission));
        ref.read(reminderSettingsChangedProvider)();
      case Err(:final failure):
        state = AsyncError(failure, StackTrace.current);
    }
  }
}
