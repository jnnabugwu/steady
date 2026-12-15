/// The workout reminders' app wiring (#295), iPhone only. The feature
/// (`features/workout_reminder`) saves "Yes, I did" answers given on the
/// lock screen and schedules the next week through `WorkoutReminderSync`;
/// this file is the small API the screens that offer the switches call
/// through their `Module` callbacks (CLAUDE.md §5: features never import
/// each other's presentation):
///
/// - the plan screens and Settings (#292) and onboarding's screen 9 (#293)
///   render the two switches, show `WorkoutReminderCopy.morningLine` and
///   `eveningLine` (from `workout_reminder_domain`, which another feature's
///   presentation may depend on) beside them before iOS's sheet, and call
///   [setWorkoutReminders] when one is flipped;
/// - [readWorkoutReminders] gives them the current switches and whether iOS
///   lets Steady show notifications;
/// - [syncWorkoutReminders] is for whoever has just read workouts or
///   changed the plan, to bring the schedule in line (fire-and-forget).
///
/// Launch, resume, an answer arriving and every change to the plan or "yes"
/// answers already sync from `main.dart`.
///
/// The switches on screen go through [changeWorkoutReminderSwitches] and
/// [readWorkoutReminderSwitches], the shape the switches' callbacks take.
/// A change that's saved sends `workout_reminders_changed` (whether each is
/// on now, never a time); a lock-screen "yes" sends `workout_answered`
/// where it's saved (`workoutReminderSaveYesProvider`, `providers.dart`).
library;

import 'dart:async';
import 'dart:developer' as developer;

import 'package:analytics/analytics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:workout_reminder_presentation/workout_reminder_presentation.dart';

/// Turns the morning and/or evening workout reminder on or off; `null`
/// leaves one as it is. Turning one on asks iOS for notifications the first
/// time (the caller's screen has said what it sends by then). Returns
/// `WorkoutReminderChange.notAllowed` when iOS says no (the reminder stays
/// off; only iOS Settings can change that), `failed` where the reminders
/// aren't bound (the Mac) or the settings couldn't be saved.
Future<WorkoutReminderChange> setWorkoutReminders(
  ProviderContainer container, {
  bool? morning,
  bool? evening,
}) async {
  if (!container.read(workoutReminderSupportAvailableProvider)) {
    return WorkoutReminderChange.failed;
  }
  return await container
      .read(workoutReminderSettingsControllerProvider.notifier)
      .setWorkoutReminders(morning: morning, evening: evening);
}

/// A switch flipped on the plan screen, the setup from Today or onboarding's
/// screen 9: both switches' new state in, whether that's now so out. Only
/// the one that differs from what's stored is changed, so a stale screen
/// can't flip the other. `false` (iOS doesn't let Steady notify, or it
/// couldn't be saved) leaves the switch off on screen, with its quiet line.
/// A saved change sends `workout_reminders_changed`.
Future<bool> changeWorkoutReminderSwitches(
  ProviderContainer container, {
  required bool morning,
  required bool evening,
}) async {
  final stored = (await readWorkoutReminders(container))?.settings;
  final result = await setWorkoutReminders(
    container,
    morning: stored?.morningEnabled == morning ? null : morning,
    evening: stored?.eveningEnabled == evening ? null : evening,
  );
  if (result != WorkoutReminderChange.saved) return false;
  final now = await readWorkoutReminders(container);
  container
      .read(analyticsProvider)
      .record(
        AnalyticsEvent.workoutRemindersChanged(
          morning: now?.settings.morningEnabled ?? morning,
          evening: now?.settings.eveningEnabled ?? evening,
        ),
      );
  return true;
}

/// The switches as stored, for a screen showing them, or `null` where the
/// reminders aren't bound or can't be read (the switches then show off).
Future<({bool morning, bool evening})?> readWorkoutReminderSwitches(
  ProviderContainer container,
) async {
  final view = await readWorkoutReminders(container);
  if (view == null) return null;
  return (
    morning: view.settings.morningEnabled,
    evening: view.settings.eveningEnabled,
  );
}

/// The switches and iOS's permission, or `null` where the reminders aren't
/// bound (the Mac) or the settings can't be read.
Future<WorkoutReminderSettingsView?> readWorkoutReminders(
  ProviderContainer container,
) async {
  if (!container.read(workoutReminderSupportAvailableProvider)) return null;
  try {
    await container
        .read(workoutReminderSettingsControllerProvider.notifier)
        .refreshWorkoutReminderPermission();
    return await container.read(
      workoutReminderSettingsControllerProvider.future,
    );
  } on Object {
    return null;
  }
}

/// Brings the phone's workout notifications in line with the plan, what
/// Health recorded and the "yes" answers, without waiting. Call it after a
/// workout read or a plan change that `main.dart` can't see. Failures are
/// logged inside the sync; an unexpected throw is logged here, never shown.
void syncWorkoutReminders(ProviderContainer container) {
  if (!container.read(workoutReminderSupportAvailableProvider)) return;
  startWorkoutReminderSync(
    container.read(workoutReminderSyncProvider.notifier).syncWorkoutReminders(),
  );
}

/// Lets [sync] (a `WorkoutReminderSync` call) run without waiting.
void startWorkoutReminderSync(Future<WorkoutReminderSyncResult> sync) =>
    unawaited(
      sync.then<void>(
        (_) {},
        onError: (Object error, StackTrace stackTrace) => developer.log(
          'Workout reminder sync failed',
          name: 'steady',
          error: error,
          stackTrace: stackTrace,
        ),
      ),
    );
