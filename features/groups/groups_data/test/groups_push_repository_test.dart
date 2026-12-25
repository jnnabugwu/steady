import 'package:failures/failures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:groups_data/groups_data.dart';
import 'package:groups_data/testing/groups_push_repository_contract.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_domain/testing.dart';
import 'package:steady_proxy/steady_proxy.dart';
import 'package:steady_proxy/testing.dart';

import 'helpers/fake_groups_server.dart';
import 'helpers/fake_push_endpoint.dart';

class _Hosted implements GroupsPushHarness {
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
      consentGiven: () => _consent,
      client: server,
    );
    members = HostedGroupsMemberRepository(
      client: client,
      store: store,
      invites: MemoryGroupInviteStore(),
    );
    repository = HostedGroupsPushRepository(client: client, store: store);
    push = FakePushEndpoint(server);
  }

  final server = FakeGroupsServer();
  late final FakePushEndpoint push;
  final store = MemoryGroupsCredentialsStore();
  bool _consent = true;

  @override
  late final HostedGroupsPushRepository repository;
  @override
  late final HostedGroupsMemberRepository members;
  @override
  void setConsent({required bool given}) => _consent = given;
  @override
  void setOffline({required bool offline}) => server.offline = offline;
  @override
  void setTurnedOff({required bool off}) => server.turnedOff = off;
  @override
  Future<void> joinAGroup() async {
    server
      ..addFriendsGroup('Crew', ['Sam'])
      ..allGroups.single.members.add(store.stored!.memberId);
  }

  @override
  Future<void> leaveEveryGroup() async {
    for (final group in server.allGroups) {
      group.members.remove(store.stored!.memberId);
    }
  }

  @override
  Future<void> ban() async => server.ban(store.stored!.memberId);
  @override
  List<WaveDevice> get devices => push.devices;
  @override
  int get pushRequests => push.bodies.length;
}

class _InMemory implements GroupsPushHarness {
  final groups = InMemoryGroupsRepository(InMemoryGroupsMemberRepository());

  @override
  late final InMemoryGroupsPushRepository repository =
      InMemoryGroupsPushRepository(groups);
  @override
  InMemoryGroupsMemberRepository get members => groups.members;
  @override
  void setConsent({required bool given}) => members.consentGiven = given;
  @override
  void setOffline({required bool offline}) =>
      members.requestFailure = offline ? const GroupsOfflineFailure() : null;
  @override
  void setTurnedOff({required bool off}) =>
      members.requestFailure = off ? const GroupsTurnedOffFailure() : null;
  @override
  Future<void> joinAGroup() => groups.joinGroup(groups.addFriendsGroup('Crew'));
  @override
  Future<void> leaveEveryGroup() async => groups.takeOut(
    'group-1',
    (await members.memberId() as Ok<String?>).value!,
  );
  @override
  Future<void> ban() async => members.banned.addAll(members.names.keys);
  @override
  List<WaveDevice> get devices => repository.devices;
  @override
  int get pushRequests => repository.calls.length;
}

void main() {
  group('hosted, over a stand-in server', () {
    late _Hosted h;
    runGroupsPushRepositoryContract(() => h = _Hosted());

    test('the bodies, with nothing private in the URL', () async {
      await h.repository.turnOn(waveDevice);
      await h.repository.turnOff('a1b2c3');
      expect(h.push.bodies, [
        {
          'on': true,
          'token': 'a1b2c3',
          'environment': 'production',
          'timeZone': 'America/Chicago',
        },
        {'on': false, 'token': 'a1b2c3'},
      ]);
      expect(
        h.server.groups.last.request.url.toString(),
        'https://proxy.example.com/api/groups/push',
      );
    });

    test('a server without the endpoint yet, or broken, is not "in no '
        'group", and no failure quotes the token', () async {
      for (final answer in [
        () => FakeGroupsServer.answer(404),
        () => FakeGroupsServer.error(500, 'server_error'),
      ]) {
        for (final send in [
          () => h.repository.turnOn(waveDevice),
          () => h.repository.turnOff('a1b2c3'),
        ]) {
          h.server.next = answer;
          final failure = (await send() as Err<Unit>).failure;
          expect(failure, isA<GroupsServerFailure>());
          expect('$failure ${failure.cause}', isNot(contains('a1b2c3')));
        }
      }
    });

    test('without consent not even the Keychain is read', () async {
      h.setConsent(given: false);
      final reads = h.store.reads;
      await h.repository.turnOn(waveDevice);
      expect(h.store.reads, reads);
    });

    test('a Keychain that fails is not "done"', () async {
      h.store.readFailure = const GroupsStorageFailure('no');
      expect(await h.repository.turnOff('a1b2c3'), isA<Err<Unit>>());
    });
  });

  group('in memory', () => runGroupsPushRepositoryContract(_InMemory.new));
}
