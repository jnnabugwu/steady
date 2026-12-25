import 'package:failures/failures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:groups_data/testing/groups_repository_contract.dart';
import 'package:groups_domain/groups_domain.dart';

/// A [GroupsManageRepository] with the groups it shares a server with, and
/// the knobs the contract turns.
abstract interface class GroupsManageHarness implements GroupsHarness {
  /// The repository under test.
  GroupsManageRepository get manage;

  /// The groups this iPhone has a code for.
  Set<String> get keptCodes;

  /// How many reports the server has stored.
  int get reportCount;

  /// Someone called [name] joins [groupId]. Returns their ID.
  String friendJoins(String groupId, String name);

  /// [people] of [groupId] have been away for at least [months] months.
  void setAway(String groupId, {required int months, required int people});

  /// The clean-up takes the person [memberId] out of [groupId].
  void takeOutForBeingAway(String groupId, String memberId);

  /// The person [memberId] goes from [groupId], whoever they are.
  void goes(String groupId, String memberId);

  /// A report changes the name of [memberId] to "Friend".
  void resetName(String memberId);

  /// A report changes the name of [groupId] to "Group".
  void resetGroupName(String groupId);
}

/// Runs the shared `GroupsManageRepository` contract against what [build]
/// makes: the hosted repository over a stand-in server, and the domain's
/// in-memory one, so presentation tests rely on the same behaviour. Both are
/// our reading of steady-backend's README, not recorded answers.
///
/// Test-only: never import it from `lib/src/`.
void runGroupsManageRepositoryContractTests(
  GroupsManageHarness Function() build,
) {
  late GroupsManageHarness h;
  late GroupsManageRepository manage;

  setUp(() {
    h = build();
    manage = h.manage;
  });

  T ok<T>(Result<T> result) => switch (result) {
    Ok(:final value) => value,
    Err(:final failure) => fail('Expected Ok, got $failure'),
  };
  Matcher failsWith<F extends GroupsFailure>() =>
      isA<Err<Object?>>().having((e) => e.failure, 'failure', isA<F>());

  Future<String> member([String name = 'Maya']) async {
    ok(await h.members.createMember(name));
    return ok<String?>(await h.members.memberId())!;
  }

  Future<FriendGroup> started([String name = 'Crew']) async =>
      ok<FriendGroup>(await h.repository.startGroup(name));
  Future<FriendGroup> joined([String name = 'Hikers']) async =>
      ok<FriendGroup>(await h.repository.joinGroup(h.addFriendsGroup(name)));
  Future<MyGroups> mine() async => ok<MyGroups>(await h.repository.myGroups());
  Future<FriendGroup> now(String id) async => (await mine()).byId(id)!;

  Map<String, Future<Result<Object?>> Function()> forRunner(
    String groupId,
    String memberId,
  ) => {
    'renameGroup': () => manage.renameGroup(groupId, 'Two'),
    'setInactiveMonths': () => manage.setInactiveMonths(groupId, 3),
    'setNextMember': () => manage.setNextMember(groupId, memberId),
    'turnOffInvite': () => manage.turnOffInvite(groupId),
    'removeMember': () => manage.removeMember(groupId, memberId),
    'markTookOverSeen': () => manage.markTookOverSeen(groupId),
  };
  Map<String, Future<Result<Object?>> Function()> everything(
    String groupId,
    String memberId,
  ) => {
    ...forRunner(groupId, memberId),
    'reportMember': () =>
        manage.reportMember(memberId, GroupReportReason.other),
    'reportGroup': () => manage.reportGroup(groupId, GroupReportReason.other),
    'markLeftSeen': () => manage.markLeftSeen(groupId),
    'leaveGroup': () => manage.leaveGroup(groupId),
  };

  group('GroupsManageRepository contract', () {
    test('with no member, and without consent, nothing is sent', () async {
      for (final MapEntry(key: name, value: call) in everything(
        'a',
        'b',
      ).entries) {
        expect(
          await call(),
          failsWith<GroupsNotAMemberFailure>(),
          reason: name,
        );
      }
      expect(h.requests, 0);
      await member();
      final crew = await started();
      final sam = h.friendJoins(crew.id, 'Sam');
      final before = h.requests;
      h.consentGiven = false;
      for (final MapEntry(key: name, value: call) in everything(
        crew.id,
        sam,
      ).entries) {
        expect(
          await call(),
          failsWith<GroupsConsentNotGivenFailure>(),
          reason: name,
        );
      }
      expect(h.requests, before);
    });

    test('renaming a group: trimmed, and everyone sees it; a name the server '
        "won't take changes nothing", () async {
      await member();
      final crew = await started();
      expect(ok(await manage.renameGroup(crew.id, ' Hikers ')).name, 'Hikers');
      for (final name in ['', '  ', 'a' * (groupNameMaxLength + 1)]) {
        expect(
          await manage.renameGroup(crew.id, name),
          failsWith<GroupsInvalidGroupNameFailure>(),
        );
      }
      expect((await now(crew.id)).name, 'Hikers');
    });

    test("only whoever runs a group changes it; it's unchanged for anyone "
        'else', () async {
      await member();
      final hikers = await joined();
      final sam = hikers.members.first.id;
      for (final MapEntry(key: name, value: call) in forRunner(
        hikers.id,
        sam,
      ).entries) {
        expect(await call(), failsWith<GroupsNotRunnerFailure>(), reason: name);
      }
      expect(await now(hikers.id), hikers);
    });

    test("a group they aren't in", () async {
      final me = await member();
      final hikers = await joined();
      h.goes(hikers.id, me);
      for (final MapEntry(key: name, value: call) in {
        ...forRunner(hikers.id, me),
        'reportGroup': () =>
            manage.reportGroup(hikers.id, GroupReportReason.other),
      }.entries) {
        expect(
          await call(),
          failsWith<GroupsNotInGroupFailure>(),
          reason: name,
        );
      }
    });

    test('a shorter time away asks first, with how many, and changes nothing '
        'until confirmed with that number', () async {
      await member();
      final crew = await started();
      h
        ..friendJoins(crew.id, 'Sam')
        ..friendJoins(crew.id, 'Alex')
        ..setAway(crew.id, months: 1, people: 1);
      expect(
        await manage.setInactiveMonths(crew.id, 1),
        isA<Err<FriendGroup>>().having(
          (e) => e.failure,
          'failure',
          const GroupsConfirmInactivityFailure(wouldLeave: 1),
        ),
      );
      expect((await now(crew.id)).inactiveMonths, 2);
      // More people by the time they answer: asked again.
      h.setAway(crew.id, months: 1, people: 2);
      expect(
        await manage.setInactiveMonths(crew.id, 1, confirmedLeaving: 1),
        isA<Err<FriendGroup>>().having(
          (e) => e.failure,
          'failure',
          const GroupsConfirmInactivityFailure(wouldLeave: 2),
        ),
      );
      final changed = ok(
        await manage.setInactiveMonths(crew.id, 1, confirmedLeaving: 2),
      );
      expect(changed.inactiveMonths, 1);
      // Nobody is taken out by the change itself.
      expect(changed.members, hasLength(3));
      expect(ok(await manage.setInactiveMonths(crew.id, 3)).inactiveMonths, 3);
    });

    test('who takes over: picked, unpicked, and only someone in it', () async {
      await member();
      final crew = await started();
      final sam = h.friendJoins(crew.id, 'Sam');
      expect(
        ok(await manage.setNextMember(crew.id, sam)).running?.nextMemberId,
        sam,
      );
      expect(
        ok(await manage.setNextMember(crew.id, null)).running?.nextMemberId,
        isNull,
      );
      h.goes(crew.id, sam);
      expect(
        await manage.setNextMember(crew.id, sam),
        failsWith<GroupsMemberGoneFailure>(),
      );
    });

    test("turning off the code: it stops working and this iPhone's copy "
        "goes; another group's stays", () async {
      await member();
      final one = await started('One');
      final two = await started('Two');
      final code = ok(await h.repository.invite(one.id)).code;
      final other = ok(await h.repository.invite(two.id));
      expect(h.keptCodes, {one.id, two.id});
      ok(await manage.turnOffInvite(one.id));
      expect(h.keptCodes, {two.id});
      expect((await now(one.id)).running?.inviteExpiresAt, isNull);
      expect(
        await h.repository.joinGroup(code),
        failsWith<GroupsInviteInvalidFailure>(),
      );
      expect(ok(await h.repository.invite(two.id)), other);
      ok(await manage.turnOffInvite(one.id));
    });

    test('removing someone turns the code off and forgets it; someone who '
        'has gone already is said', () async {
      await member();
      final crew = await started();
      final sam = h.friendJoins(crew.id, 'Sam');
      ok(await h.repository.invite(crew.id));
      ok(await manage.removeMember(crew.id, sam));
      final after = await now(crew.id);
      expect(after.members.map((m) => m.name), ['Maya']);
      expect(after.running?.inviteExpiresAt, isNull);
      expect(h.keptCodes, isEmpty);
      expect(
        await manage.removeMember(crew.id, sam),
        failsWith<GroupsMemberGoneFailure>(),
      );
    });

    test('leaving: out of it, the code forgotten, and again is fine; the last '
        'one out deletes it', () async {
      await member();
      final crew = await started();
      ok(await h.repository.invite(crew.id));
      ok(await manage.leaveGroup(crew.id));
      expect(h.keptCodes, isEmpty);
      expect(h.groupNames, isEmpty);
      expect((await mine()).groups, isEmpty);
      ok(await manage.leaveGroup(crew.id));
    });

    test('leaving one they run hands it on', () async {
      await member();
      final crew = await started();
      h.friendJoins(crew.id, 'Sam');
      ok(await manage.leaveGroup(crew.id));
      expect(h.groupNames, ['Crew']);
    });

    test('taking over: said once, with no code and no choice made', () async {
      await member();
      final hikers = await joined();
      expect(hikers.running, isNull);
      h.goes(hikers.id, hikers.members.first.id);
      final mineNow = await now(hikers.id);
      expect(mineNow.youRunIt, isTrue);
      expect(mineNow.running, const GroupRunning(tookOver: true));
      ok(await manage.markTookOverSeen(hikers.id));
      expect((await now(hikers.id)).running?.tookOver, isFalse);
    });

    test('taken out for being away: which group and why, until seen', () async {
      final me = await member();
      final hikers = await joined();
      expect((await mine()).leftGroups, isEmpty);
      h.takeOutForBeingAway(hikers.id, me);
      final after = await mine();
      expect(after.groups, isEmpty);
      expect(after.leftGroups, [
        LeftGroup(id: hikers.id, name: 'Hikers', inactiveMonths: 2),
      ]);
      ok(await manage.markLeftSeen(hikers.id));
      expect((await mine()).leftGroups, isEmpty);
    });

    test("their name and a group's, changed after a report, until they "
        'choose another', () async {
      final me = await member();
      final crew = await started();
      h
        ..resetName(me)
        ..resetGroupName(crew.id);
      var mineNow = await mine();
      expect(mineNow.nameReset, isTrue);
      expect(mineNow.myName, 'Friend');
      expect(mineNow.groups.single.name, 'Group');
      expect(mineNow.groups.single.running?.nameReset, isTrue);
      ok(await h.members.renameMember('Mina'));
      ok(await manage.renameGroup(crew.id, 'Hikers'));
      mineNow = await mine();
      expect(mineNow.nameReset, isFalse);
      expect(mineNow.myName, 'Mina');
      expect(mineNow.groups.single.running?.nameReset, isFalse);
    });

    test('one name in every group', () async {
      await member();
      await started();
      await joined();
      ok(await h.members.renameMember('Mina'));
      for (final group in (await mine()).groups) {
        final names = group.members.map((m) => m.name);
        expect(names, contains('Mina'));
        expect(names, isNot(contains('Maya')));
      }
    });

    test('reports: a member and a group, each reason, and the same one twice '
        'counts once', () async {
      final me = await member();
      final hikers = await joined();
      final sam = hikers.members.first.id;
      for (final reason in GroupReportReason.values) {
        ok(await manage.reportMember(sam, reason));
        ok(await manage.reportGroup(hikers.id, reason));
      }
      expect(h.reportCount, 8);
      ok(await manage.reportMember(sam, GroupReportReason.other));
      expect(h.reportCount, 8);
      expect(
        await manage.reportMember(me, GroupReportReason.other),
        failsWith<GroupsMemberGoneFailure>(),
      );
      h.goes(hikers.id, sam);
      expect(
        await manage.reportMember(sam, GroupReportReason.offensiveName),
        failsWith<GroupsMemberGoneFailure>(),
      );
    });

    test('losing a group any way forgets its code at the next look, and '
        'only its', () async {
      final me = await member();
      final one = await started('One');
      final two = await started('Two');
      h.friendJoins(one.id, 'Sam');
      ok(await h.repository.invite(one.id));
      final kept = ok(await h.repository.invite(two.id));
      h.goes(one.id, me);
      await mine();
      expect(h.keptCodes, {two.id});
      expect(ok(await h.repository.invite(two.id)), kept);
      // Offline says nothing about the code.
      h.offline = true;
      expect(await h.repository.myGroups(), failsWith<GroupsOfflineFailure>());
      expect(h.keptCodes, {two.id});
      h
        ..offline = false
        ..forget(me);
      expect(
        await h.repository.myGroups(),
        failsWith<GroupsNotAMemberFailure>(),
      );
      expect(h.keptCodes, isEmpty);
    });

    for (final (name, turn, expected)
        in <(String, void Function(GroupsManageHarness h, String me), Matcher)>[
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
        final crew = await started();
        final sam = h.friendJoins(crew.id, 'Sam');
        turn(h, me);
        for (final MapEntry(key: call, value: send) in everything(
          crew.id,
          sam,
        ).entries) {
          expect(await send(), expected, reason: call);
        }
      });
    }
  });
}
