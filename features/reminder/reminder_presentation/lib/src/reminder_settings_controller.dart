import 'package:analytics/analytics.dart';
import 'package:failures/failures.dart';
import 'package:reminder_domain/reminder_domain.dart';
import 'package:reminder_presentation/src/providers.dart';
import 'package:reminder_presentation/src/reminder_sync.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'reminder_settings_controller.g.dart';

/// What Settings → Check-in reminder and Today's offer show: the setting,
/// whether iOS lets Steady show notifications, and whether the person has
/// ever answered about the reminder (on or off, anywhere).
typedef ReminderSettingsView = ({
  ReminderSettings settings,
  ReminderPermission permission,
  bool answered,
});

Duration? _retryUnlessFailure(int retryCount, Object error) =>
    error is Failure ? null : ProviderContainer.defaultRetry(retryCount, error);

/// The check-in reminder's setting (#211), for Settings, Today's offer
/// (#396), the promise editor and onboarding. Turning it on shows iOS's
/// notification permission sheet, always from a screen that says what the
/// reminder is first.
///
/// Each saved answer is a `checkin_reminder_answered` usage event.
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
    final answered = switch (await ref
        .watch(reminderSettingsRepositoryProvider)
        .answered()) {
      Ok(:final value) => value,
      Err(:final failure) => throw failure,
    };
    return (settings: settings, permission: permission, answered: answered);
  }

  /// Domain event: CheckInReminderTurnedOn.
  ///
  /// Asks iOS first (the sheet shows only if it never has). Only a yes
  /// turns the reminder on; a no stores it as off, so Today doesn't offer it
  /// again, and Settings points to iOS Settings.
  ///
  /// [askAgainOn] is a day to ask about in the evening even if it has a
  /// check-in already ([ReminderSettings.askAgainOn]).
  Future<void> turnOnCheckInReminder({
    required ReminderAnsweredFrom from,
    DateTime? askAgainOn,
  }) async {
    final current = state.value;
    if (!ref.mounted || state.isLoading || current == null) return;
    state = const AsyncLoading();
    final asked = await ref.read(reminderSchedulerProvider).requestPermission();
    if (!ref.mounted) return;
    switch (asked) {
      case Err(:final failure):
        state = AsyncError(failure, StackTrace.current);
      case Ok(value: final permission):
        await _save(
          current.settings.copyWith(
            enabled: permission == ReminderPermission.allowed,
          ),
          permission: permission,
          answeredFrom: from,
          askAgainOn: askAgainOn,
        );
    }
  }

  /// Domain event: CheckInReminderTurnedOff.
  Future<void> turnOffCheckInReminder({
    required ReminderAnsweredFrom from,
  }) async {
    final current = state.value;
    if (!ref.mounted || state.isLoading || current == null) return;
    state = const AsyncLoading();
    await _save(
      current.settings.copyWith(enabled: false),
      permission: current.permission,
      answeredFrom: from,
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
    ReminderAnsweredFrom? answeredFrom,
    DateTime? askAgainOn,
  }) async {
    final repository = ref.read(reminderSettingsRepositoryProvider);
    // The sync may have cleared the stored day since this was read.
    final stored = switch (await repository.read()) {
      Ok(:final value) => value.askAgainOn,
      Err() => null,
    };
    if (!ref.mounted) return;
    final saved = await repository.save(
      next.copyWith(askAgainOn: askAgainOn ?? stored),
    );
    if (!ref.mounted) return;
    switch (saved) {
      case Ok(:final value):
        await ref.read(reminderSyncProvider.notifier).syncCheckInReminders();
        if (!ref.mounted) return;
        state = AsyncData((
          settings: value,
          permission: permission,
          answered: true,
        ));
        if (answeredFrom != null) {
          ref
              .read(analyticsProvider)
              .record(
                AnalyticsEvent.checkInReminderAnswered(
                  on: value.enabled,
                  from: answeredFrom,
                ),
              );
        }
      case Err(:final failure):
        state = AsyncError(failure, StackTrace.current);
    }
  }
}
