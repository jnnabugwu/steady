import 'dart:developer' as developer;

import 'package:failures/failures.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:workout_reminder_domain/workout_reminder_domain.dart';
import 'package:workout_reminder_presentation/src/providers.dart';
import 'package:workout_reminder_presentation/src/workout_reminder_sync.dart';

part 'workout_reminder_settings_controller.g.dart';

/// What the switches show: the settings and whether iOS lets Steady show
/// notifications.
typedef WorkoutReminderSettingsView = ({
  WorkoutReminderSettings settings,
  WorkoutReminderPermission permission,
});

/// What [WorkoutReminderSettingsController.setWorkoutReminders] did.
enum WorkoutReminderChange {
  /// Saved as asked, and the schedule follows.
  saved,

  /// A reminder was asked to turn on but iOS doesn't let Steady show
  /// notifications (the person said no, or turned them off). It stays off;
  /// anything asked to turn off still did. Only iOS Settings can change the
  /// permission now (`openNotificationSettings`).
  notAllowed,

  /// The settings or the permission couldn't be read or saved.
  failed,
}

Duration? _retryUnlessFailure(int retryCount, Object error) =>
    error is Failure ? null : ProviderContainer.defaultRetry(retryCount, error);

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
@Riverpod(keepAlive: true, retry: _retryUnlessFailure)
class WorkoutReminderSettingsController
    extends _$WorkoutReminderSettingsController {
  Future<void> _queue = Future<void>.value();

  @override
  Future<WorkoutReminderSettingsView> build() async {
    final settings = switch (await ref
        .watch(workoutReminderSettingsRepositoryProvider)
        .read()) {
      Ok(:final value) => value,
      Err(:final failure) => throw failure,
    };
    final permission = switch (await ref
        .watch(workoutReminderSchedulerProvider)
        .permission()) {
      Ok(:final value) => value,
      Err(:final failure) => throw failure,
    };
    return (settings: settings, permission: permission);
  }

  /// Domain event: WorkoutRemindersChanged.
  ///
  /// Turns the morning and/or the evening reminder on or off; `null` leaves
  /// one as it is. A reminder going from off to on asks iOS first (the
  /// sheet shows only if it never has); only a yes turns it on, and a no
  /// leaves it off with [WorkoutReminderChange.notAllowed]. Turning off
  /// never asks.
  Future<WorkoutReminderChange> setWorkoutReminders({
    bool? morning,
    bool? evening,
  }) {
    final next = _queue.then((_) => _set(morning: morning, evening: evening));
    _queue = next.then<void>((_) {}, onError: (Object _) {});
    return next;
  }

  /// Domain event: WorkoutReminderPermissionRefreshed. Reads iOS's
  /// notification permission again (it can change in iOS Settings while
  /// Steady is away) and updates [state]; the settings are left as they are.
  Future<void> refreshWorkoutReminderPermission() {
    final next = _queue.then((_) async {
      final current = await _current();
      if (current == null) return;
      final permission = await ref
          .read(workoutReminderSchedulerProvider)
          .permission();
      if (!ref.mounted) return;
      if (permission case Ok(:final value)) {
        state = AsyncData((settings: current.settings, permission: value));
      }
    });
    _queue = next.then<void>((_) {}, onError: (Object _) {});
    return next;
  }

  /// Domain event: WorkoutReminderTimeChanged (the morning's).
  Future<WorkoutReminderChange> changeMorningWorkoutReminderTime({
    required int hour,
    required int minute,
  }) => _change((s) => s.copyWith(morningHour: hour, morningMinute: minute));

  /// Domain event: WorkoutReminderTimeChanged (the evening's).
  Future<WorkoutReminderChange> changeEveningWorkoutReminderTime({
    required int hour,
    required int minute,
  }) => _change((s) => s.copyWith(eveningHour: hour, eveningMinute: minute));

  /// Opens Steady's page in iOS Settings, where notifications can be turned
  /// back on. Returns whether it opened.
  Future<bool> openNotificationSettings() async =>
      await ref
              .read(workoutReminderSchedulerProvider)
              .openNotificationSettings()
          is Ok;

  Future<WorkoutReminderChange> _change(
    WorkoutReminderSettings Function(WorkoutReminderSettings) edit,
  ) {
    final next = _queue.then((_) async {
      final current = await _current();
      if (current == null) return WorkoutReminderChange.failed;
      return await _save(
        edit(current.settings),
        permission: current.permission,
      );
    });
    _queue = next.then<void>((_) {}, onError: (Object _) {});
    return next;
  }

  Future<WorkoutReminderChange> _set({bool? morning, bool? evening}) async {
    final current = await _current();
    if (current == null) return WorkoutReminderChange.failed;
    final was = current.settings;
    var permission = current.permission;
    var allowed = true;
    final turningOn =
        (morning ?? false) && !was.morningEnabled ||
        (evening ?? false) && !was.eveningEnabled;
    if (turningOn) {
      switch (await ref
          .read(workoutReminderSchedulerProvider)
          .requestPermission()) {
        case Err(:final failure):
          _failed(failure);
          return WorkoutReminderChange.failed;
        case Ok(:final value):
          permission = value;
          allowed = value == WorkoutReminderPermission.allowed;
      }
      if (!ref.mounted) return WorkoutReminderChange.failed;
    }
    final next = was.copyWith(
      morningEnabled: _resolve(morning, was.morningEnabled, allowed),
      eveningEnabled: _resolve(evening, was.eveningEnabled, allowed),
    );
    final result = await _save(next, permission: permission);
    return result == WorkoutReminderChange.saved && !allowed && turningOn
        ? WorkoutReminderChange.notAllowed
        : result;
  }

  /// [asked] when it's an off, or an on that's allowed; otherwise as it was.
  bool _resolve(bool? asked, bool was, bool allowed) {
    if (asked == null) return was;
    return asked && !allowed ? was : asked;
  }

  Future<
    ({WorkoutReminderSettings settings, WorkoutReminderPermission permission})?
  >
  _current() async {
    try {
      return await future;
    } on Failure catch (failure) {
      _failed(failure);
      return null;
    }
  }

  Future<WorkoutReminderChange> _save(
    WorkoutReminderSettings next, {
    required WorkoutReminderPermission permission,
  }) async {
    final saved = await ref
        .read(workoutReminderSettingsRepositoryProvider)
        .save(next);
    if (!ref.mounted) return WorkoutReminderChange.failed;
    switch (saved) {
      case Ok(:final value):
        state = AsyncData((settings: value, permission: permission));
        try {
          await ref
              .read(workoutReminderSyncProvider.notifier)
              .syncWorkoutReminders();
        } on Object catch (e, st) {
          // The settings are saved; the next launch or resume schedules.
          developer.log(
            'Workout reminders: sync failed',
            name: 'steady',
            error: e,
            stackTrace: st,
          );
        }
        return WorkoutReminderChange.saved;
      case Err(:final failure):
        _failed(failure);
        return WorkoutReminderChange.failed;
    }
  }

  /// Logged, never put in [state]: a failed write must not leave the
  /// switches stuck on an error, and the settings file is the truth.
  void _failed(Failure failure) => developer.log(
    'Workout reminders: ${failure.message}',
    name: 'steady',
    error: failure.cause ?? failure,
  );
}
