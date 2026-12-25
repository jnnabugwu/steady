import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:failures/failures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:groups_data/groups_data.dart';
import 'package:groups_data/testing/groups_member_repository_contract.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_domain/testing.dart';
import 'package:http/http.dart' as http;
import 'package:steady_proxy/steady_proxy.dart';
import 'package:steady_proxy/testing.dart';

import 'helpers/fake_groups_server.dart';

final _config = SteadyProxyConfig(
  baseUrl: Uri.parse('https://proxy.example.com'),
);

class _Hosted implements GroupsMemberHarness {
  _Hosted({
    SteadyProxyConfig? config,
    FakeAppAttest? attest,
    Duration timeout = const Duration(seconds: 20),
  }) {
    proxy = SteadyProxyClient(
      config: config ?? _config,
      appAttest: attest ?? FakeAppAttest(),
      keyStore: MemoryAppAttestKeyStore('key-1'),
      subscriptionProof: FakeSubscriptionProof(),
      client: server,
    );
    client = GroupsClient(
      proxy: proxy,
      config: config ?? _config,
      consentGiven: () => consent(),
      client: server,
      timeout: timeout,
    );
    repository = HostedGroupsMemberRepository(
      client: client,
      store: store,
      invites: invites,
    );
  }

  final server = FakeGroupsServer();
  final store = MemoryGroupsCredentialsStore();
  final invites = MemoryGroupInviteStore();
  late final SteadyProxyClient proxy;
  late final GroupsClient client;
  bool Function() consent = () => true;

  @override
  late final HostedGroupsMemberRepository repository;
  @override
  bool get consentGiven => consent();
  @override
  set consentGiven(bool given) => consent = () => given;
  @override
  bool get offline => server.offline;
  @override
  set offline(bool offline) => server.offline = offline;
  @override
  bool get turnedOff => server.turnedOff;
  @override
  set turnedOff(bool off) => server.turnedOff = off;
  @override
  Map<String, String> get names => server.names;
  @override
  int get requests => server.groups.length;
  @override
  void ban(String memberId) => server.ban(memberId);
  @override
  void forget(String memberId) => server.forget(memberId);
}

class _InMemory implements GroupsMemberHarness {
  @override
  final InMemoryGroupsMemberRepository repository =
      InMemoryGroupsMemberRepository();
  @override
  bool get consentGiven => repository.consentGiven;
  @override
  set consentGiven(bool given) => repository.consentGiven = given;
  @override
  bool get offline => repository.requestFailure is GroupsOfflineFailure;
  @override
  set offline(bool offline) =>
      repository.requestFailure = offline ? const GroupsOfflineFailure() : null;
  @override
  bool get turnedOff => repository.requestFailure is GroupsTurnedOffFailure;
  @override
  set turnedOff(bool off) =>
      repository.requestFailure = off ? const GroupsTurnedOffFailure() : null;
  @override
  Map<String, String> get names => repository.names;
  @override
  int get requests => repository.requests;
  @override
  void ban(String memberId) => repository.banned.add(memberId);
  @override
  void forget(String memberId) => repository.names.remove(memberId);
}

