import 'package:failures/failures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:groups_domain/groups_domain.dart';

/// A [GroupsRepository] with the [GroupsMemberRepository] it shares a server
/// with, and the knobs the contract turns.
abstract interface class GroupsHarness {
  /// The repository under test.
  GroupsRepository get repository;

  /// Who the person is, on a new iPhone: no member yet.
  GroupsMemberRepository get members;

  /// Whether the person has agreed.
  abstract bool consentGiven;

  /// Whether the server can't be reached.
  abstract bool offline;

  /// Whether Groups are switched off on the server.
  abstract bool turnedOff;

  /// How many groups a person can be in.
  abstract int groupLimit;

  /// How many groups requests reached the server.
  int get requests;

  /// The names of every group on the server.
  List<String> get groupNames;

  /// Someone else's group with [people] in it. Returns a code for it.
  String addFriendsGroup(String name, {List<String> people});

  /// The code of [groupId] stops working: expired or turned off.
  void endInvite(String groupId);

  /// Takes the person [memberId] out of [groupId].
  void takeOut(String groupId, String memberId);

  /// The next start happens on the server, but its answer never arrives.
  void loseNextStart();

  /// This iPhone loses its copies of the codes, as on another iPhone.
  void forgetKeptCodes();

  /// The server bans [memberId].
  void ban(String memberId);

  /// The server deletes [memberId].
  void forget(String memberId);
}

