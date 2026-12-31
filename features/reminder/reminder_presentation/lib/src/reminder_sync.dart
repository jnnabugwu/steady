import 'dart:async';
import 'dart:developer' as developer;

import 'package:checkin_domain/checkin_domain.dart';
import 'package:failures/failures.dart';
import 'package:metrics_domain/metrics_domain.dart' show weekStartFor;
import 'package:reminder_domain/reminder_domain.dart';
import 'package:reminder_presentation/src/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'reminder_sync.g.dart';

/// What one [ReminderSync.syncCheckInReminders] did.
typedef ReminderSyncResult = ({
  List<DateTime> savedDays,
  List<DateTime> scheduled,
});

/// Brings the phone's reminders in line with Steady (#211). Run at launch,
/// on every return to the app, after every check-in, and when an answer
/// arrives while Steady is running:
///
/// 1. **Saves answers given on the notification** as those days'
///    check-ins, oldest first, each on the day its notification was for.
///    Each is cleared only once saved, so a failure leaves it for next time.
///    This happens even when the reminder has since been turned off. An
///    answer given before a check-in made in the app for the same day
///    ([checkInLoggedInApp]) is dropped, never written over it.
/// 2. **Schedules the next week** ([reminderTimes]): one per day without a
///    check-in, at the set time, or none while the reminder is off. The day
///    of onboarding's check-in is asked about anyway
///    ([ReminderSettings.askAgainOn]), until it's answered again. If the
///    setting can't be read, the schedule is left as it is until the next
///    sync, rather than cancelled.
///
/// Runs one at a time: a call made while one is running runs after it, so
/// two never read the same answers.
///
/// `keepAlive`: app-scoped, like the reminder itself.
@Riverpod(keepAlive: true)
class ReminderSync extends _$ReminderSync {
  Future<void> _queue = Future<void>.value();

  /// When each day was last checked in from the app, this session.
  final _inAppAt = <DateTime, DateTime>{};

  @override
  void build() {}

  /// Domain event: CheckInLoggedInApp.
  ///
  /// [day] was just checked in from the app: an answer for it given on
  /// the notification before now is older, so it's dropped rather than
  /// saved over this one (say, one whose earlier save failed). Then syncs,
  /// which also cancels [day]'s reminder.
  Future<ReminderSyncResult> checkInLoggedInApp(DateTime day) async {
    _inAppAt[DateTime(day.year, day.month, day.day)] = ref.read(
      reminderClockProvider,
    )();
    // In the queue, so it's done before a reminder turned on after this
    // check-in stores its own day to ask about.
    final next = _queue.then((_) async {
      await _answeredAgain([day]);
      return await _sync();
    });
    _queue = next.then<void>((_) {}, onError: (Object _) {});
    return await next;
  }

  /// Any of [days] that was to be asked about again now has its answer.
  Future<void> _answeredAgain(List<DateTime> days) async {
    final repository = ref.read(reminderSettingsRepositoryProvider);
    if (await repository.read() case Ok(:final value)) {
      final again = value.askAgainOn;
      if (again == null ||
          !days.any((d) => DateTime(d.year, d.month, d.day) == again)) {
        return;
      }
      if (await repository.save(value.copyWith(askAgainOn: null)) case Err(
        :final failure,
      )) {
        // One reminder too many, at worst.
        _logged(failure, null);
      }
    }
  }

  /// Domain event: CheckInRemindersSynced.
  Future<ReminderSyncResult> syncCheckInReminders() {
    final next = _queue.then((_) => _sync());
    _queue = next.then<void>((_) {}, onError: (Object _) {});
    return next;
  }

  Future<ReminderSyncResult> _sync() async {
    final scheduler = ref.read(reminderSchedulerProvider);
    final checkIns = ref.read(reminderCheckInRepositoryProvider);

    final savedDays = await _saveAnswers(scheduler, checkIns);
    if (savedDays.isNotEmpty) {
      ref.read(reminderAnswersSavedProvider)(savedDays);
      await _answeredAgain(savedDays);
    }

    final ReminderSettings settings;
    switch (await ref.read(reminderSettingsRepositoryProvider).read()) {
      case Ok(:final value):
        settings = value;
      case Err(:final failure):
        // Leave the schedule as it is: cancelling it over a storage hiccup
        // would silently stop reminders someone turned on.
        _logged(failure, null);
        return (savedDays: savedDays, scheduled: const <DateTime>[]);
    }
    final now = ref.read(reminderClockProvider)();
    final checkedIn = <DateTime>{};
    if (settings.enabled) {
      final today = DateTime(now.year, now.month, now.day);
      for (var i = 0; i < reminderHorizonDays; i++) {
        final day = DateTime(today.year, today.month, today.day + i);
        if (day == settings.askAgainOn) continue;
        // A day that can't be read still gets its reminder: asking about a
        // day that's answered is better than missing one that isn't.
        if (await checkIns.getStatus(day) case Ok(value: _?)) {
          checkedIn.add(day);
        }
      }
    }
    final times = reminderTimes(
      now: now,
      settings: settings,
      checkedInDays: checkedIn,
    );
    final promises = <DateTime, String>{};
    final repository = ref.read(reminderPromiseRepositoryProvider);
    if (repository != null) {
      for (final time in times) {
        final day = DateTime(time.year, time.month, time.day);
        final read = await repository.promiseFor(weekStartFor(day));
        if (read case Ok(value: final promise?)) promises[day] = promise.text;
      }
    }
    if (await scheduler.schedule(
          times,
          title: ReminderCopy.title,
          body: ReminderCopy.body,
          promises: promises,
        )
        case Err(:final failure)) {
      _logged(failure, null);
    }
    return (savedDays: savedDays, scheduled: times);
  }

  Future<List<DateTime>> _saveAnswers(
    ReminderScheduler scheduler,
    CheckInRepository checkIns,
  ) async {
    final List<ReminderAnswer> answers;
    switch (await scheduler.pendingAnswers()) {
      case Ok(:final value):
        answers = [...value]
          ..sort((a, b) => a.answeredAt.compareTo(b.answeredAt));
      case Err(:final failure):
        return _logged<List<DateTime>>(failure, const []);
    }
    final saved = <ReminderAnswer>[];
    final superseded = <ReminderAnswer>[];
    for (final answer in answers) {
      if (_inAppAt[answer.date] case final inApp?
          when answer.answeredAt.isBefore(inApp)) {
        superseded.add(answer);
        continue;
      }
      final result = await checkIns.logCheckIn(
        answer.date,
        checkInStatusFor(answer.choice),
      );
      switch (result) {
        case Ok():
          saved.add(answer);
        case Err(:final failure):
          _logged(failure, null);
      }
    }
    if (saved.isNotEmpty || superseded.isNotEmpty) {
      if (await scheduler.clearAnswers([...saved, ...superseded]) case Err(
        :final failure,
      )) {
        // Saved but not cleared: saved again next time, to the same value.
        _logged(failure, null);
      }
    }
    return [for (final a in saved) a.date];
  }

  T _logged<T>(Failure failure, T fallback) {
    developer.log(
      'Check-in reminder: ${failure.message}',
      name: 'steady',
      error: failure.cause ?? failure,
    );
    return fallback;
  }
}

/// The check-in an answer on the notification records.
CheckInStatus checkInStatusFor(ReminderChoice choice) => switch (choice) {
  ReminderChoice.logged => CheckInStatus.logged,
  ReminderChoice.partial => CheckInStatus.partial,
  ReminderChoice.skipped => CheckInStatus.skipped,
};
