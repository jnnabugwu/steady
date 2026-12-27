import 'package:failures/failures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:groups_data/testing/groups_repository_contract.dart';
import 'package:groups_domain/groups_domain.dart';

/// A [GroupsWeekRepository] with the groups it's about, and the knobs its
/// contract turns.
abstract interface class GroupsWeekHarness {
  /// The repository under test.
  GroupsWeekRepository get repository;

  /// The members and groups on the same server.
  GroupsHarness get base;

  /// [memberId]'s stones on the server become [stones].
  void setStones(String memberId, Map<DateTime, GroupStone> stones);

  /// [memberId] joined [groupId] on [day].
  void setJoined(String groupId, String memberId, DateTime day);

  /// Friend [from] waves at [to] on [day], with [extra].
  void friendWaves({
    required String from,
    required String to,
    required DateTime day,
    WaveExtra? extra,
  });

  /// How many different waves [memberId] sent.
  int wavesFrom(String memberId);

  /// What the server kept with [from]'s wave at [to] on [day].
  WaveExtra? sentWith({
    required String from,
    required String to,
    required DateTime day,
  });
}

/// Runs the shared `GroupsWeekRepository` contract against what [build]
/// makes: the hosted repository over a stand-in server, and the domain's
/// in-memory one. Test-only: never import it from `lib/src/`.
void runGroupsWeekRepositoryContractTests(GroupsWeekHarness Function() build) {
  // The week of Friday 2026-12-18.
  final friday = DateTime(2026, 12, 18);
  final saturday = DateTime(2026, 12, 19);
  final sunday = DateTime(2026, 12, 20);

  late GroupsWeekHarness h;
  late GroupsWeekRepository repository;
  setUp(() {
    h = build();
    repository = h.repository;
  });

  T ok<T>(Result<T> result) => switch (result) {
    Ok(:final value) => value,
    Err(:final failure) => fail('Expected Ok, got $failure'),
  };
  Matcher failsWith<F extends GroupsFailure>() =>
      isA<Err<Object?>>().having((e) => e.failure, 'failure', isA<F>());

  Future<String> member() async {
    ok(await h.base.members.createMember('Maya'));
    final id = ok(await h.base.members.memberId());
    return id!;
  }

  Future<FriendGroup> joined(
    String name, {
    List<String> people = const ['Sam'],
  }) async {
    final code = h.base.addFriendsGroup(name, people: people);
    final group = ok(await h.base.repository.joinGroup(code));
    return group;
  }

  Map<String, Future<Result<Object?>> Function()> everything(
    String groupId,
    String friend,
  ) => {
    'sendWeek': () => repository.sendWeek(
      StoneWeek(start: friday, stones: {friday: GroupStone.logged}),
    ),
    'week': () => repository.week(groupId, friday),
    'wave': () => repository.wave(friend, sunday),
    'waves': () => repository.waves(sunday),
  };

  group('GroupsWeekRepository contract', () {
    test('with no member, nothing is sent', () async {
      for (final MapEntry(key: name, value: call) in everything(
        'g',
        'm',
      ).entries) {
        expect(
          await call(),
          failsWith<GroupsNotAMemberFailure>(),
          reason: name,
        );
      }
      expect(h.base.requests, 0);
    });

    test('without consent, nothing is sent', () async {
      await member();
      final crew = await joined('Crew');
      final before = h.base.requests;
      h.base.consentGiven = false;
      for (final MapEntry(key: name, value: call) in everything(
        crew.id,
        crew.members.first.id,
      ).entries) {
        expect(
          await call(),
          failsWith<GroupsConsentNotGivenFailure>(),
          reason: name,
        );
      }
      expect(h.base.requests, before);
    });

    test('in no group, a week is refused', () async {
      await member();
      expect(
        await repository.sendWeek(StoneWeek(start: friday, stones: const {})),
        failsWith<GroupsNotInGroupFailure>(),
      );
    });

    test('a sent week is what the group sees, and a day left out of the next '
        'one loses its stone', () async {
      final me = await member();
      final crew = await joined('Crew');
      Future<Map<DateTime, GroupStone>> seen() async =>
          ok(await repository.week(crew.id, friday)).byId(me)!.stones;

      final both = {friday: GroupStone.logged, saturday: GroupStone.partial};
      for (var i = 0; i < 2; i++) {
        ok(await repository.sendWeek(StoneWeek(start: friday, stones: both)));
        expect(await seen(), both);
      }
      ok(
        await repository.sendWeek(
          StoneWeek(start: friday, stones: {saturday: GroupStone.partial}),
        ),
      );
      expect(await seen(), {saturday: GroupStone.partial});
      ok(await repository.sendWeek(StoneWeek(start: friday, stones: const {})));
      expect(await seen(), isEmpty);
    });

    test("sending this week leaves last week's stones", () async {
      final me = await member();
      final crew = await joined('Crew');
      final lastFriday = DateTime(2026, 12, 11);
      for (final start in [lastFriday, friday]) {
        ok(
          await repository.sendWeek(
            StoneWeek(start: start, stones: {start: GroupStone.logged}),
          ),
        );
      }
      expect(ok(await repository.week(crew.id, lastFriday)).byId(me)!.stones, {
        lastFriday: GroupStone.logged,
      });
    });

    test('everyone is there, as they joined, with the whole week they '
        'joined in and none before it', () async {
      final me = await member();
      final crew = await joined('Crew', people: ['Sam', 'Alex']);
      final sam = crew.members[0].id;
      h
        ..setStones(sam, {
          DateTime(2026, 12, 17): GroupStone.logged,
          friday: GroupStone.logged,
          sunday: GroupStone.partial,
        })
        ..setJoined(crew.id, sam, saturday);
      final week = ok(await repository.week(crew.id, friday));
      expect(week.start, friday);
      expect(week.people.map((p) => p.name), ['Sam', 'Alex', 'Maya']);
      expect(week.startingWith(me).map((p) => p.name), ['Maya', 'Sam', 'Alex']);
      expect(week.people[0].stones, {
        friday: GroupStone.logged,
        sunday: GroupStone.partial,
      });
      final before = ok(await repository.week(crew.id, DateTime(2026, 12, 11)));
      expect(before.people[0].stones, isEmpty);
      expect(week.people[1].stones, isEmpty);
    });

    test("a group they aren't in says so", () async {
      await member();
      expect(
        await repository.week('nope', friday),
        failsWith<GroupsNotInGroupFailure>(),
      );
    });

    test('a wave is one a day, whatever groups they share; waving at anyone '
        'else is refused', () async {
      final me = await member();
      final crew = await joined('Crew');
      final sam = crew.members.first.id;
      ok(await repository.wave(sam, sunday));
      ok(await repository.wave(sam, sunday));
      expect(h.wavesFrom(me), 1);
      for (final other in [me, 'nobody']) {
        expect(
          await repository.wave(other, sunday),
          failsWith<GroupsMemberGoneFailure>(),
          reason: other,
        );
      }
      expect(h.wavesFrom(me), 1);
    });

    test('a wave carries the line that was picked; a second one that day '
        "doesn't change it", () async {
      final me = await member();
      final crew = await joined('Crew');
      final sam = crew.members.first.id;
      ok(await repository.wave(sam, sunday, extra: WaveLine.thankYou));
      expect(h.sentWith(from: me, to: sam, day: sunday), WaveLine.thankYou);
      ok(await repository.wave(sam, sunday, extra: WaveLine.thinkingOfYou));
      expect(h.sentWith(from: me, to: sam, day: sunday), WaveLine.thankYou);
      ok(await repository.wave(sam, saturday, extra: WaveSticker.highFive));
      expect(
        h.sentWith(from: me, to: sam, day: saturday),
        WaveSticker.highFive,
      );
      ok(await repository.wave(sam, friday));
      expect(h.sentWith(from: me, to: sam, day: friday), isNull);
    });

    test('a wave arrives with its line or sticker', () async {
      final me = await member();
      final crew = await joined('Crew', people: ['Sam', 'Alex', 'Kim']);
      final [sam, alex, kim, ...] = [for (final m in crew.members) m.id];
      h
        ..friendWaves(
          from: sam,
          to: me,
          day: sunday,
          extra: WaveLine.thinkingOfYou,
        )
        ..friendWaves(
          from: kim,
          to: me,
          day: sunday,
          extra: WaveSticker.highFive,
        )
        ..friendWaves(from: alex, to: me, day: sunday);
      final waves = ok(await repository.waves(sunday));
      expect(
        {for (final wave in waves) wave.name: wave.extra},
        {
          'Sam': WaveLine.thinkingOfYou,
          'Kim': WaveSticker.highFive,
          'Alex': null,
        },
      );
    });

    test('waves are read by day, with the groups shared, and only from people '
        'still in one', () async {
      final me = await member();
      final crew = await joined('Crew', people: ['Sam', 'Alex']);
      final [sam, alex, ...] = [for (final m in crew.members) m.id];
      h
        ..friendWaves(from: sam, to: me, day: sunday)
        ..friendWaves(from: alex, to: me, day: saturday);
      expect(ok(await repository.waves(sunday)), [
        GroupWave(memberId: sam, name: 'Sam', groupIds: [crew.id], day: sunday),
      ]);
      expect(ok(await repository.waves(saturday)).single.name, 'Alex');
      expect(ok(await repository.waves(friday)), isEmpty);
      h.base.takeOut(crew.id, sam);
      expect(ok(await repository.waves(sunday)), isEmpty);
    });

    for (final (name, turn, expected)
        in <(String, void Function(GroupsHarness h, String me), Matcher)>[
          (
            'offline',
            (h, _) => h.offline = true,
            failsWith<GroupsOfflineFailure>(),
          ),
          (
            'switched off',
            (h, _) => h.turnedOff = true,
            failsWith<GroupsTurnedOffFailure>(),
          ),
          ('banned', (h, me) => h.ban(me), failsWith<GroupsBannedFailure>()),
          (
            'a member the server deleted',
            (h, me) => h.forget(me),
            failsWith<GroupsNotAMemberFailure>(),
          ),
        ]) {
      test('$name is its own failure, everywhere', () async {
        final me = await member();
        final crew = await joined('Crew');
        turn(h.base, me);
        for (final MapEntry(key: call, value: send) in everything(
          crew.id,
          crew.members.first.id,
        ).entries) {
          expect(await send(), expected, reason: call);
        }
      });
    }
  });
}
