import 'dart:convert';

import 'package:failures/failures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:groups_data/groups_data.dart';
import 'package:groups_data/testing/groups_manage_repository_contract.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_domain/testing.dart';
import 'package:steady_proxy/steady_proxy.dart';
import 'package:steady_proxy/testing.dart';

import 'helpers/fake_groups_manage_server.dart';
import 'helpers/fake_groups_server.dart';

class _Hosted implements GroupsManageHarness {
  _Hosted() {
    final config = SteadyProxyConfig(
      baseUrl: Uri.parse('https://proxy.example.com'),
    );
    final client = GroupsClient(
      proxy: SteadyProxyClient(
        config: config,
        appAttest: FakeAppAttest(),
        keyStore: MemoryAppAttestKeyStore('key-1'),
        client: server,
      ),
      config: config,
      consentGiven: () => consentGiven,
      client: server,
    );
    members = HostedGroupsMemberRepository(
      client: client,
      store: store,
      invites: invites,
    );
    repository = HostedGroupsRepository(
      client: client,
      store: store,
      invites: invites,
    );
    manage = HostedGroupsManageRepository(
      client: client,
      store: store,
      invites: invites,
    );
  }

  final server = FakeGroupsManageServer();
  final store = MemoryGroupsCredentialsStore();
  final invites = MemoryGroupInviteStore();

  @override
  late final HostedGroupsManageRepository manage;
  @override
  late final HostedGroupsRepository repository;
  @override
  late final HostedGroupsMemberRepository members;
  @override
  bool consentGiven = true;
  @override
  bool get offline => server.offline;
  @override
  set offline(bool offline) => server.offline = offline;
  @override
  bool get turnedOff => server.turnedOff;
  @override
  set turnedOff(bool off) => server.turnedOff = off;
  @override
  int get groupLimit => server.groupLimit;
  @override
  set groupLimit(int limit) => server.groupLimit = limit;
  @override
  int get requests => server.groups.length;
  @override
  List<String> get groupNames => [for (final g in server.allGroups) g.name];
  @override
  Set<String> get keptCodes => {for (final i in invites.kept) i.groupId};
  @override
  int get reportCount => server.reports.length;
  @override
  String addFriendsGroup(String name, {List<String> people = const ['Sam']}) =>
      server.addFriendsGroup(name, people);
  @override
  String friendJoins(String groupId, String name) {
    final id = 'friend-$name';
    server.names[id] = name;
    server.byId(groupId).members.add(id);
    return id;
  }

  @override
  void setAway(String groupId, {required int months, required int people}) =>
      server.away[groupId] = {
        months: {for (var i = 0; i < people; i++) '$i'},
      };
  @override
  void takeOutForBeingAway(String groupId, String memberId) =>
      server.takeOutForBeingAway(memberId, server.byId(groupId));
  @override
  void goes(String groupId, String memberId) =>
      server.goes(memberId, server.byId(groupId));
  @override
  void resetName(String memberId) => server.resetName(memberId);
  @override
  void resetGroupName(String groupId) => server.byId(groupId)
    ..name = 'Group'
    ..nameReset = true;
  @override
  void endInvite(String groupId) => server.byId(groupId).code = null;
  @override
  void takeOut(String groupId, String memberId) => goes(groupId, memberId);
  @override
  void loseNextStart() => server.loseNextStart = true;
  @override
  void forgetKeptCodes() => invites.kept = [];
  @override
  void ban(String memberId) => server.ban(memberId);
  @override
  void forget(String memberId) => server.forget(memberId);
}

class _InMemory implements GroupsManageHarness {
  @override
  final InMemoryGroupsMemberRepository members =
      InMemoryGroupsMemberRepository();
  @override
  late final InMemoryGroupsRepository repository = InMemoryGroupsRepository(
    members,
  );
  @override
  late final InMemoryGroupsManageRepository manage =
      InMemoryGroupsManageRepository(repository);
  @override
  bool get consentGiven => members.consentGiven;
  @override
  set consentGiven(bool given) => members.consentGiven = given;
  @override
  bool get offline => members.requestFailure is GroupsOfflineFailure;
  @override
  set offline(bool offline) =>
      members.requestFailure = offline ? const GroupsOfflineFailure() : null;
  @override
  bool get turnedOff => members.requestFailure is GroupsTurnedOffFailure;
  @override
  set turnedOff(bool off) =>
      members.requestFailure = off ? const GroupsTurnedOffFailure() : null;
  @override
  int get groupLimit => repository.groupLimit;
  @override
  set groupLimit(int limit) => repository.groupLimit = limit;
  @override
  int get requests => members.requests;
  @override
  List<String> get groupNames => repository.groupNames;
  @override
  Set<String> get keptCodes => repository.keptCodes;
  @override
  int get reportCount => manage.reports.length;
  @override
  String addFriendsGroup(String name, {List<String> people = const ['Sam']}) =>
      repository.addFriendsGroup(name, people: people);
  @override
  String friendJoins(String groupId, String name) {
    repository.friendJoins(groupId, name);
    return repository.onServer(groupId)!.members.last;
  }