/// Runs the shared `GroupsRepository` contract against what [build] makes:
/// the hosted repository over a stand-in server, and the domain's in-memory
/// one, so presentation tests rely on the same behaviour.
///
/// Test-only: never import it from `lib/src/`.
void runGroupsRepositoryContractTests(GroupsHarness Function() build) {
  late GroupsHarness h;
  late GroupsRepository repository;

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

  Future<String> join(String name) async {
    ok(await h.members.createMember(name));
    final id = ok(await h.members.memberId());
    return id!;
  }

  /// Every request here, by name.
  Map<String, Future<Result<Object?>> Function()> everything(
    String groupId,
    String code,
  ) => {
    'myGroups': repository.myGroups,
    'startGroup': () => repository.startGroup('Crew'),
    'joinGroup': () => repository.joinGroup(code),
    'invite': () => repository.invite(groupId),
    'makeInvite': () => repository.makeInvite(groupId),
  };

  group('GroupsRepository contract', () {
    test('with no member: no groups, no limit, and nothing is sent', () async {
      expect(ok(await repository.myGroups()), const MyGroups());
      for (final result in [
        await repository.startGroup('Crew'),
        await repository.joinGroup('K7QM4XRD'),
        await repository.invite('a'),
        await repository.makeInvite('a'),
      ]) {
        expect(result, failsWith<GroupsNotAMemberFailure>());
      }
      expect(h.requests, 0);
    });

    test('without consent, nothing is sent, member or not', () async {
      await join('Maya');
      final started = ok(await repository.startGroup('Crew'));
      final code = h.addFriendsGroup('Hikers');
      final before = h.requests;
      h.consentGiven = false;
      for (final MapEntry(key: name, value: call) in everything(
        started.id,
        code,
      ).entries) {
        expect(
          await call(),
          failsWith<GroupsConsentNotGivenFailure>(),
          reason: name,
        );
      }
      expect(h.requests, before);
      expect(h.groupNames, ['Crew', 'Hikers']);
    });

    test('starting: only you in it, you run it, and the name is '
        'trimmed', () async {
      final me = await join('Maya');
      final started = ok(await repository.startGroup('  Crew '));
      expect(started.name, 'Crew');
      expect(started.youRunIt, isTrue);
      expect(started.members, [
        GroupMember(id: me, name: 'Maya', runsGroup: true),
      ]);
      expect(started.running?.inviteExpiresAt, isNull);
      final mine = ok(await repository.myGroups());
      expect(mine.groups, [started]);
      expect(mine.groupLimit, h.groupLimit);
      expect(mine.myName, 'Maya');
    });

    test('a group name of 40 characters is fine, emoji counted once; blank '
        "or longer is the group name's own failure", () async {
      await join('Maya');
      ok(await repository.startGroup('🙂' * groupNameMaxLength));
      for (final name in ['', '  ', 'a' * (groupNameMaxLength + 1)]) {
        expect(
          await repository.startGroup(name),
          failsWith<GroupsInvalidGroupNameFailure>(),
          reason: '"$name"',
        );
      }
    });

    test('a start whose answer is lost is there to be found', () async {
      await join('Maya');
      h.loseNextStart();
      expect(
        await repository.startGroup('Crew'),
        failsWith<GroupsOfflineFailure>(),
      );
      expect(ok(await repository.myGroups()).groups.single.name, 'Crew');
    });

    test('joining takes the code in any case, with or without the '
        'dash', () async {
      await join('Maya');
      final code = h.addFriendsGroup('Hikers', people: ['Sam', 'Alex']);
      final typed =
          ' ${code.substring(0, 4).toLowerCase()} - ${code.substring(4)}';
      final joined = ok(await repository.joinGroup(typed));
      expect(joined.name, 'Hikers');
      expect(joined.members.map((m) => m.name), ['Sam', 'Alex', 'Maya']);
      expect(joined.members.map((m) => m.runsGroup), [true, false, false]);
      expect(joined.youRunIt, isFalse);
      expect(joined.running, isNull);
    });

    test('joining a group twice returns it, even at the limit', () async {
      await join('Maya');
      h.groupLimit = 1;
      final code = h.addFriendsGroup('Hikers');
      final joined = ok(await repository.joinGroup(code));
      expect(ok(await repository.joinGroup(code)), joined);
      expect(ok(await repository.myGroups()).groups, [joined]);
    });

    test("text that can't be a code sends nothing; a code that opens "
        'nothing is the same failure', () async {
      await join('Maya');
      final before = h.requests;
      for (final typed in ['', 'K7QM', 'K7QM-4XRD-9', 'Käm4-4XRD']) {
        expect(
          await repository.joinGroup(typed),
          failsWith<GroupsInviteInvalidFailure>(),
          reason: '"$typed"',
        );
      }
      expect(h.requests, before);
      expect(
        await repository.joinGroup('WWWW-WWWW'),
        failsWith<GroupsInviteInvalidFailure>(),
      );
      expect(h.requests, before + 1);
    });

    test('a full group says so', () async {
      await join('Maya');
      final code = h.addFriendsGroup(
        'Hikers',
        people: [for (var i = 0; i < 8; i++) 'Friend $i'],
      );
      expect(
        await repository.joinGroup(code),
        failsWith<GroupsGroupFullFailure>(),
      );
    });

    test("at the limit, starting and joining say so with the server's "
        'number', () async {
      await join('Maya');
      h.groupLimit = 2;
      ok(await repository.startGroup('One'));
      expect(ok(await repository.myGroups()).atLimit, isFalse);
      ok(await repository.startGroup('Two'));
      expect(ok(await repository.myGroups()).atLimit, isTrue);
      final code = h.addFriendsGroup('Hikers');
      for (final result in [
        await repository.startGroup('Three'),
        await repository.joinGroup(code),
      ]) {
        expect(
          result,
          isA<Err<FriendGroup>>().having(
            (e) => e.failure,
            'failure',
            const GroupsLimitFailure(groupLimit: 2),
          ),
        );
      }
    });

    test('looking at the invite again shows the same code: it never turns '
        'one off', () async {
      await join('Maya');
      final started = ok(await repository.startGroup('Crew'));
      final first = ok(await repository.invite(started.id));
      expect(readGroupInviteCode(first.displayCode), first.code);
      expect(ok(await repository.invite(started.id)), first);
      final both = await Future.wait([
        repository.invite(started.id),
        repository.invite(started.id),
      ]);
      expect(both.map(ok), [first, first]);
    });

    test('two first looks at once make one code', () async {
      await join('Maya');
      final started = ok(await repository.startGroup('Crew'));
      final both = await Future.wait([
        repository.invite(started.id),
        repository.invite(started.id),
      ]);
      expect(both.map(ok).toSet(), hasLength(1));
    });

    test("a code that stopped working is replaced; another group's is "
        'kept', () async {
      await join('Maya');
      final one = ok(await repository.startGroup('One'));
      final two = ok(await repository.startGroup('Two'));
      final first = ok(await repository.invite(one.id));
      final other = ok(await repository.invite(two.id));
      h.endInvite(one.id);
      final next = ok(await repository.invite(one.id));
      expect(next.code, isNot(first.code));
      expect(ok(await repository.invite(one.id)), next);
      expect(ok(await repository.invite(two.id)), other);
    });

    test("a working code this iPhone doesn't have is only replaced when "
        'asked', () async {
      await join('Maya');
      final started = ok(await repository.startGroup('Crew'));
      final first = ok(await repository.invite(started.id));
      h.forgetKeptCodes();
      for (var i = 0; i < 2; i++) {
        expect(
          await repository.invite(started.id),
          failsWith<GroupsInviteElsewhereFailure>(),
        );
      }
      final made = ok(await repository.makeInvite(started.id));
      expect(made.code, isNot(first.code));
      expect(ok(await repository.invite(started.id)), made);
    });

    test("only whoever runs a group gets a code; a group they aren't in "
        'says so', () async {
      final me = await join('Maya');
      final joined = ok(
        await repository.joinGroup(h.addFriendsGroup('Hikers')),
      );
      for (final call in [repository.invite, repository.makeInvite]) {
        expect(await call(joined.id), failsWith<GroupsNotRunnerFailure>());
      }
      h.takeOut(joined.id, me);
      for (final call in [repository.invite, repository.makeInvite]) {
        expect(await call(joined.id), failsWith<GroupsNotInGroupFailure>());
      }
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
        final me = await join('Maya');
        final started = ok(await repository.startGroup('Crew'));
        final code = h.addFriendsGroup('Hikers');
        turn(h, me);
        for (final MapEntry(key: call, value: send) in everything(
          started.id,
          code,
        ).entries) {
          expect(await send(), expected, reason: call);
        }
      });
    }
  });
}