void main() {
  group('hosted', () => runGroupsMemberRepositoryContractTests(_Hosted.new));
  group(
    'in memory',
    () => runGroupsMemberRepositoryContractTests(_InMemory.new),
  );

  Failure? failureOf(Result<Object?> result) => switch (result) {
    Err(:final failure) => failure,
    Ok() => null,
  };

  group('what a request carries', () {
    test('creating: App Attest and the name, never the '
        'subscription', () async {
      final h = _Hosted();
      await h.repository.createMember('Maya');
      final sent = h.server.groups.single;
      expect(jsonDecode(sent.body), {'name': 'Maya'});
      expect(sent.request.headers[SteadyProxyWire.keyIdHeader], 'key-1');
      expect(
        sent.request.headers.keys,
        isNot(contains(GroupsWire.memberSecretHeader)),
      );
    });

    test('the rest: the ID and secret in headers, never the URL, and no App '
        'Attest', () async {
      final h = _Hosted();
      await h.repository.createMember('Maya');
      final member = h.store.stored!;
      h.server.sent.clear();
      await h.repository.renameMember('Mina');
      await h.repository.deleteMember();
      expect(h.server.sent.map((r) => r.request.method), ['PATCH', 'DELETE']);
      for (final (:request, body: _) in h.server.sent) {
        expect(request.headers[GroupsWire.memberIdHeader], member.memberId);
        expect(request.headers[GroupsWire.memberSecretHeader], member.secret);
        expect(request.headers.keys, isNot(contains('x-steady-attest-key-id')));
        expect(
          '${request.url}',
          'https://proxy.example.com/api/groups/members/me',
        );
        expect(request.followRedirects, isFalse);
      }
      expect(h.server.sent.last.body, isEmpty);
    });
  });

  group('consent', () {
    test('without it, nothing leaves the phone at all, App Attest '
        "included, and the Keychain isn't read", () async {
      final h = _Hosted()..consentGiven = false;
      await h.repository.createMember('Maya');
      await h.repository.renameMember('Maya');
      expect(h.server.sent, isEmpty);
      expect(h.store.reads, 0);
    });

    test('an error reading it is a no', () async {
      final h = _Hosted()..consent = (() => throw StateError('unreadable'));
      expect(
        failureOf(await h.repository.createMember('Maya')),
        isA<GroupsConsentNotGivenFailure>(),
      );
      expect(h.server.sent, isEmpty);
    });

    test('withdrawn while a create waits behind another request: the name '
        'is never sent', () async {
      final h = _Hosted();
      final reply = Completer<void>();
      final coach = h.proxy.send<void>(
        path: '/api/coach/reply',
        call: ProxyCall(),
        body: (_, _) => utf8.encode('{}'),
        onResponse: (_) async {
          await reply.future;
          return const ProxyOutcome.done(null);
        },
      );
      final creating = h.repository.createMember('Maya');
      await pumpEventQueue();
      h.consentGiven = false;
      reply.complete();
      await coach;
      expect(failureOf(await creating), isA<GroupsConsentNotGivenFailure>());
      expect(h.server.groups, isEmpty);
    });
  });

  test('a rename never waits behind a coach reply', () async {
    final h = _Hosted();
    await h.repository.createMember('Maya');
    final reply = Completer<void>();
    final coach = h.proxy.send<void>(
      path: '/api/coach/reply',
      call: ProxyCall(),
      body: (_, _) => utf8.encode('{}'),
      onResponse: (_) async {
        await reply.future;
        return const ProxyOutcome.done(null);
      },
    );
    await pumpEventQueue();
    expect(failureOf(await h.repository.renameMember('Mina')), isNull);
    expect(h.names.values, ['Mina']);
    reply.complete();
    await coach;
  });

  group('the Keychain', () {
    const failure = GroupsStorageFailure('locked');

    test("one that can't be read makes no second member", () async {
      final h = _Hosted()..store.readFailure = failure;
      expect(failureOf(await h.repository.createMember('Maya')), failure);
      expect(failureOf(await h.repository.deleteMember()), failure);
      expect(h.server.sent, isEmpty);
    });

    test("one that can't save takes the new member back off the "
        'server', () async {
      final h = _Hosted()..store.writeFailure = failure;
      expect(failureOf(await h.repository.createMember('Maya')), failure);
      expect(h.server.groups.map((r) => r.request.method), ['POST', 'DELETE']);
      expect(h.names, isEmpty);
    });

    test("one that can't forget says so, and trying again finishes", () async {
      final h = _Hosted();
      await h.repository.createMember('Maya');
      h.store.writeFailure = failure;
      expect(failureOf(await h.repository.deleteMember()), failure);
      h.store.writeFailure = null;
      expect(failureOf(await h.repository.deleteMember()), isNull);
      expect(h.store.stored, isNull);
    });
  });

  group('the invite codes', () {
    final invite = GroupInvite(
      groupId: 'group',
      code: 'K7QM4XRD',
      expiresAt: DateTime.utc(2027),
    );

    test('deleting the member forgets them; a delete that fails keeps '
        'them', () async {
      final h = _Hosted()..invites.kept = [invite];
      await h.repository.createMember('Maya');
      h.offline = true;
      await h.repository.deleteMember();
      expect(h.invites.kept, [invite]);
      h.offline = false;
      expect(failureOf(await h.repository.deleteMember()), isNull);
      expect(h.invites.kept, isEmpty);
      expect(h.store.stored, isNull);
    });

    test("ones that can't be forgotten keep the member too, so the delete "
        'can be tried again', () async {
      final h = _Hosted()..invites.kept = [invite];
      await h.repository.createMember('Maya');
      const failure = GroupsStorageFailure('locked');
      h.invites.writeFailure = failure;
      expect(failureOf(await h.repository.deleteMember()), failure);
      expect(h.store.stored, isNotNull);
      h.invites.writeFailure = null;
      expect(failureOf(await h.repository.deleteMember()), isNull);
      expect(h.invites.kept, isEmpty);
      expect(h.store.stored, isNull);
    });
  });

  group('failures', () {
    Future<Failure?> failureFor(
      FutureOr<http.StreamedResponse> Function() answer, {
      Duration timeout = const Duration(seconds: 20),
    }) async {
      final h = _Hosted(timeout: timeout);
      await h.repository.createMember('Maya');
      h.server.next = answer;
      return failureOf(await h.repository.renameMember('Mina'));
    }

    for (final (status, code, more, expected) in [
      (404, 'invite_invalid', null, const GroupsInviteInvalidFailure()),
      (409, 'group_full', null, const GroupsGroupFullFailure()),
      (
        409,
        'group_limit',
        {'groupLimit': 3},
        const GroupsLimitFailure(groupLimit: 3),
      ),
      (404, 'group_not_found', null, const GroupsNotInGroupFailure()),
      (404, 'member_not_in_group', null, const GroupsMemberGoneFailure()),
      (403, 'not_group_owner', null, const GroupsNotRunnerFailure()),
      (401, 'member_auth_failed', null, const GroupsNotAMemberFailure()),
      (503, 'groups_disabled', null, const GroupsTurnedOffFailure()),
      (422, 'invalid_name', null, const GroupsInvalidNameFailure()),
      (
        429,
        'rate_limited',
        {'retryAfter': 90, 'scope': 'member'},
        const GroupsRateLimitedFailure(retryAfter: Duration(seconds: 90)),
      ),
      (500, 'server_error', null, const GroupsServerFailure()),
      (400, 'bad_request', null, const GroupsServerFailure()),
      (418, 'from_the_future', null, const GroupsServerFailure()),
    ]) {
      test('$code is ${expected.runtimeType}', () async {
        final failure = await failureFor(
          () => FakeGroupsServer.error(status, code, more ?? const {}),
        );
        expect(failure, expected);
        expect(failure.runtimeType, expected.runtimeType);
      });
    }

    test("an answer that isn't the server's: a 429 waits, the rest is a "
        'server failure', () async {
      expect(
        await failureFor(() => FakeGroupsServer.answer(429)),
        isA<GroupsRateLimitedFailure>(),
      );
      for (final status in [302, 502]) {
        expect(
          await failureFor(() => FakeGroupsServer.answer(status)),
          isA<GroupsServerFailure>(),
        );
      }
    });

    test('no answer in time, or a dropped connection, is offline', () async {
      expect(
        await failureFor(
          () => Completer<http.StreamedResponse>().future,
          timeout: const Duration(milliseconds: 20),
        ),
        isA<GroupsOfflineFailure>(),
      );
      expect(
        await failureFor(() => throw const SocketException('reset')),
        isA<GroupsOfflineFailure>(),
      );
    });

    test('a new member without a usable ID and secret is a server failure, '
        'and nothing is stored', () async {
      for (final json in <Object?>[
        null,
        {'memberId': 'x', 'secret': 'y'},
        {'memberId': 7},
      ]) {
        final h = _Hosted();
        h.server.next = () => FakeGroupsServer.answer(201, json);
        expect(
          failureOf(await h.repository.createMember('Maya')),
          isA<GroupsServerFailure>(),
        );
        expect(h.store.stored, isNull);
      }
    });

    test('a rejected attestation is renewed once', () async {
      final h = _Hosted();
      h.server.next = () => FakeGroupsServer.error(401, 'attestation_failed');
      expect(failureOf(await h.repository.createMember('Maya')), isNull);
      expect(h.names.values, ['Maya']);
    });

    test('a build with no server is turned off; an iPhone without App '
        "Attest can't make a member", () async {
      final off = _Hosted(config: const SteadyProxyConfig());
      expect(
        failureOf(await off.repository.createMember('Maya')),
        isA<GroupsTurnedOffFailure>(),
      );
      final unverified = _Hosted(attest: FakeAppAttest()..supported = false);
      expect(
        failureOf(await unverified.repository.createMember('Maya')),
        isA<GroupsDeviceNotVerifiedFailure>(),
      );
      expect(unverified.server.groups, isEmpty);
    });
  });
}
