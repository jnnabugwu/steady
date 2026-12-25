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

/// The members, groups and invite endpoints of steady-backend, in memory,
/// written from its README and `src/handlers/groups.ts` (main, 2026-12-24). Our reading of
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

  /// Endpoints a test file adds, answered as the member with that ID.
  final Map<
    (String method, String path),
    http.StreamedResponse Function(String id, http.BaseRequest, String body)
  >
  added = {};

  var _made = 0;

  /// How many groups a person can be in.
  int groupLimit = 3;

  /// The next start happens, but its answer never arrives.
  bool loseNextStart = false;

  /// Every group on the server.
  final List<FakeGroup> allGroups = [];
  var _codes = 0;

  /// The group called [id].
  FakeGroup byId(String id) => allGroups.singleWhere((g) => g.id == id);

  /// Someone else's group, the first of [people] running it. Returns its
  /// code.
  String addFriendsGroup(String name, List<String> people) {
    final group = _newGroup(name);
    for (final person in people) {
      final id = _uuid(++_made);
      names[id] = person;
      group.members.add(id);
    }
    return _newCode(group);
  }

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
    if (added[(request.method, request.url.path)] case final handle?) {
      return asMember(request, (id) => handle(id, request, body));
    }
    return switch ((request.method, request.url.path)) {
      ('POST', GroupsWire.membersPath) => _create(request, body),
      ('PATCH', GroupsWire.mePath) => asMember(
        request,
        (id) => _named(body, (name) {
          names[id] = name;
          renamed(id);
          return answer(204);
        }),
      ),
      ('DELETE', GroupsWire.mePath) => asMember(request, (id) {
        forget(id);
        return answer(204);
      }, evenWhenOff: true),
      ('GET', GroupsWire.groupsPath) => asMember(
        request,
        (id) => answer(200, {
          'groupLimit': groupLimit,
          'groups': [
            for (final g in allGroups)
              if (g.members.contains(id)) view(g, id),
          ],
          ...listMore(id),
        }),
      ),
      ('POST', GroupsWire.groupsPath) => asMember(
        request,
        (id) => _named(body, max: groupNameMaxLength, withToday: true, (name) {
          if (_atLimit(id)) return _limit();
          final group = _newGroup(name)..members.add(id);
          if (loseNextStart) {
            loseNextStart = false;
            throw const SocketException('the answer got lost');
          }
          return answer(201, {'group': view(group, id)});
        }),
      ),
      ('POST', GroupsWire.invitePath) => asMember(
        request,
        (id) => _invite(jsonDecode(body), id),
      ),
      ('POST', GroupsWire.joinPath) => asMember(
        request,
        (id) => _join(jsonDecode(body), id),
      ),
      _ => more(request, body) ?? answer(404),
    };
  }

  /// Another ticket's endpoints, in a subclass of its own. `null` for a path
  /// that isn't one.
  http.StreamedResponse? more(http.BaseRequest request, String body) => null;

  /// What else the list of [id]'s groups says.
  Map<String, Object?> listMore(String id) => const {};

  /// [id] chose a new name.
  void renamed(String id) {}

  /// [id] joined [group].
  void joined(String id, FakeGroup group) {}

  http.StreamedResponse _invite(Object? json, String id) {
    if (json case {'groupId': final String groupId, 'on': final bool on}
        when json.length == 2) {
      final group = allGroups
          .where((g) => g.id == groupId && g.members.contains(id))
          .firstOrNull;
      if (group == null) return error(404, 'group_not_found');
      if (group.runner != id) return error(403, 'not_group_owner');
      if (!on) {
        group.code = null;
        return answer(204);
      }
      return answer(201, {
        'code': _newCode(group),
        'expiresAt': group.expiresAt,
      });
    }
    return error(400, 'bad_request');
  }

  http.StreamedResponse _join(Object? json, String id) {
    if (json case {'code': final String typed, 'today': final String today}
        when json.length == 2 && _isDay(today)) {
      final code = typed.replaceAll(RegExp(r'[\s-]'), '').toUpperCase();
      final group = allGroups.where((g) => g.code == code).firstOrNull;
      if (group == null) return error(404, 'invite_invalid');
      if (!group.members.contains(id)) {
        if (_atLimit(id)) return _limit();
        if (group.members.length >= 8) return error(409, 'group_full');
        group.members.add(id);
        joined(id, group);
      }
      return answer(200, {'group': view(group, id)});
    }
    return error(400, 'bad_request');
  }

  bool _atLimit(String id) =>
      allGroups.where((g) => g.members.contains(id)).length >= groupLimit;

  http.StreamedResponse _limit() =>
      error(409, 'group_limit', {'groupLimit': groupLimit});

  FakeGroup _newGroup(String name) {
    final group = FakeGroup(_uuid(100 + allGroups.length), name);
    allGroups.add(group);
    return group;
  }

  String _newCode(FakeGroup group) {
    // Different every time, from the characters a code can have.
    final code = '${++_codes}'
        .padLeft(8, '0')
        .split('')
        .map((digit) => 'KQMXRDACEF'[int.parse(digit)])
        .join();
    group
      ..code = code
      ..expiresAt = DateTime.now()
          .toUtc()
          .add(Duration(days: 7, minutes: _codes))
          .toIso8601String();
    return code;
  }

  /// [group] as the member [id] sees it.
  Map<String, Object?> view(FakeGroup group, String id) {
    final youRunIt = group.runner == id;
    return {
      'groupId': group.id,
      'name': group.name,
      'youRunIt': youRunIt,
      'inactiveMonths': group.inactiveMonths,
      'members': [
        for (final member in group.members)
          {
            'memberId': member,
            'name': names[member] ?? '',
            'runsGroup': member == group.runner,
          },
      ],
      if (youRunIt)
        'running': {
          'inviteExpiresAt': group.code == null ? null : group.expiresAt,
          'nextMemberId': group.nextMemberId,
          'tookOver': group.tookOver,
          'nameReset': group.nameReset,
        },
    };
  }

  static String _uuid(int n) =>
      '00000000-0000-4000-8000-${'$n'.padLeft(12, '0')}';

  http.StreamedResponse _create(http.BaseRequest request, String body) {
    if (turnedOff) return error(503, 'groups_disabled');
    if (!request.headers.containsKey(SteadyProxyWire.assertionHeader)) {
      return error(401, 'attestation_failed');
    }
    return _named(body, (name) {
      final n = ++_made;
      final id = _uuid(n);
      names[id] = name;
      final secret = '$n'.padLeft(43, 's');
      _secrets[id] = secret;
      return answer(201, {'memberId': id, 'secret': secret});
    });
  }

  /// Runs [handle] for the member the request proves it's from.
  http.StreamedResponse asMember(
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

  // Optional on the server, but the app always sends it.
  static bool _isDay(Object? day) =>
      day is String && RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(day);

  /// `{"name"}` and nothing else, as the server's strict schema has it.
  /// [withToday] for a group's, which comes with the person's date.
  http.StreamedResponse _named(
    String body,
    http.StreamedResponse Function(String name) handle, {
    int max = groupsMemberNameMaxLength,
    bool withToday = false,
  }) {
    final json = jsonDecode(body);
    if (json is! Map ||
        json.length != (withToday ? 2 : 1) ||
        (withToday && !_isDay(json['today'])) ||
        json['name'] is! String) {
      return error(400, 'bad_request');
    }
    final name = (json['name'] as String).trim();
    return name.isEmpty || name.runes.length > max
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

/// A group on [FakeGroupsServer]. The first of [members] runs it until it's
/// handed on.
class FakeGroup {
  FakeGroup(this.id, this.name);

  final String id;
  String name;
  final List<String> members = [];

  String get runner => _runner ?? members.first;
  set runner(String id) => _runner = id;
  String? _runner;
  int inactiveMonths = 2;
  String? nextMemberId;
  bool tookOver = false;
  bool nameReset = false;

  /// The working code, or `null` with none.
  String? code;
  String? expiresAt;
}

/// A [GroupInviteStore] in memory.
class MemoryGroupInviteStore implements GroupInviteStore {
  List<GroupInvite> kept = [];

  /// The failure of every read, or of every write, while set.
  GroupsStorageFailure? readFailure;
  GroupsStorageFailure? writeFailure;

  @override
  ResultFuture<List<GroupInvite>> read() async =>
      readFailure == null ? Ok([...kept]) : Err(readFailure!);

  @override
  ResultFuture<Unit> write(List<GroupInvite> invites) async {
    if (writeFailure case final failure?) return Err(failure);
    kept = [...invites];
    return const Ok(unit);
  }

  @override
  ResultFuture<Unit> clear() async {
    if (writeFailure case final failure?) return Err(failure);
    kept = [];
    return const Ok(unit);
  }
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
