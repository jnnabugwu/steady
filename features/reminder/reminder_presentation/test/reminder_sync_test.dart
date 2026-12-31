import 'package:checkin_domain/checkin_domain.dart';
import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reminder_domain/reminder_domain.dart';
import 'package:reminder_domain/testing.dart';
import 'package:reminder_presentation/reminder_presentation.dart';

/// Check-ins in a map, for tests. [failOn] days fail to write.
class FakeCheckIns implements CheckInRepository {
  final statuses = <DateTime, CheckInStatus>{};
  final failOn = <DateTime>{};
  final writes = <(DateTime, CheckInStatus)>[];

  @override
  ResultFuture<CheckInStatus?> getStatus(DateTime date) async =>
      Ok(statuses[date]);

  @override
  ResultFuture<Unit> logCheckIn(DateTime date, CheckInStatus status) async {
    if (failOn.contains(date)) {
      return const Err(PlatformChannelFailure('store unavailable'));
    }
    writes.add((date, status));
    statuses[date] = status;
    return const Ok(unit);
  }
}

void main() {
  // Wednesday 2026-12-02, 9 AM.
  final now = DateTime(2026, 12, 2, 9);
  const on = ReminderSettings(enabled: true, hour: 20, minute: 30);

  late FakeReminderScheduler scheduler;
  late InMemoryReminderSettingsRepository settings;
  late FakeCheckIns checkIns;
  late List<List<DateTime>> savedCallbacks;

  ProviderContainer makeContainer() {
    final container = ProviderContainer(
      overrides: [
        reminderSchedulerProvider.overrideWithValue(scheduler),
        reminderSettingsRepositoryProvider.overrideWithValue(settings),
        reminderCheckInRepositoryProvider.overrideWithValue(checkIns),
        reminderClockProvider.overrideWithValue(() => now),
        reminderAnswersSavedProvider.overrideWithValue(savedCallbacks.add),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  Future<ReminderSyncResult> sync(ProviderContainer c) =>
      c.read(reminderSyncProvider.notifier).syncCheckInReminders();

  ReminderAnswer answer(int day, ReminderChoice choice, {int at = 0}) =>
      ReminderAnswer(
        date: DateTime(2026, 11, day),
        choice: choice,
        answeredAt: DateTime(2026, 12, 2, 8, at),
      );

  setUp(() {
    scheduler = FakeReminderScheduler();
    settings = InMemoryReminderSettingsRepository(on);
    checkIns = FakeCheckIns();
    savedCallbacks = [];
  });

  test('schedules the next 7 evenings, with the copy', () async {
    final result = await sync(makeContainer());
    expect(result.scheduled, hasLength(7));
    expect(scheduler.scheduled.first, DateTime(2026, 12, 2, 20, 30));
    expect(scheduler.copy, (
      title: ReminderCopy.title,
      body: ReminderCopy.body,
    ));
  });

  test('skips days that already have a check-in', () async {
    checkIns.statuses[DateTime(2026, 12, 2)] = CheckInStatus.logged;
    await sync(makeContainer());
    expect(scheduler.scheduled, isNot(contains(DateTime(2026, 12, 2, 20, 30))));
    expect(scheduler.scheduled, hasLength(6));
  });

  group('a day to ask about again (#512)', () {
    final today = DateTime(2026, 12, 2);
    final tonight = DateTime(2026, 12, 2, 20, 30);

    setUp(() {
      settings.settings = on.copyWith(askAgainOn: today);
      checkIns.statuses[today] = CheckInStatus.logged;
    });

    test('is asked about although it has a check-in', () async {
      final container = makeContainer();
      await sync(container);
      await sync(container);
      expect(scheduler.scheduled, contains(tonight));
      expect(scheduler.scheduled, hasLength(7));
    });

    test('only that day: another answered day is still left out', () async {
      checkIns.statuses[DateTime(2026, 12, 3)] = CheckInStatus.logged;
      await sync(makeContainer());
      expect(
        scheduler.scheduled,
        isNot(contains(DateTime(2026, 12, 3, 20, 30))),
      );
    });

    test('checking in again in the app cancels it', () async {
      await makeContainer()
          .read(reminderSyncProvider.notifier)
          .checkInLoggedInApp(today);
      expect(scheduler.scheduled, isNot(contains(tonight)));
      expect(settings.settings, on);
    });

    test('a new time after that does not bring it back', () async {
      final container = makeContainer();
      container.listen(reminderSettingsControllerProvider, (_, _) {});
      await container.read(reminderSettingsControllerProvider.future);
      await container
          .read(reminderSyncProvider.notifier)
          .checkInLoggedInApp(today);
      await container
          .read(reminderSettingsControllerProvider.notifier)
          .changeCheckInReminderTime(hour: 21, minute: 0);
      expect(settings.settings, on.copyWith(hour: 21, minute: 0));
      expect(scheduler.scheduled, hasLength(6));
    });

    test('answering it replaces the earlier answer and ends it', () async {
      scheduler.answers.add(
        ReminderAnswer(
          date: today,
          choice: ReminderChoice.partial,
          answeredAt: DateTime(2026, 12, 2, 8),
        ),
      );
      await sync(makeContainer());
      expect(checkIns.statuses[today], CheckInStatus.partial);
      expect(scheduler.scheduled, isNot(contains(tonight)));
      expect(settings.settings, on);
    });
  });

  test('a setting that cannot be read leaves the schedule as it is', () async {
    settings.failWith = const ReminderStorageFailure('disk');
    scheduler.answers.add(answer(28, ReminderChoice.logged));
    final result = await sync(makeContainer());
    expect(scheduler.scheduleCalls, 0);
    // Answers are still saved: they don't depend on the setting.
    expect(result.savedDays, [DateTime(2026, 11, 28)]);
  });

  test('cancels everything while the reminder is off', () async {
    settings.settings = ReminderSettings.initial;
    scheduler.scheduled = [DateTime(2026, 12, 2, 20, 30)];
    await sync(makeContainer());
    expect(scheduler.scheduled, isEmpty);
  });

  group('answers given on the notification', () {
    test('several days in a row are each saved on their own day', () async {
      // Answered on three evenings without opening Steady.
      scheduler.answers.addAll([
        answer(28, ReminderChoice.logged, at: 1),
        answer(29, ReminderChoice.partial, at: 2),
        answer(30, ReminderChoice.skipped, at: 3),
      ]);
      final result = await sync(makeContainer());
      expect(checkIns.writes, [
        (DateTime(2026, 11, 28), CheckInStatus.logged),
        (DateTime(2026, 11, 29), CheckInStatus.partial),
        (DateTime(2026, 11, 30), CheckInStatus.skipped),
      ]);
      expect(result.savedDays, hasLength(3));
      expect(savedCallbacks.single, hasLength(3));
      expect(scheduler.answers, isEmpty);
    });

    test('are saved oldest first, whatever order they come in', () async {
      scheduler.answers.addAll([
        answer(30, ReminderChoice.logged, at: 9),
        answer(28, ReminderChoice.partial, at: 1),
      ]);
      await sync(makeContainer());
      expect(checkIns.writes.map((w) => w.$1), [
        DateTime(2026, 11, 28),
        DateTime(2026, 11, 30),
      ]);
    });

    test('a failed save keeps that answer for next time', () async {
      scheduler.answers.addAll([
        answer(28, ReminderChoice.logged, at: 1),
        answer(29, ReminderChoice.partial, at: 2),
      ]);
      checkIns.failOn.add(DateTime(2026, 11, 29));
      final container = makeContainer();
      await sync(container);
      expect(scheduler.answers.single.date, DateTime(2026, 11, 29));

      checkIns.failOn.clear();
      await sync(container);
      expect(scheduler.answers, isEmpty);
      expect(checkIns.statuses[DateTime(2026, 11, 29)], CheckInStatus.partial);
    });

    test('are saved even after the reminder was turned off', () async {
      settings.settings = ReminderSettings.initial;
      scheduler.answers.add(answer(28, ReminderChoice.logged));
      await sync(makeContainer());
      expect(checkIns.statuses[DateTime(2026, 11, 28)], CheckInStatus.logged);
    });

    test("tonight's answer cancels tonight's reminder", () async {
      scheduler.answers.add(
        ReminderAnswer(
          date: DateTime(2026, 12, 2),
          choice: ReminderChoice.partial,
          answeredAt: now,
        ),
      );
      await sync(makeContainer());
      expect(
        scheduler.scheduled,
        isNot(contains(DateTime(2026, 12, 2, 20, 30))),
      );
    });

    test(
      'an older answer never overwrites a check-in made in the app',
      () async {
        // Answered on the notification at 8:00; its save failed.
        scheduler.answers.add(answer(28, ReminderChoice.skipped));
        checkIns.failOn.add(DateTime(2026, 11, 28));
        final container = makeContainer();
        await sync(container);
        expect(scheduler.answers, hasLength(1));

        // Then, at 9:00, the day was checked in from the app.
        checkIns
          ..failOn.clear()
          ..statuses[DateTime(2026, 11, 28)] = CheckInStatus.logged;
        await container
            .read(reminderSyncProvider.notifier)
            .checkInLoggedInApp(DateTime(2026, 11, 28));

        expect(checkIns.statuses[DateTime(2026, 11, 28)], CheckInStatus.logged);
        expect(checkIns.writes, isEmpty);
        expect(scheduler.answers, isEmpty);
      },
    );

    test('an answer given after a check-in in the app still counts', () async {
      final container = makeContainer();
      await container
          .read(reminderSyncProvider.notifier)
          .checkInLoggedInApp(DateTime(2026, 12, 2));
      scheduler.answers.add(
        ReminderAnswer(
          date: DateTime(2026, 12, 2),
          choice: ReminderChoice.partial,
          answeredAt: now.add(const Duration(hours: 1)),
        ),
      );
      await sync(container);
      expect(checkIns.statuses[DateTime(2026, 12, 2)], CheckInStatus.partial);
    });

    test('nothing saved, nothing announced', () async {
      await sync(makeContainer());
      expect(savedCallbacks, isEmpty);
    });
  });

  test('calls made together run one after another', () async {
    scheduler.answers.add(answer(28, ReminderChoice.logged));
    final container = makeContainer();
    await Future.wait([sync(container), sync(container)]);
    // The second found nothing left to save.
    expect(checkIns.writes, hasLength(1));
  });
}
