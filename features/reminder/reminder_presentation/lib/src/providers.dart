import 'package:checkin_domain/checkin_domain.dart';
import 'package:reminder_domain/reminder_domain.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'providers.g.dart';

/// Whether this device has the check-in reminder: `false` by default, so
/// the parked Mac and tests that don't opt in never show it or touch the
/// providers below. `app/lib/providers.dart` sets it on iOS only.
///
/// `keepAlive`: a constant for the app's lifetime.
@Riverpod(keepAlive: true)
bool reminderSupportAvailable(Ref ref) => false;

/// The phone's notifications. Bound on iOS only, to the
/// `steady/checkin_reminder` channel; tests use `FakeReminderScheduler`.
///
/// `keepAlive`: it holds the channel's listener for answers.
@Riverpod(keepAlive: true)
ReminderScheduler reminderScheduler(Ref ref) =>
    throw UnimplementedError('reminderSchedulerProvider is bound on iOS only');

/// Where the reminder's setting is kept (`reminder.json`, device-only).
///
/// `keepAlive`: cheap; the file is the state.
@Riverpod(keepAlive: true)
ReminderSettingsRepository reminderSettingsRepository(Ref ref) =>
    throw UnimplementedError(
      'reminderSettingsRepositoryProvider is bound on iOS only',
    );

/// The check-ins the reminder reads (which days are answered) and writes
/// (answers given on the notification). The app binds it to the shared
/// store's check-in repository (CLAUDE.md §9).
///
/// `keepAlive`: repositories are cheap and stateless (D6).
@Riverpod(keepAlive: true)
CheckInRepository reminderCheckInRepository(Ref ref) =>
    throw UnimplementedError(
      'reminderCheckInRepositoryProvider is bound on iOS only',
    );

/// The clock the reminder schedules from. Tests pin it.
///
/// `keepAlive`: cheap and stateless (D6).
/// This device's weekly promises (#398), or `null` where there are none:
/// the notification then asks about logging.
@Riverpod(keepAlive: true)
PromiseRepository? reminderPromiseRepository(Ref ref) => null;

@Riverpod(keepAlive: true)
DateTime Function() reminderClock(Ref ref) => DateTime.now;

/// Called after the setting is changed in Settings (on, off, the time),
/// once it's saved and the schedule follows, so the app can re-read
/// whatever depends on it (Today's announcement). A no-op unless the app
/// binds it.
///
/// `keepAlive`: cheap and stateless (D6).
@Riverpod(keepAlive: true)
void Function() reminderSettingsChanged(Ref ref) => () {};

/// Called after answers given on the notification are saved, with the days
/// they were for, so the app can re-read whatever shows check-ins. A no-op
/// unless the app binds it.
///
/// `keepAlive`: cheap and stateless (D6).
@Riverpod(keepAlive: true)
void Function(List<DateTime> days) reminderAnswersSaved(Ref ref) => (_) {};
