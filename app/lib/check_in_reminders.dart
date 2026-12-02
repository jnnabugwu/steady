/// The check-in reminder's app wiring (#211), iPhone only. The feature
/// (`features/reminder`) saves answers given on the notification and
/// schedules the next week through `ReminderSync`; this file is where it
/// meets checkin, metrics and the coach:
///
/// - [RemindingCheckInRepository] re-syncs after every check-in made in the
///   app, so checking in cancels tonight's reminder, and an older answer
///   from the notification for that day is never saved over it.
/// - [refreshAfterReminderAnswers] re-reads everything that shows
///   check-ins once answers given on the notification are saved.
/// - [startReminderSync] runs a sync without waiting, from the app root
///   (launch, resume, an answer arriving) and the repository above.
library;

import 'dart:async';
import 'dart:developer' as developer;

import 'package:checkin_domain/checkin_domain.dart';
import 'package:coach_presentation/coach_presentation.dart'
    show
        coachNudgeProvider,
        coachSupportAvailableProvider,
        weeklyReadinessProvider;
import 'package:failures/failures.dart';
import 'package:reminder_presentation/reminder_presentation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:steady/remote_changes.dart';

/// A [CheckInRepository] that calls [afterLog] after each check-in it
/// records. The app's `checkInRepositoryProvider` on iOS: every check-in
/// screen writes through it, so each one reschedules the reminder.
///
/// The reminder's own sync writes through the plain repository
/// (`reminderCheckInRepositoryProvider`), so saving an answer doesn't
/// start another sync.
class RemindingCheckInRepository implements CheckInRepository {
  /// Wraps `inner`.
  RemindingCheckInRepository(CheckInRepository inner, {required this.afterLog})
    : _inner = inner;

  final CheckInRepository _inner;

  /// Called with the day after a check-in is recorded, not after a failed
  /// one.
  final void Function(DateTime day) afterLog;

  @override
  ResultFuture<CheckInStatus?> getStatus(DateTime date) =>
      _inner.getStatus(date);

  @override
  ResultFuture<Unit> logCheckIn(DateTime date, CheckInStatus status) async {
    final result = await _inner.logCheckIn(date, status);
    if (result is Ok) afterLog(date);
    return result;
  }
}

/// Lets [sync] (a `ReminderSync` call) run without waiting. Failures are
/// already logged inside it; an unexpected throw is logged here, never
/// surfaced: a reminder is never worth an error on screen.
void startReminderSync(Future<ReminderSyncResult> sync) => unawaited(
  sync.then<void>(
    (_) {},
    onError: (Object error, StackTrace stackTrace) => developer.log(
      'Check-in reminder sync failed',
      name: 'steady',
      error: error,
      stackTrace: stackTrace,
    ),
  ),
);

/// After answers given on the notification are saved: every screen that
/// shows check-ins reads again (Today's card, the cairn, Week), and so does
/// the coach's weekly readiness, which counts them.
void refreshAfterReminderAnswers(Ref ref) {
  ref
      .read(dailyMetricsRemoteRefreshProvider.notifier)
      .refreshDailyMetricReaders();
  if (ref.read(coachSupportAvailableProvider)) {
    ref
      ..invalidate(weeklyReadinessProvider)
      ..invalidate(coachNudgeProvider);
  }
}
