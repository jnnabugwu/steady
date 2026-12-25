import 'dart:convert';

import 'package:failures/failures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:groups_data/groups_data.dart';
import 'package:groups_data/testing/groups_repository_contract.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_domain/testing.dart';
import 'package:steady_proxy/steady_proxy.dart';
import 'package:steady_proxy/testing.dart';

import 'helpers/fake_groups_server.dart';

class _Hosted implements GroupsHarness {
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
      now: () => DateTime(2026, 12, 4, 23, 59),
    );
  }

  final server = FakeGroupsServer();
  final store = MemoryGroupsCredentialsStore();
  final invites = MemoryGroupInviteStore();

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
  String addFriendsGroup(String name, {List<String> people = const ['Sam']}) =>
      server.addFriendsGroup(name, people);
  @override
  void endInvite(String groupId) => server.byId(groupId).code = null;
  @override
  void takeOut(String groupId, String memberId) =>
      server.byId(groupId).members.remove(memberId);
  @override
  void loseNextStart() => server.loseNextStart = true;
  @override
  void forgetKeptCodes() => invites.kept = [];
  @override
  void ban(String memberId) => server.ban(memberId);
  @override
  void forget(String memberId) => server.forget(memberId);
}

class _InMemory implements GroupsHarness {
  @override
  final InMemoryGroupsMemberRepository members =
      InMemoryGroupsMemberRepository();
  @override
  late final InMemoryGroupsRepository repository = InMemoryGroupsRepository(
    members,
  );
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
  String addFriendsGroup(String name, {List<String> people = const ['Sam']}) =>
      repository.addFriendsGroup(name, people: people);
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
  group('hosted', () => runGroupsRepositoryContractTests(_Hosted.new));
  group('in memory', () => runGroupsRepositoryContractTests(_InMemory.new));

  test('starting and joining send the date where the person is', () async {
    final h = _Hosted();
    await h.members.createMember('Maya');
    final code = h.addFriendsGroup('Hikers');
    await h.repository.startGroup('Crew');
    await h.repository.joinGroup(code);
    expect(
      [
        for (final r in h.server.groups)
          if (r.body.contains('today')) (jsonDecode(r.body) as Map)['today'],
      ],
      ['2026-12-04', '2026-12-04'],
    );
  });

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

  test('IDs and codes go in the body, never the URL', () async {
    final (h, crew) = await withGroup();
    final code = h.addFriendsGroup('Hikers');
    h.server.sent.clear();
    await h.repository.myGroups();
    await h.repository.joinGroup(
      '${code.substring(0, 4)}-${code.substring(4)}',
    );
    await h.repository.makeInvite(crew.id);
    expect(
      [
        for (final (:request, :body) in h.server.sent)
          (
            request.method,
            '${request.url}',
            body.isEmpty ? null : jsonDecode(body),
          ),
      ].toString(),
      [
        ('GET', 'https://proxy.example.com/api/groups', null),
        (
          'POST',
          'https://proxy.example.com/api/groups/join',
          {'code': code, 'today': '2026-12-04'},
        ),
        (
          'POST',
          'https://proxy.example.com/api/groups/invite',
          {'groupId': crew.id, 'on': true},
        ),
      ].toString(),
    );
    for (final (:request, body: _) in h.server.sent) {
      expect(
        request.headers[GroupsWire.memberSecretHeader],
        h.store.stored!.secret,
      );
    }
  });

  test("without consent the Keychain isn't read to start, join or "
      'invite', () async {
    final (h, crew) = await withGroup();
    h.consentGiven = false;
    final reads = h.store.reads;
    await h.repository.startGroup('Two');
    await h.repository.joinGroup('K7QM4XRD');
    await h.repository.invite(crew.id);
    await h.repository.makeInvite(crew.id);
    expect(h.store.reads, reads);
  });

