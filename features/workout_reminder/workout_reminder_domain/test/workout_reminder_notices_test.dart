import 'package:flutter_test/flutter_test.dart';
import 'package:workout_reminder_domain/workout_reminder_domain.dart';

/// The cairn's week: Friday to Thursday.
WorkoutReminderWeek fridayWeek(DateTime day) {
  final back = (day.weekday - DateTime.friday + 7) % 7;
  final first = DateTime(day.year, day.month, day.day - back);
  return (first: first, last: DateTime(first.year, first.month, first.day + 6));
}

// 2026-12-14 is a Monday. Its week is Fri Dec 11 to Thu Dec 17.
final monday = DateTime(2026, 12, 14);
final tuesday = DateTime(2026, 12, 15);
final wednesday = DateTime(2026, 12, 16);
final thursday = DateTime(2026, 12, 17);
final saturdayBefore = DateTime(2026, 12, 12);
final sundayBefore = DateTime(2026, 12, 13);

const morningOnly = WorkoutReminderSettings(
  morningEnabled: true,
  morningHour: 8,
  morningMinute: 0,
  eveningEnabled: false,
  eveningHour: 19,
  eveningMinute: 30,
);
const eveningOnly = WorkoutReminderSettings(
  morningEnabled: false,
  morningHour: 8,
  morningMinute: 0,
  eveningEnabled: true,
  eveningHour: 19,
  eveningMinute: 30,
);
const both = WorkoutReminderSettings(
  morningEnabled: true,
  morningHour: 8,
  morningMinute: 0,
  eveningEnabled: true,
  eveningHour: 19,
  eveningMinute: 30,
);

List<WorkoutReminderNotice> notices({
  required DateTime now,
  required WorkoutReminderSettings settings,
  required List<WorkoutReminderItem> items,
}) => workoutReminderNotices(
  now: now,
  settings: settings,
  items: items,
  weekOf: fridayWeek,
);

Iterable<DateTime> days(
  List<WorkoutReminderNotice> all,
  WorkoutReminderKind kind,
) => [
  for (final n in all)
    if (n.kind == kind) DateTime(n.at.year, n.at.month, n.at.day),
];