  @override
  void setAway(String groupId, {required int months, required int people}) =>
      repository.onServer(groupId)!.away = {months: people};
  @override
  void takeOutForBeingAway(String groupId, String memberId) =>
      repository.takeOutForBeingAway(groupId, memberId);
  @override
  void goes(String groupId, String memberId) =>
      repository.goes(groupId, memberId);
  @override
  void resetName(String memberId) => repository.resetName(memberId);
  @override
  void resetGroupName(String groupId) => repository.onServer(groupId)!
    ..name = 'Group'
    ..nameReset = true;
  @override
  void endInvite(String groupId) => repository.endInvite(groupId);
  @override
  void takeOut(String groupId, String memberId) =>
      repository.takeOut(groupId, memberId);
  @override
  void loseNextStart() => repository.loseNextStart = true;
  @override
  void forgetKeptCodes() => repository.forgetKeptCodes();
  @override
  void ban(String memberId) => members.banned.add(memberId);
  @override
  void forget(String memberId) => members.names.remove(memberId);
}

void main() {
  group('hosted', () => runGroupsManageRepositoryContractTests(_Hosted.new));
  group(
    'in memory',
    () => runGroupsManageRepositoryContractTests(_InMemory.new),
  );

  Failure? failureOf(Result<Object?> result) => switch (result) {
    Err(:final failure) => failure,
    Ok() => null,
  };
  T ok<T>(Result<T> result) => (result as Ok<T>).value;

  Future<(_Hosted, FriendGroup)> withGroup() async {
    final h = _Hosted();
    await h.members.createMember('Maya');
    return (h, ok(await h.repository.startGroup('Crew')));
  }

  test('what each request sends: IDs in the body, never the URL', () async {
    final (h, crew) = await withGroup();
    final sam = h.friendJoins(crew.id, 'Sam');
    h.server.sent.clear();
    await h.manage.renameGroup(crew.id, 'Two');
    await h.manage.setInactiveMonths(crew.id, 1);
    await h.manage.setInactiveMonths(crew.id, 1, confirmedLeaving: 2);
    await h.manage.setNextMember(crew.id, sam);
    await h.manage.setNextMember(crew.id, null);
    await h.manage.markTookOverSeen(crew.id);
    await h.manage.turnOffInvite(crew.id);
    await h.manage.reportMember(sam, GroupReportReason.impersonation);
    await h.manage.reportGroup(crew.id, GroupReportReason.botheringMe);
    await h.manage.removeMember(crew.id, sam);
    await h.manage.markLeftSeen('left-1');
    await h.manage.leaveGroup(crew.id);
    final id = {'groupId': crew.id};
    expect(h.server.sent.map((r) => r.request.url.query).join(), isEmpty);
    expect(
      [
        for (final (:request, :body) in h.server.sent)
          '${request.method} ${request.url.path} $body',
      ],
      [
        for (final (request, body) in [
          ('PATCH ', {...id, 'name': 'Two'}),
          ('PATCH ', {...id, 'inactiveMonths': 1}),
          ('PATCH ', {...id, 'inactiveMonths': 1, 'confirmedLeaving': 2}),
          ('PATCH ', {...id, 'nextMemberId': sam}),
          ('PATCH ', {...id, 'nextMemberId': null}),
          ('PATCH ', {...id, 'tookOverSeen': true}),
          ('POST /invite', {...id, 'on': false}),
          ('POST /report', {'memberId': sam, 'reason': 'impersonation'}),
          ('POST /report', {...id, 'reason': 'bothering_me'}),
          ('POST /remove', {...id, 'memberId': sam}),
          ('POST /left-seen', {'groupId': 'left-1'}),
          ('POST /leave', id),
        ])
          '${request.replaceFirst(' ', ' /api/groups')} ${jsonEncode(body)}',
      ],
    );
  });

  test("without consent the Keychain isn't read", () async {
    final (h, crew) = await withGroup();
    h.consentGiven = false;
    final reads = h.store.reads;
    await h.manage.leaveGroup(crew.id);
    await h.manage.renameGroup(crew.id, 'Two');
    await h.manage.reportGroup(crew.id, GroupReportReason.other);
    expect(h.store.reads, reads);
  });

  test("a member that can't be read is a failure", () async {
    final (h, crew) = await withGroup();
    h.store.readFailure = const GroupsStorageFailure('locked');
    expect(
      failureOf(await h.manage.leaveGroup(crew.id)),
      const GroupsStorageFailure('locked'),
    );
  });

  test("a code that can't be forgotten doesn't undo turning it off, and is "
      'forgotten at the next look', () async {
    final (h, crew) = await withGroup();
    await h.repository.invite(crew.id);
    h.invites.writeFailure = const GroupsStorageFailure('locked');
    expect(await h.manage.turnOffInvite(crew.id), isA<Ok<Unit>>());
    h.invites.writeFailure = null;
    expect(h.invites.kept, hasLength(1));
    await h.repository.myGroups();
    expect(h.invites.kept, isEmpty);
  });

  test("a code isn't forgotten when turning it off didn't work", () async {
    final (h, crew) = await withGroup();
    final kept = ok(await h.repository.invite(crew.id));
    h.offline = true;
    await h.manage.turnOffInvite(crew.id);
    await h.manage.leaveGroup(crew.id);
    expect(h.invites.kept, [kept]);
  });

  test('a code made while the groups are being read is kept', () async {
    final (h, crew) = await withGroup();
    await h.repository.invite(crew.id);
    // The code has run out; the groups are read, and "Make a new code" is
    // tapped before the answer is.
    h.endInvite(crew.id);
    final read = h.repository.myGroups();
    final made = ok(await h.repository.makeInvite(crew.id));
    await read;
    expect(h.invites.kept, [made]);
  });

  test("a change whose answer isn't a group is a server failure, and so is a "
      'question without a number', () async {
    final (h, crew) = await withGroup();
    h.server.next = () => FakeGroupsServer.answer(200, {'group': 'Two'});
    expect(
      failureOf(await h.manage.renameGroup(crew.id, 'Two')),
      isA<GroupsServerFailure>(),
    );
    h.server.next = () => FakeGroupsServer.error(409, 'confirm_inactivity');
    expect(
      failureOf(await h.manage.setInactiveMonths(crew.id, 1)),
      isA<GroupsServerFailure>(),
    );
  });

  test("a notice that can't be read doesn't cost them their groups", () async {
    final (h, crew) = await withGroup();
    h.server.left[ok(await h.members.memberId())!] = [
      {'groupId': 'g', 'name': 7},
    ];
    final mine = ok(await h.repository.myGroups());
    expect(mine.groups.single.id, crew.id);
    expect(mine.leftGroups, isEmpty);
  });

  // #412, "Done when".
  group('deleting group data', () {
    /// Maya: runs one group, is in another, sent a report, was reported, had
    /// her name changed, and was taken out of a third.
    Future<(_Hosted, String me)> everywhere() async {
      final (h, crew) = await withGroup();
      final me = ok(await h.members.memberId())!;
      h.friendJoins(crew.id, 'Sam');
      await h.repository.invite(crew.id);
      final hikers = ok(
        await h.repository.joinGroup(h.addFriendsGroup('Hikers')),
      );
      await h.manage.reportMember(
        hikers.members.first.id,
        GroupReportReason.offensiveName,
      );
      h.server.reports.add((from: 'friend-Sam', about: me, reason: 'other'));
      final book = ok(
        await h.repository.joinGroup(h.addFriendsGroup('Book club')),
      );
      h
        ..takeOutForBeingAway(book.id, me)
        ..resetName(me);
      h.server.names[me] = 'Maya';
      expect(h.server.dump(), allOf(contains(me), contains('Maya')));
      return (h, me);
    }

    for (final (name, turn) in <(String, void Function(_Hosted h))>[
      ('', (_) {}),
      (', with Groups switched off', (h) => h.turnedOff = true),
      (', with consent withdrawn', (h) => h.consentGiven = false),
    ]) {
      test('the server holds nothing of theirs, and the Keychain neither the '
          'secret nor a code$name', () async {
        final (h, me) = await everywhere();
        turn(h);
        expect(await h.members.deleteMember(), isA<Ok<Unit>>());
        expect(
          h.server.dump(),
          allOf(isNot(contains(me)), isNot(contains('Maya'))),
        );
        expect(h.store.stored, isNull);
        expect(h.invites.kept, isEmpty);
        // The group she ran went on, and the report she sent stays unsigned.
        expect(h.groupNames, ['Crew', 'Hikers', 'Book club']);
        expect(h.server.reports.single.from, isNull);
      });
    }

    test('one that fails keeps everything, and trying again does it; so does '
        'one whose answer got lost', () async {
      final (h, me) = await everywhere();
      final secret = h.store.stored;
      h.offline = true;
      expect(
        failureOf(await h.members.deleteMember()),
        isA<GroupsOfflineFailure>(),
      );
      h.offline = false;
      h.server.next = () => FakeGroupsServer.error(500, 'server_error');
      expect(
        failureOf(await h.members.deleteMember()),
        isA<GroupsServerFailure>(),
      );
      expect(h.store.stored, secret);
      expect(h.invites.kept, isNotEmpty);
      expect(h.server.dump(), contains(me));
      // It happens, but the answer never comes.
      h.server.next = () {
        h.server.forget(me);
        return FakeGroupsServer.error(502, 'server_error');
      };
      await h.members.deleteMember();
      expect(h.store.stored, secret);
      expect(await h.members.deleteMember(), isA<Ok<Unit>>());
      expect(h.store.stored, isNull);
      expect(h.invites.kept, isEmpty);
      expect(h.server.dump(), isNot(contains(me)));
    });
  });
}
