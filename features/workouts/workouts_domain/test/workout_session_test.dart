import 'package:flutter_test/flutter_test.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:workouts_domain/workouts_domain.dart';

/// Workouts done from the plan (#558): the sets, "last time", and counting
/// each one once.
void main() {
  // Friday 2026-12-04 to Thursday 2026-12-10.
  final window = (first: DateTime(2026, 12, 4), last: DateTime(2026, 12, 10));
  const strength = 'traditionalStrengthTraining';
  const squat = PlanExercise(
    id: 'squat',
    name: 'Goblet squat',
    sets: 3,
    reps: PlannedReps(text: '12–15', count: 12),
  );
  const plank = PlanExercise(
    id: 'plank',
    name: 'Plank',
    reps: PlannedReps(text: '45 sec'),
  );
  const day1 = PlanWorkout(
    id: 'd1',
    name: 'Day 1',
    activityType: strength,
    focuses: [WorkoutFocus.lowerBody],
    exercises: [squat, plank],
  );
  const lift = PlanItem(
    id: 'lift',
    name: 'Lift',
    timesPerWeek: 3,
    workouts: [day1],
  );
  const tennis = PlanItem(id: 'tennis', name: 'Tennis', timesPerWeek: 2);
  const plan = WorkoutPlan(items: [lift, tennis]);

  LoggedSet pounds(double weight, int reps) =>
      LoggedSet(weight: LiftedWeight(weight, WeightUnit.pounds), reps: reps);

  WorkoutSession start(DateTime now) =>
      WorkoutSession.start(item: lift, workout: day1, now: now);
  WorkoutSession done(DateTime now) =>
      start(now).finish(now.add(const Duration(hours: 1)));

  HealthWorkout recorded(DateTime start, {String type = strength}) =>
      HealthWorkout(
        activityType: type,
        start: start,
        end: start.add(const Duration(hours: 1)),
        durationSeconds: 3600,
      );

  group('WorkoutSession', () {
    test("starts on the local day, with the plan's names and no sets", () {
      final s = start(DateTime(2026, 12, 7, 18, 30));
      expect(s.date, DateTime(2026, 12, 7));
      expect(s.planItemId, 'lift');
      expect(s.workoutId, 'd1');
      expect(s.name, 'Day 1');
      expect(s.focuses, [WorkoutFocus.lowerBody]);
      expect(s.exercises.map((e) => e.name), ['Goblet squat', 'Plank']);
      expect(s.exercises.every((e) => e.sets.isEmpty), isTrue);
      expect(s.isFinished, isFalse);
      expect(s.isValid, isTrue);
    });

    test('logs, corrects and takes back sets, more than planned too', () {
      var s = start(DateTime(2026, 12, 7));
      for (var i = 1; i <= 4; i++) {
        s = s.withSet('squat', pounds(40, i));
      }
      s = s
          .withSet('plank', const LoggedSet())
          .withSetAt('squat', 1, pounds(45, 12))
          .withoutSet('squat', 0);
      expect(s.exercises[0].sets, [
        pounds(45, 12),
        pounds(40, 3),
        pounds(40, 4),
      ]);
      expect(s.exercises[1].sets, [const LoggedSet()]);
      expect(s.isValid, isTrue);
      // Nothing there: nothing changes.
      expect(s.withSet('gone', pounds(1, 1)), s);
      expect(s.withoutSet('squat', 9), s);
    });

    test('finishes with sets left, once', () {
      final at = DateTime(2026, 12, 7, 19);
      final s = start(DateTime(2026, 12, 7, 18)).finish(at);
      expect(s.finishedAt, at);
      expect(s.finish(DateTime(2026, 12, 8)).finishedAt, at);
    });

    test("a circuit plans each exercise's sets in every round", () {
      final s = WorkoutSession.start(
        item: lift,
        workout: day1.copyWith(rounds: 4),
        now: DateTime(2026, 12, 7),
      );
      expect(s.exercises.map(s.plannedSetsOf), [12, 4]);
      final plain = start(DateTime(2026, 12, 7));
      expect(plain.exercises.map(plain.plannedSetsOf), [3, 1]);
    });
  });

  group('WorkoutsData', () {
    final session = done(DateTime(2026, 12, 7, 18));
    final base = const WorkoutsData(
      plan: plan,
      links: {strength: 'lift'},
    ).withSession(session);

    test('changing the plan keeps every past session as it was', () {
      for (final next in [
        WorkoutPlan(
          items: [lift.copyWith(name: 'Gym', workouts: const [])],
        ),
        const WorkoutPlan(items: [tennis]),
        WorkoutPlan.empty,
      ]) {
        expect(base.withPlan(next).sessions, [session]);
      }
    });

    test('the other changes keep them too', () {
      final day = DateTime(2026, 12, 8);
      final changed = base
          .withLink('running', null)
          .withAnswer(
            WorkoutAnswer(date: day, planItemId: 'lift', answeredAt: day),
          )
          .withoutAnswer(day, 'lift')
          .withLoggedWorkout(
            LoggedWorkout(id: 'l', date: day, name: 'Run', loggedAt: day),
          )
          .withoutLoggedWorkout('l');
      expect(changed.sessions, [session]);
    });

    test('an invalid session is refused', () {
      expect(base.withSession(session.copyWith(name: ' ')), base);
    });
  });

  group('lastTimeFor', () {
    WorkoutSession withSquat(
      DateTime now,
      double weight, {
      String id = 'squat',
      String name = 'Goblet squat',
    }) => WorkoutSession.start(
      item: lift,
      workout: day1.copyWith(
        exercises: [squat.copyWith(id: id, name: name)],
      ),
      now: now,
    ).withSet(id, pounds(weight, 12)).finish(now);

    double? last(
      List<WorkoutSession> sessions, {
      String id = 'squat',
      String name = 'Goblet squat',
      WorkoutSession? before,
    }) => lastTimeFor(
      sessions: sessions,
      exerciseId: id,
      name: name,
      before: before,
    )?.exercise.sets.first.weight?.value;

    final first = withSquat(DateTime(2026, 11, 30, 18), 40);
    final second = withSquat(DateTime(2026, 12, 7, 18), 45);

    test('is the latest, in whatever order they come', () {
      expect(last([second, first]), 45);
      expect(last([]), isNull);
    });

    test('before a session is the one before it, not itself or a later', () {
      expect(last([first, second], before: second), 40);
      expect(last([first, second], before: first), isNull);
      final underway = start(DateTime(2026, 12, 14));
      expect(last([first, second, underway], before: underway), 45);
    });

    test('finds a renamed exercise by its id', () {
      expect(last([first], name: 'Front squat'), 40);
    });

    test('finds it by name, ignoring case, once the ids are new', () {
      expect(last([first], id: 'new', name: ' goblet SQUAT '), 40);
      expect(last([first], id: 'new', name: 'Front squat'), isNull);
    });

    test('goes by id before name', () {
      final sameName = withSquat(DateTime(2026, 12, 8), 99, id: 'other');
      expect(last([second, sameName]), 45);
    });

    test('skips a session with no set of it, and an unfinished one', () {
      final skipped = done(DateTime(2026, 12, 8));
      final underway = start(DateTime(2026, 12, 9))
          .withSet('squat', pounds(60, 1));
      expect(last([second, skipped, underway]), 45);
    });
  });

  group('workoutWeek', () {
    WorkoutWeek week({
      List<WorkoutSession> sessions = const [],
      List<HealthWorkout> workouts = const [],
      List<WorkoutAnswer> answers = const [],
      List<LoggedWorkout> logged = const [],
      WorkoutPlan thePlan = plan,
      Map<String, String?> links = const {
        strength: 'lift',
        'functionalStrengthTraining': 'lift',
      },
    }) => workoutWeekOf(
      WorkoutsData(
        plan: thePlan,
        links: links,
        answers: answers,
        logged: logged,
        sessions: sessions,
      ),
      workouts,
      window,
    );
    final evening = DateTime(2026, 12, 7, 18);
    final morning = DateTime(2026, 12, 7, 7);

    test('a finished session counts once toward its item', () {
      final w = week(sessions: [done(evening)]);
      expect(w.items[0].sessions, hasLength(1));
      expect(w.items[0].count, 1);
      expect(w.items[1].count, 0);
      expect(w.recordedSessions, isEmpty);
    });

    test('an unfinished one does not count, nor one outside the week', () {
      final w = week(
        sessions: [
          start(evening),
          done(DateTime(2026, 12, 3, 18)),
          done(DateTime(2026, 12, 11)),
        ],
      );
      expect(w.items[0].count, 0);
      expect(w.unrecordedSessions, isEmpty);
    });

    test('with a workout Health has that day it is one, either way round', () {
      for (final start in [evening, morning, DateTime(2026, 12, 7, 23)]) {
        final w = week(sessions: [done(evening)], workouts: [recorded(start)]);
        expect(w.items[0].count, 1);
        expect(w.items[0].recorded, hasLength(1));
        expect(w.items[0].sessions, isEmpty);
        expect(w.recordedSessions.single.session.id, done(evening).id);
      }
    });

    test('with two Health has it is two, as the nearest one', () {
      final w = week(
        sessions: [done(evening)],
        workouts: [
          recorded(morning),
          recorded(
            evening.add(const Duration(minutes: 5)),
            type: 'functionalStrengthTraining',
          ),
        ],
      );
      expect(w.items[0].count, 2);
      expect(
        w.recordedSessions.single.workout.activityType,
        'functionalStrengthTraining',
      );
    });

    test('two sessions are two, with none, one or two in Health', () {
      final sessions = [done(morning), done(evening)];
      expect(week(sessions: sessions).items[0].count, 2);
      final one = week(sessions: sessions, workouts: [recorded(evening)]);
      expect(one.items[0].count, 2);
      expect(one.items[0].sessions.single.startedAt, morning);
      final two = week(
        sessions: sessions,
        workouts: [recorded(morning), recorded(evening)],
      );
      expect(two.items[0].count, 2);
      expect(two.recordedSessions, hasLength(2));
    });

    test('another day, or another item, in Health is another workout', () {
      final w = week(
        sessions: [done(evening)],
        workouts: [
          recorded(DateTime(2026, 12, 8, 18)),
          recorded(evening, type: 'tennis'),
        ],
        links: {strength: 'lift', 'tennis': 'tennis'},
      );
      expect(w.items[0].count, 2);
      expect(w.items[1].count, 1);
    });

    test('with a "yes" for the same item and day it is one', () {
      final yes = WorkoutAnswer(
        date: DateTime(2026, 12, 7),
        planItemId: 'lift',
        answeredAt: evening,
      );
      final w = week(sessions: [done(evening)], answers: [yes]);
      expect(w.items[0].count, 1);
      expect(w.items[0].saidYes, isEmpty);
      // Underway, the yes still stands.
      expect(
        week(sessions: [start(evening)], answers: [yes]).items[0].saidYes,
        hasLength(1),
      );
      // And all three are one.
      expect(
        week(
          sessions: [done(evening)],
          answers: [yes],
          workouts: [recorded(evening)],
        ).items[0].count,
        1,
      );
    });

    test('a workout logged by hand stays one of its own', () {
      final byHand = LoggedWorkout(
        id: 'l1',
        date: DateTime(2026, 12, 7),
        name: 'Lift',
        loggedAt: evening,
        planItemId: 'lift',
      );
      final w = week(sessions: [done(evening)], logged: [byHand]);
      expect(w.items[0].count, 2);
      expect(w.items[0].loggedCount, 2);
    });

    test('once its item is gone it counts by its type, else under Other', () {
      const gym = PlanItem(id: 'gym', name: 'Gym', timesPerWeek: 2);
      const replaced = WorkoutPlan(items: [gym]);
      final byType = week(
        sessions: [done(evening)],
        thePlan: replaced,
        links: {strength: 'gym'},
      );
      expect(byType.items[0].count, 1);

      final none = week(
        sessions: [done(evening)],
        thePlan: replaced,
        links: {},
      );
      expect(none.items[0].count, 0);
      expect(none.otherSessions, hasLength(1));
      expect(none.unrecordedSessions, hasLength(1));

      // Health's own, of the same type, is that one; another type isn't.
      for (final links in [
        <String, String?>{},
        <String, String?>{strength: null},
      ]) {
        final w = week(
          sessions: [done(evening)],
          workouts: [
            recorded(evening, type: 'running'),
            recorded(morning),
          ],
          thePlan: replaced,
          links: links,
        );
        expect(w.otherSessions, isEmpty);
        expect(w.recordedSessions.single.workout.activityType, strength);
      }
    });
  });
}
