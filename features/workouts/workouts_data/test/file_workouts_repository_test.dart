// The JSON fixtures are one line each, as they are on disk.
// ignore_for_file: lines_longer_than_80_chars

import 'dart:io';

import 'package:failures/failures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workouts_data/testing.dart';
import 'package:workouts_data/workouts_data.dart';
import 'package:workouts_domain/testing.dart';
import 'package:workouts_domain/workouts_domain.dart';

const lift = PlanItem(id: 'lift', name: 'Lift', timesPerWeek: 3, days: [1, 3]);
const tennis = PlanItem(id: 'tennis', name: 'Tennis', timesPerWeek: 2);

void main() {
  group('InMemoryWorkoutsRepository', () {
    runWorkoutsRepositoryContractTests(InMemoryWorkoutsRepository.new);
  });

  group('FileWorkoutsRepository', () {
    late Directory dir;
    late File file;

    setUp(() async {
      dir = await Directory.systemTemp.createTemp('workouts_test');
      file = File('${dir.path}/nested/workouts.json');
    });

    tearDown(() => dir.delete(recursive: true));

    group('contract', () {
      // A fresh file per test: setUp above runs first for each.
      runWorkoutsRepositoryContractTests(
        () => FileWorkoutsRepository(
          File(
            '${dir.path}/contract-${DateTime.now().microsecondsSinceEpoch}.json',
          ),
        ),
      );
    });

    test('a missing file reads as no plan, and nothing is written', () async {
      final repo = FileWorkoutsRepository(file);
      expect(await repo.read(), isOkWith(WorkoutsData.empty));
      expect(file.existsSync(), isFalse);
    });

    test('everything survives a relaunch, and no .tmp is left', () async {
      final repo = FileWorkoutsRepository(file);
      await repo.savePlan(const WorkoutPlan(items: [lift, tennis]));
      await repo.linkWorkoutType('tennis', 'tennis');
      await repo.linkWorkoutType('running', null);
      final answer = WorkoutAnswer(
        date: DateTime(2026, 12, 5),
        planItemId: 'lift',
        answeredAt: DateTime.utc(2026, 12, 5, 21, 30),
      );
      await repo.saveAnswer(answer);
      final reread = await FileWorkoutsRepository(file).read();
      final data = (reread as Ok<WorkoutsData>).value;
      expect(data.plan.items, [lift, tennis]);
      expect(data.links, {'tennis': 'tennis', 'running': null});
      expect(data.answers.single.date, DateTime(2026, 12, 5));
      expect(
        data.answers.single.answeredAt.isAtSameMomentAs(answer.answeredAt),
        isTrue,
      );
      expect(File('${file.path}.tmp').existsSync(), isFalse);
    });

    test('concurrent writes are applied one after another', () async {
      final repo = FileWorkoutsRepository(file);
      await repo.savePlan(const WorkoutPlan(items: [lift]));
      await Future.wait([
        for (var d = 1; d <= 6; d++)
          repo.saveAnswer(
            WorkoutAnswer(
              date: DateTime(2026, 12, d),
              planItemId: 'lift',
              answeredAt: DateTime.utc(2026, 12, d),
            ),
          ),
      ]);
      final data = ((await repo.read()) as Ok<WorkoutsData>).value;
      expect(data.answers, hasLength(6));
    });

    test('does not write health data or anything outside its file', () async {
      final repo = FileWorkoutsRepository(file);
      await repo.savePlan(const WorkoutPlan(items: [lift]));
      expect(file.parent.listSync().map((e) => e.path), [file.path]);
    });

    for (final (name, bytes) in [
      ('not JSON', 'nope'.codeUnits),
      ('not UTF-8', [0xff, 0xfe, 0x00]),
      ('no version', '{"plan":{"items":[]},"links":{},"answers":[]}'.codeUnits),
      (
        'a version below 1',
        '{"version":0,"plan":{"items":[]},"links":{},"answers":[]}'.codeUnits,
      ),
      ('a section missing', '{"version":1,"plan":{"items":[]}}'.codeUnits),
      (
        'an item with times a week out of range',
        '{"version":1,"plan":{"items":[{"id":"a","name":"A","timesPerWeek":9,"days":[]}]},"links":{},"answers":[]}'
            .codeUnits,
      ),
      (
        'an item with no name',
        '{"version":1,"plan":{"items":[{"id":"a","name":" ","timesPerWeek":1,"days":[]}]},"links":{},"answers":[]}'
            .codeUnits,
      ),
      (
        'more than 5 items',
        '{"version":1,"plan":{"items":[${[for (var i = 0; i < 6; i++) '{"id":"$i","name":"N","timesPerWeek":1,"days":[]}'].join(',')}]},"links":{},"answers":[]}'
            .codeUnits,
      ),
      (
        'a link that is not a string or null',
        '{"version":1,"plan":{"items":[]},"links":{"tennis":3},"answers":[]}'
            .codeUnits,
      ),
      (
        'an impossible answer date',
        '{"version":1,"plan":{"items":[{"id":"a","name":"A","timesPerWeek":1,"days":[]}]},"links":{},"answers":[{"date":"2026-02-30","planItemId":"a","answeredAt":"2026-12-05T21:00:00.000Z"}]}'
            .codeUnits,
      ),
      (
        'an impossible answeredAt',
        '{"version":1,"plan":{"items":[{"id":"a","name":"A","timesPerWeek":1,"days":[]}]},"links":{},"answers":[{"date":"2026-12-05","planItemId":"a","answeredAt":"2026-02-30T21:00:00.000Z"}]}'
            .codeUnits,
      ),
      (
        'a logged workout with no name',
        '{"version":2,"plan":{"items":[]},"links":{},"answers":[],"logged":[{"id":"l1","date":"2026-12-05","name":" ","loggedAt":"2026-12-05T21:00:00.000Z","planItemId":null,"activityType":null,"minutes":null}]}'
            .codeUnits,
      ),
      (
        'a logged workout with 0 minutes',
        '{"version":2,"plan":{"items":[]},"links":{},"answers":[],"logged":[{"id":"l1","date":"2026-12-05","name":"Run","loggedAt":"2026-12-05T21:00:00.000Z","planItemId":null,"activityType":null,"minutes":0}]}'
            .codeUnits,
      ),
      (
        'logged that is not a list',
        '{"version":2,"plan":{"items":[]},"links":{},"answers":[],"logged":{}}'
            .codeUnits,
      ),
      (
        'an answeredAt that is not a timestamp',
        '{"version":1,"plan":{"items":[{"id":"a","name":"A","timesPerWeek":1,"days":[]}]},"links":{},"answers":[{"date":"2026-12-05","planItemId":"a","answeredAt":"yesterday"}]}'
            .codeUnits,
      ),
      (
        'sessions that are not a list',
        '{"version":3,"plan":{"items":[]},"links":{},"answers":[],"sessions":{}}'
            .codeUnits,
      ),
      (
        'a session with no name',
        '{"version":3,"plan":{"items":[]},"links":{},"answers":[],"sessions":[{"id":"s1","date":"2026-12-05","planItemId":"a","workoutId":"d1","name":" ","startedAt":"2026-12-05T18:00:00.000Z","finishedAt":null,"activityType":null,"focuses":[],"note":null,"rounds":null,"exercises":[]}]}'
            .codeUnits,
      ),
      (
        'a set with a weight in no known unit',
        '{"version":3,"plan":{"items":[]},"links":{},"answers":[],"sessions":[{"id":"s1","date":"2026-12-05","planItemId":"a","workoutId":"d1","name":"Day 1","startedAt":"2026-12-05T18:00:00.000Z","finishedAt":null,"activityType":null,"focuses":[],"note":null,"rounds":null,"exercises":[{"id":"e","name":"Squat","sets":3,"reps":{"text":"8","count":8},"note":null,"done":[{"weight":{"value":10,"unit":"stones"},"reps":8}]}]}]}'
            .codeUnits,
      ),
      (
        'a set with 0 reps',
        '{"version":3,"plan":{"items":[]},"links":{},"answers":[],"sessions":[{"id":"s1","date":"2026-12-05","planItemId":"a","workoutId":"d1","name":"Day 1","startedAt":"2026-12-05T18:00:00.000Z","finishedAt":null,"activityType":null,"focuses":[],"note":null,"rounds":null,"exercises":[{"id":"e","name":"Squat","sets":3,"reps":{"text":"8","count":8},"note":null,"done":[{"weight":null,"reps":0}]}]}]}'
            .codeUnits,
      ),
      (
        'a workout on an impossible weekday',
        '{"version":3,"plan":{"items":[{"id":"a","name":"A","timesPerWeek":1,"days":[],"workouts":[{"id":"d1","name":"Day 1","weekday":8,"activityType":null,"focuses":[],"note":null,"rounds":null,"exercises":[]}]}]},"links":{},"answers":[]}'
            .codeUnits,
      ),
      (
        'workouts that are not a list',
        '{"version":3,"plan":{"items":[{"id":"a","name":"A","timesPerWeek":1,"days":[],"workouts":null}]},"links":{},"answers":[]}'
            .codeUnits,
      ),
    ]) {
      test('$name reads as no plan', () async {
        await file.parent.create(recursive: true);
        await file.writeAsBytes(bytes);
        expect(
          await FileWorkoutsRepository(file).read(),
          isOkWith(WorkoutsData.empty),
        );
      });
    }

    test('a version 1 file reads, with nothing logged', () async {
      await file.parent.create(recursive: true);
      await file.writeAsString(
        '{"version":1,"plan":{"items":[{"id":"a","name":"A","timesPerWeek":2,"days":[]}]},"links":{},"answers":[{"date":"2026-12-05","planItemId":"a","answeredAt":"2026-12-05T21:00:00.000Z"}]}',
      );
      final repo = FileWorkoutsRepository(file);
      final data = ((await repo.read()) as Ok<WorkoutsData>).value;
      expect(data.answers, hasLength(1));
      expect(data.logged, isEmpty);

      // The next write is the current version, with the answer kept.
      await repo.saveLoggedWorkout(
        LoggedWorkout(
          id: 'l1',
          date: DateTime(2026, 12, 6),
          name: 'Swim',
          loggedAt: DateTime(2026, 12, 6, 18),
          minutes: 40,
        ),
      );
      expect(file.readAsStringSync(), contains('"version":3'));
      final again =
          ((await FileWorkoutsRepository(file).read()) as Ok<WorkoutsData>)
              .value;
      expect(again.answers, hasLength(1));
      expect(again.logged.single.minutes, 40);
      expect(file.readAsStringSync(), isNot(contains('alorie')));
    });

    test('a file written by 1.4.1 reads with nothing lost, before and after '
        'the next write (#558)', () async {
      // Written by 1.4.1's own FileWorkoutsRepository, byte for byte.
      const written =
          '{"version":2,"plan":{"items":[{"id":"w1766000000000000-0","name":"Lift","timesPerWeek":3,"days":[1,3,5]},{"id":"w1766000000000000-1","name":"Tennis","timesPerWeek":2,"days":[]}]},"links":{"tennis":"w1766000000000000-1","traditionalStrengthTraining":"w1766000000000000-0","running":null},"answers":[{"date":"2026-12-21","planItemId":"w1766000000000000-0","answeredAt":"2026-12-21T21:04:05.123456Z"}],"logged":[{"id":"l1766500000000000","date":"2026-12-22","name":"Swim","loggedAt":"2026-12-22T18:00:00.000Z","planItemId":null,"activityType":"swimming","minutes":30},{"id":"l1766600000000000","date":"2026-12-23","name":"Tennis","loggedAt":"2026-12-23T18:00:00.000Z","planItemId":"w1766000000000000-1","activityType":null,"minutes":null}]}';
      const gym = 'w1766000000000000-0';
      const court = 'w1766000000000000-1';
      await file.parent.create(recursive: true);
      await file.writeAsString(written);

      void expectAll(WorkoutsData data) {
        expect(data.plan.items, const [
          PlanItem(id: gym, name: 'Lift', timesPerWeek: 3, days: [1, 3, 5]),
          PlanItem(id: court, name: 'Tennis', timesPerWeek: 2),
        ]);
        expect(data.links, {
          'tennis': court,
          'traditionalStrengthTraining': gym,
          'running': null,
        });
        expect(data.answers, [
          WorkoutAnswer(
            date: DateTime(2026, 12, 21),
            planItemId: gym,
            answeredAt: DateTime.utc(
              2026,
              12,
              21,
              21,
              4,
              5,
              123,
              456,
            ).toLocal(),
          ),
        ]);
        expect(data.logged, [
          LoggedWorkout(
            id: 'l1766500000000000',
            date: DateTime(2026, 12, 22),
            name: 'Swim',
            loggedAt: DateTime.utc(2026, 12, 22, 18).toLocal(),
            activityType: 'swimming',
            minutes: 30,
          ),
          LoggedWorkout(
            id: 'l1766600000000000',
            date: DateTime(2026, 12, 23),
            name: 'Tennis',
            loggedAt: DateTime.utc(2026, 12, 23, 18).toLocal(),
            planItemId: court,
          ),
        ]);
      }

      final repo = FileWorkoutsRepository(file);
      final before = ((await repo.read()) as Ok<WorkoutsData>).value;
      expectAll(before);
      expect(before.sessions, isEmpty);

      await repo.saveSession(
        WorkoutSession.start(
          item: before.plan.items.first,
          workout: const PlanWorkout(id: 'd1', name: 'Day 1'),
          now: DateTime(2026, 12, 28, 18),
        ),
      );
      final after =
          ((await FileWorkoutsRepository(file).read()) as Ok<WorkoutsData>)
              .value;
      expectAll(after);
      expect(after.sessions, hasLength(1));
    });

    test('an unfinished session survives a relaunch, sets and all', () async {
      const day1 = PlanWorkout(
        id: 'd1',
        name: 'Day 1',
        exercises: [
          PlanExercise(
            id: 'e1',
            name: 'Row',
            sets: 3,
            reps: PlannedReps(text: '8 each', count: 8),
          ),
        ],
      );
      final session = WorkoutSession.start(
        item: lift,
        workout: day1,
        now: DateTime(2026, 12, 28, 18),
      ).withSet('e1', const LoggedSet(reps: 8));
      await FileWorkoutsRepository(file).saveSession(session);

      final data =
          ((await FileWorkoutsRepository(file).read()) as Ok<WorkoutsData>)
              .value;
      expect(data.unfinishedSessions, [session]);
      expect(file.readAsStringSync(), isNot(contains('alorie')));
    });

    test('a newer version with the same fields still reads', () async {
      await file.parent.create(recursive: true);
      await file.writeAsString(
        '{"version":4,"plan":{"items":[{"id":"a","name":"A","timesPerWeek":2,"days":[]}]},"links":{"yoga":null},"answers":[],"extra":1}',
      );
      final data =
          ((await FileWorkoutsRepository(file).read()) as Ok<WorkoutsData>)
              .value;
      expect(data.plan.items.single.name, 'A');
      expect(data.isLinked('yoga'), isTrue);
    });

    test(
      'a link or answer to an item that is not in the plan is dropped',
      () async {
        await file.parent.create(recursive: true);
        await file.writeAsString(
          '{"version":1,"plan":{"items":[{"id":"a","name":"A","timesPerWeek":2,"days":[]}]},"links":{"tennis":"gone","yoga":null},"answers":[{"date":"2026-12-05","planItemId":"gone","answeredAt":"2026-12-05T21:00:00.000Z"}]}',
        );
        final data =
            ((await FileWorkoutsRepository(file).read()) as Ok<WorkoutsData>)
                .value;
        expect(data.isLinked('tennis'), isFalse);
        expect(data.isLinked('yoga'), isTrue);
        expect(data.answers, isEmpty);
      },
    );

    test("a plan saved before links followed names gets its type's link, and "
        '"not in the plan" is kept', () async {
      Future<WorkoutsData> stored(String links) async {
        await file.parent.create(recursive: true);
        await file.writeAsString(
          '{"version":1,"plan":{"items":[{"id":"a","name":"Tennis","timesPerWeek":1,"days":[]}]},"links":$links,"answers":[]}',
        );
        return ((await FileWorkoutsRepository(file).read()) as Ok<WorkoutsData>)
            .value;
      }

      expect((await stored('{"yoga":null}')).links, {
        'yoga': null,
        'tennis': 'a',
      });
      expect((await stored('{"tennis":null}')).links, {'tennis': null});
    });

    test('a save replaces an unreadable file', () async {
      await file.parent.create(recursive: true);
      await file.writeAsString('nope');
      final repo = FileWorkoutsRepository(file);
      await repo.savePlan(const WorkoutPlan(items: [lift]));
      final data = ((await repo.read()) as Ok<WorkoutsData>).value;
      expect(data.plan.items, [lift]);
    });

    test('a locate that throws is a storage failure', () async {
      final repo = FileWorkoutsRepository.locatedBy(
        () async => throw StateError('no directory'),
      );
      expect(
        await repo.read(),
        isA<Err<WorkoutsData>>().having(
          (e) => e.failure,
          'failure',
          isA<WorkoutsStorageFailure>(),
        ),
      );
    });

    test('a path that cannot be written is a storage failure', () async {
      // A directory where the file should be.
      await Directory(file.path).create(recursive: true);
      final repo = FileWorkoutsRepository(file);
      expect(
        await repo.read(),
        isA<Err<WorkoutsData>>().having(
          (e) => e.failure,
          'failure',
          isA<WorkoutsStorageFailure>(),
        ),
      );
      expect(
        await repo.savePlan(const WorkoutPlan(items: [lift])),
        isA<Err<WorkoutsData>>(),
      );
    });
  });
}

Matcher isOkWith(Object? value) =>
    isA<Ok<Object?>>().having((ok) => ok.value, 'value', value);