void main() {
  const lift = WorkoutReminderItem(
    id: 'lift',
    name: 'Lift',
    timesPerWeek: 3,
    days: [DateTime.monday, DateTime.thursday],
  );
  const noDays = WorkoutReminderItem(
    id: 'tennis',
    name: 'Tennis',
    timesPerWeek: 2,
  );

  group('off, or nothing planned', () {
    test('nothing while both are off', () {
      expect(
        notices(
          now: DateTime(2026, 12, 14, 6),
          settings: WorkoutReminderSettings.initial,
          items: [lift],
        ),
        isEmpty,
      );
    });

    test('nothing with an empty plan', () {
      expect(
        notices(now: DateTime(2026, 12, 14, 6), settings: both, items: []),
        isEmpty,
      );
    });

    test('defaults are 8:00 AM and 7:30 PM, both off', () {
      const s = WorkoutReminderSettings.initial;
      expect((s.morningEnabled, s.morningHour, s.morningMinute), (
        false,
        8,
        0,
      ));
      expect((s.eveningEnabled, s.eveningHour, s.eveningMinute), (
        false,
        19,
        30,
      ));
    });
  });

  group('morning', () {
    test('on a planned day, and the last two days of the week', () {
      final all = notices(
        now: DateTime(2026, 12, 14, 6),
        settings: morningOnly,
        items: [lift],
      );
      // Mon: planned. Tue: nothing planned, 3 days left. Wed, Thu: the week
      // is running out and Lift has times left. Fri to Sun: a new week with
      // nothing planned and plenty of days.
      expect(days(all, WorkoutReminderKind.morning), [
        monday,
        wednesday,
        thursday,
      ]);
      expect(all.first.at, DateTime(2026, 12, 14, 8));
      expect(all.first.title, 'Lift is on for today');
      expect(all.first.planItemIds, ['lift']);
      expect(all[1].title, "What's left this week");
    });

    test('says what is left and the days left', () {
      final all = notices(
        now: DateTime(2026, 12, 14, 6),
        settings: morningOnly,
        items: [lift],
      );
      expect(all.first.body, 'Lift: 3 more this week, 4 days left.');
      expect(all.last.body, 'Lift: 3 more this week, 1 day left.');
    });

    test('names several, and says how many more', () {
      expect(
        WorkoutReminderText.morningBody(
          left: [('Tennis', 1), ('Lift', 2), ('Run', 1), ('Yoga', 1)],
          daysLeft: 3,
        ),
        'Tennis: 1 more, Lift: 2 more, Run: 1 more and 1 other this week, '
        '3 days left.',
      );
      expect(
        WorkoutReminderText.morningBody(
          left: [('Tennis', 1)],
          daysLeft: 3,
        ),
        'Tennis: 1 more this week, 3 days left.',
      );
    });

    test('an item with no days never makes a "today" note', () {
      final all = notices(
        now: DateTime(2026, 12, 14, 6),
        settings: morningOnly,
        items: [noDays],
      );
      // Only the running-out days, never a "is on for today".
      expect(days(all, WorkoutReminderKind.morning), [wednesday, thursday]);
      expect(all.every((n) => !n.title.contains('on for today')), isTrue);
    });

    test('a time that has passed is left out', () {
      final all = notices(
        now: DateTime(2026, 12, 14, 8, 30),
        settings: morningOnly,
        items: [lift],
      );
      expect(days(all, WorkoutReminderKind.morning), [wednesday, thursday]);
    });

    test('a day already done has no "today" note', () {
      final done = lift.copyWith(doneByDay: {monday: 1});
      final all = notices(
        now: DateTime(2026, 12, 14, 6),
        settings: morningOnly,
        items: [done],
      );
      expect(days(all, WorkoutReminderKind.morning), [wednesday, thursday]);
      expect(all.first.body, startsWith('Lift: 2 more'));
    });

    test('a week already met says nothing, even when planned', () {
      final met = lift.copyWith(
        timesPerWeek: 1,
        doneByDay: {sundayBefore: 1},
      );
      final all = notices(
        now: DateTime(2026, 12, 14, 6),
        settings: both,
        items: [met],
      );
      // Mon and Thu are planned, but the week's one is done: nothing to
      // say until the next week's Monday.
      expect(days(all, WorkoutReminderKind.morning), isEmpty);
      expect(days(all, WorkoutReminderKind.evening), isEmpty);
    });

    test('last week does not count toward this one', () {
      final lastWeek = lift.copyWith(
        timesPerWeek: 1,
        doneByDay: {DateTime(2026, 12, 10): 1},
      );
      final all = notices(
        now: DateTime(2026, 12, 18, 6),
        settings: morningOnly,
        items: [lastWeek],
      );
      // Fri Dec 18 starts a new week; Lift's one is still to do on Mon 21.
      expect(
        days(all, WorkoutReminderKind.morning),
        contains(DateTime(2026, 12, 21)),
      );
    });

    test('at most one a day, however many items', () {
      final all = notices(
        now: DateTime(2026, 12, 14, 6),
        settings: morningOnly,
        items: [lift, lift.copyWith(id: 'run', name: 'Run'), noDays],
      );
      final mornings = days(all, WorkoutReminderKind.morning).toList();
      expect(mornings.toSet().length, mornings.length);
      expect(all.first.title, 'Lift and Run are on for today');
      expect(all.first.planItemIds, ['lift', 'run']);
    });
  });

  group('evening', () {
    test('asks on a planned day with nothing recorded', () {
      final all = notices(
        now: DateTime(2026, 12, 14, 6),
        settings: eveningOnly,
        items: [lift],
      );
      expect(days(all, WorkoutReminderKind.evening), [monday, thursday]);
      expect(all.first.at, DateTime(2026, 12, 14, 19, 30));
      expect(all.first.title, 'Did you get Lift in?');
      expect(
        all.first.body,
        "It was planned for today and Apple Health doesn't have one. "
        'Press and hold to answer.',
      );
      expect(all.first.planItemIds, ['lift']);
    });

    test('an item with no days never triggers it', () {
      final all = notices(
        now: DateTime(2026, 12, 14, 6),
        settings: eveningOnly,
        items: [noDays],
      );
      expect(all, isEmpty);
    });

    test('not when Health recorded it, or a yes was saved, that day', () {
      final recorded = lift.copyWith(doneByDay: {monday: 1});
      final all = notices(
        now: DateTime(2026, 12, 14, 6),
        settings: eveningOnly,
        items: [recorded],
      );
      expect(days(all, WorkoutReminderKind.evening), [thursday]);
    });

    test('one notification names every planned item still open', () {
      final all = notices(
        now: DateTime(2026, 12, 14, 6),
        settings: eveningOnly,
        items: [lift, lift.copyWith(id: 'run', name: 'Run')],
      );
      expect(all.first.title, 'Did you get Lift and Run in?');
      expect(all.first.planItemIds, ['lift', 'run']);
      expect(all.first.body, startsWith('They were planned for today'));
      expect(days(all, WorkoutReminderKind.evening), [monday, thursday]);
    });

    test('only the item still open is asked about', () {
      final all = notices(
        now: DateTime(2026, 12, 14, 6),
        settings: eveningOnly,
        items: [
          lift.copyWith(doneByDay: {monday: 1}),
          lift.copyWith(id: 'run', name: 'Run'),
        ],
      );
      expect(all.first.planItemIds, ['run']);
    });

    test('a time that has passed is left out', () {
      final all = notices(
        now: DateTime(2026, 12, 14, 20),
        settings: eveningOnly,
        items: [lift],
      );
      expect(days(all, WorkoutReminderKind.evening), [thursday]);
    });

    test('a planned item with its times met is not asked about', () {
      final met = lift.copyWith(
        timesPerWeek: 2,
        doneByDay: {saturdayBefore: 1, sundayBefore: 1},
      );
      final all = notices(
        now: DateTime(2026, 12, 14, 6),
        settings: eveningOnly,
        items: [met],
      );
      expect(days(all, WorkoutReminderKind.evening), isEmpty);
    });

    test('both on: one of each a day, morning before evening', () {
      final all = notices(
        now: DateTime(2026, 12, 14, 6),
        settings: both,
        items: [lift],
      );
      expect([for (final n in all.take(2)) n.kind], [
        WorkoutReminderKind.morning,
        WorkoutReminderKind.evening,
      ]);
      for (final kind in WorkoutReminderKind.values) {
        final d = days(all, kind).toList();
        expect(d.toSet().length, d.length);
      }
    });
  });

  group('copy', () {
    test('never says behind, missed, a streak or catching up', () {
      const banned = [
        'behind',
        'miss',
        'streak',
        'catch up',
        'catch-up',
        'overdue',
        'fail',
        'lazy',
        'slack',
        'goal',
        'on track',
        'keep it up',
        "don't break",
      ];
      final all = <String>[
        WorkoutReminderCopy.morningLine,
        WorkoutReminderCopy.eveningLine,
        WorkoutReminderCopy.yesAction,
        WorkoutReminderCopy.notTodayAction,
        WorkoutReminderText.morningLeftTitle,
        WorkoutReminderText.eveningBody(plural: true),
        WorkoutReminderText.eveningBody(plural: false),
        for (final now in [monday, wednesday, thursday])
          for (final n in notices(
            now: DateTime(now.year, now.month, now.day, 5),
            settings: both,
            items: [
              lift,
              noDays,
              lift.copyWith(id: 'run', name: 'Run', timesPerWeek: 7),
            ],
          ))
            ...[n.title, n.body],
      ].map((s) => s.toLowerCase());
      for (final text in all) {
        for (final word in banned) {
          expect(text, isNot(contains(word)), reason: '"$text" has "$word"');
        }
      }
    });
  });
}