  group('the Keychain', () {
    const failure = GroupsStorageFailure('locked');

    test("a member that can't be read is a failure, never 'no "
        "groups'", () async {
      final (h, _) = await withGroup();
      h.store.readFailure = failure;
      expect(failureOf(await h.repository.myGroups()), failure);
      expect(failureOf(await h.repository.startGroup('Two')), failure);
    });

    test("codes that can't be read replace nothing", () async {
      final (h, crew) = await withGroup();
      final first = ok(await h.repository.invite(crew.id));
      h.invites.readFailure = failure;
      expect(failureOf(await h.repository.invite(crew.id)), failure);
      h.invites.readFailure = null;
      expect(ok(await h.repository.invite(crew.id)), first);
    });

    test("a new code that can't be kept is still shown; the next look "
        'asks first', () async {
      final (h, crew) = await withGroup();
      h.invites.writeFailure = failure;
      expect(ok(await h.repository.invite(crew.id)).groupId, crew.id);
      expect(
        failureOf(await h.repository.invite(crew.id)),
        isA<GroupsInviteElsewhereFailure>(),
      );
    });

    test('a kept code the server has since replaced is never shown', () async {
      final (h, crew) = await withGroup();
      await h.repository.invite(crew.id);
      h.server.byId(crew.id).expiresAt = DateTime.now()
          .toUtc()
          .add(const Duration(days: 7, hours: 3))
          .toIso8601String();
      expect(
        failureOf(await h.repository.invite(crew.id)),
        isA<GroupsInviteElsewhereFailure>(),
      );
    });

    test("codes for groups they've left are forgotten with the next "
        'new one', () async {
      final (h, crew) = await withGroup();
      final two = ok(await h.repository.startGroup('Two'));
      await h.repository.invite(two.id);
      h.server.byId(two.id).members.clear();
      await h.repository.invite(crew.id);
      expect(h.invites.kept.map((i) => i.groupId), [crew.id]);
    });
  });

  group("an answer the app can't read is a server failure", () {
    final member = {'memberId': 'm', 'name': 'Maya', 'runsGroup': true};
    Map<String, Object?> crew([Map<String, Object?> more = const {}]) => {
      'groupId': 'g',
      'name': 'Crew',
      'youRunIt': true,
      'inactiveMonths': 2,
      'members': [member],
      'running': {'inviteExpiresAt': null},
      ...more,
    };

    test('a list', () async {
      final (h, _) = await withGroup();
      for (final json in <Object?>[
        null,
        {'groups': <Object?>[]},
        {'groupLimit': '3', 'groups': <Object?>[]},
        for (final broken in [
          {'name': 7},
          {
            'members': [
              {'memberId': 'm'},
            ],
          },
          // Whoever runs it couldn't invite, or would turn a code off.
          {'running': null},
          {
            'running': {'inviteExpiresAt': 'soon'},
          },
        ])
          {
            'groupLimit': 3,
            'groups': [crew(broken)],
          },
      ]) {
        h.server.next = () => FakeGroupsServer.answer(200, json);
        expect(
          failureOf(await h.repository.myGroups()),
          isA<GroupsServerFailure>(),
          reason: '$json',
        );
      }
      h.server.next = () => FakeGroupsServer.answer(200, {
        'groupLimit': 3,
        'groups': [crew()],
      });
      expect(ok(await h.repository.myGroups()).groups.single.name, 'Crew');
    });

    test('a start, and an invite', () async {
      final (h, group) = await withGroup();
      h.server.next = () => FakeGroupsServer.answer(201, {'group': 'Two'});
      expect(
        failureOf(await h.repository.startGroup('Two')),
        isA<GroupsServerFailure>(),
      );
      for (final json in [
        {'code': 'K7QM4XRD'},
        {'code': '', 'expiresAt': '2027-01-01T00:00:00.000Z'},
        {'code': 'K7QM4XRD', 'expiresAt': 'soon'},
      ]) {
        h.server.next = () => FakeGroupsServer.answer(201, json);
        expect(
          failureOf(await h.repository.makeInvite(group.id)),
          isA<GroupsServerFailure>(),
        );
      }
      expect(h.invites.kept, isEmpty);
    });
  });
}
