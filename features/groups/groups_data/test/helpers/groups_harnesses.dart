import 'package:groups_data/groups_data.dart';
import 'package:groups_data/testing/groups_repository_contract.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_domain/testing.dart';
import 'package:steady_proxy/steady_proxy.dart';
import 'package:steady_proxy/testing.dart';

import 'fake_groups_server.dart';

/// The hosted repositories over [FakeGroupsServer].
class HostedGroupsHarness implements GroupsHarness {
  HostedGroupsHarness() {
    final config = SteadyProxyConfig(
      baseUrl: Uri.parse('https://proxy.example.com'),
    );
    client = GroupsClient(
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

  late final GroupsClient client;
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

/// The in-memory repositories.
class InMemoryGroupsHarness implements GroupsHarness {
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
