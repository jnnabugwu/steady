import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:failures/failures.dart';
import 'package:groups_data/groups_data.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:http/http.dart' as http;
import 'package:steady_proxy/steady_proxy.dart';

/// One request as it arrived.
typedef SentRequest = ({http.BaseRequest request, String body});

/// The members endpoints of steady-backend, in memory, written from its
/// README and `src/handlers/groups.ts` (main, 2026-12-24). Our reading of
/// the contract, not recorded answers: #409's check on a TestFlight build is
/// what tests it against the real one.
class FakeGroupsServer extends http.BaseClient {
  final List<SentRequest> sent = [];
  final Map<String, String> names = {};
  final Map<String, String> _secrets = {};
  final Set<String> bannedSecrets = {};
  bool offline = false;
  bool turnedOff = false;

  /// The next groups answer, instead of the server's own.
  FutureOr<http.StreamedResponse> Function()? next;

  var _made = 0;

  /// The requests to groups endpoints, without App Attest's.
  List<SentRequest> get groups => [
    for (final r in sent)
      if (r.request.url.path.startsWith('/api/groups')) r,
  ];

  void ban(String id) {
    bannedSecrets.add(_secrets[id]!);
    forget(id);
  }

  void forget(String id) {
    names.remove(id);
    _secrets.remove(id);
  }

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final body = utf8.decode(await request.finalize().toBytes());
    if (offline) throw const SocketException('offline');
    sent.add((request: request, body: body));
    switch (request.url.path) {
      case SteadyProxyWire.challengePath:
        return answer(200, {'challenge': 'challenge'});
      case SteadyProxyWire.registerPath:
        return answer(204);
    }
    if (next case final scripted?) {
      next = null;
      return await scripted();
    }
    return switch ((request.method, request.url.path)) {
      ('POST', GroupsWire.membersPath) => _create(request, body),
      ('PATCH', GroupsWire.mePath) => _asMember(
        request,
        (id) => _named(body, (name) {
          names[id] = name;
          return answer(204);
        }),
      ),
      ('DELETE', GroupsWire.mePath) => _asMember(request, (id) {
        forget(id);
        return answer(204);
      }, evenWhenOff: true),
      _ => answer(404),
    };
  }

  http.StreamedResponse _create(http.BaseRequest request, String body) {
    if (turnedOff) return error(503, 'groups_disabled');
    if (!request.headers.containsKey(SteadyProxyWire.assertionHeader)) {
      return error(401, 'attestation_failed');
    }
    return _named(body, (name) {
      final n = ++_made;
      final id = '00000000-0000-4000-8000-${'$n'.padLeft(12, '0')}';
      names[id] = name;
      final secret = '$n'.padLeft(43, 's');
      _secrets[id] = secret;
      return answer(201, {'memberId': id, 'secret': secret});
    });
  }

  http.StreamedResponse _asMember(
    http.BaseRequest request,
    http.StreamedResponse Function(String id) handle, {
    bool evenWhenOff = false,
  }) {
    if (turnedOff && !evenWhenOff) return error(503, 'groups_disabled');
    final id = request.headers[GroupsWire.memberIdHeader];
    final secret = request.headers[GroupsWire.memberSecretHeader];
    if (id != null && secret != null && _secrets[id] == secret) {
      return handle(id);
    }
    return bannedSecrets.contains(secret)
        ? error(403, 'member_banned', {'appealCode': 'K7QM-2XRD'})
        : error(401, 'member_auth_failed');
  }

  /// `{"name"}` and nothing else, as the server's strict schema has it.
  http.StreamedResponse _named(
    String body,
    http.StreamedResponse Function(String name) handle,
  ) {
    final json = jsonDecode(body);
    if (json is! Map || json.length != 1 || json['name'] is! String) {
      return error(400, 'bad_request');
    }
    final name = (json['name'] as String).trim();
    return name.isEmpty || name.runes.length > groupsMemberNameMaxLength
        ? error(422, 'invalid_name')
        : handle(name);
  }

  static http.StreamedResponse answer(
    int status, [
    Object? json,
    Map<String, String> headers = const {},
  ]) => http.StreamedResponse(
    Stream.value(json == null ? const [] : utf8.encode(jsonEncode(json))),
    status,
    headers: headers,
  );

  static http.StreamedResponse error(
    int status,
    String code, [
    Map<String, Object?> more = const {},
  ]) => answer(status, {
    'error': {'code': code, ...more},
  });
}

/// A [GroupsCredentialsStore] in memory.
class MemoryGroupsCredentialsStore implements GroupsCredentialsStore {
  GroupsCredentials? stored;

  /// The failure of every read, or of every write, while set.
  GroupsStorageFailure? readFailure;
  GroupsStorageFailure? writeFailure;

  /// How many times it was read.
  int reads = 0;

  @override
  ResultFuture<GroupsCredentials?> read() async {
    reads++;
    return readFailure == null ? Ok(stored) : Err(readFailure!);
  }

  @override
  ResultFuture<Unit> write(GroupsCredentials credentials) async {
    if (writeFailure case final failure?) return Err(failure);
    stored = credentials;
    return const Ok(unit);
  }

  @override
  ResultFuture<Unit> clear() async {
    if (writeFailure case final failure?) return Err(failure);
    stored = null;
    return const Ok(unit);
  }
}

/// A subscription proof, to check it's never sent with a name.
class FakeSubscriptionProof implements ProxySubscriptionProof {
  @override
  Future<String?> signedTransaction() async => 'signed-transaction';
}
