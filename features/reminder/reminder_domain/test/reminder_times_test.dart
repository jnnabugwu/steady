import 'package:flutter_test/flutter_test.dart';
import 'package:reminder_domain/reminder_domain.dart';

void main() {
  const on = ReminderSettings(enabled: true, hour: 20, minute: 30);

  group('reminderTimes', () {
    test('is empty while the reminder is off', () {
      expect(
        reminderTimes(
          now: DateTime(2026, 12, 2, 9),
          settings: ReminderSettings.initial,
          checkedInDays: const {},
        ),
        isEmpty,
      );
    });

    test('covers today and the next 6 days at the set time', () {
      final times = reminderTimes(
        now: DateTime(2026, 12, 2, 9),
        settings: on,
        checkedInDays: const {},
      );
      expect(times, [
        for (var d = 2; d <= 8; d++) DateTime(2026, 12, d, 20, 30),
      ]);
    });

    test('leaves out days that already have a check-in', () {
      final times = reminderTimes(
        now: DateTime(2026, 12, 2, 9),
        settings: on,
        checkedInDays: {DateTime(2026, 12, 2), DateTime(2026, 12, 4)},
      );
      expect(times, isNot(contains(DateTime(2026, 12, 2, 20, 30))));
      expect(times, isNot(contains(DateTime(2026, 12, 4, 20, 30))));
      expect(times, hasLength(5));
    });

    test("drops tonight's once its time has passed", () {
      final times = reminderTimes(
        now: DateTime(2026, 12, 2, 20, 30),
        settings: on,
        checkedInDays: const {},
      );
      expect(times.first, DateTime(2026, 12, 3, 20, 30));
      expect(times, hasLength(6));
    });

    test('crosses month and year ends by calendar date', () {
      final times = reminderTimes(
        now: DateTime(2026, 12, 29, 9),
        settings: on,
        checkedInDays: const {},
      );
      expect(times.last, DateTime(2027, 1, 4, 20, 30));
    });

    test('keeps the same clock time on the day DST changes', () {
      // US DST starts 2027-03-14. Run under TZ=America/Chicago (CI does)
      // for this to cross a change; anywhere else it's an ordinary week.
      final times = reminderTimes(
        now: DateTime(2027, 3, 12, 9),
        settings: on,
        checkedInDays: const {},
      );
      expect(times.map((t) => (t.hour, t.minute)).toSet(), {(20, 30)});
    });
  });

  test('the initial setting is off at 8:30 PM', () {
    expect(ReminderSettings.initial.enabled, isFalse);
    expect(
      (ReminderSettings.initial.hour, ReminderSettings.initial.minute),
      (20, 30),
    );
  });
}
