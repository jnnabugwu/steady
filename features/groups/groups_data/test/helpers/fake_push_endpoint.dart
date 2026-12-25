import 'dart:convert';

import 'package:groups_domain/groups_domain.dart';
import 'package:http/http.dart' as http;

import 'fake_groups_server.dart';

/// `POST /api/groups/push`, added to a [FakeGroupsServer]. Written from
/// steady-backend's README ("Wave notifications", PR #44): our reading of the
/// contract, not recorded answers. As strict as its schema: other fields are
/// `bad_request`.
class FakePushEndpoint {
  FakePushEndpoint(this.server) {
    server.added[('POST', '/api/groups/push')] = (id, _, body) {
      final json = jsonDecode(body) as Map<String, Object?>;
      switch (json) {
        case {
              'on': true,
              'token': final String token,
              'environment': final String environment,
              'timeZone': final String timeZone,
            }
            when json.length == 4 &&
                ['sandbox', 'production'].contains(environment):
          if (!_inAGroup(id)) return _noGroup;
          (_devices[id] ??= {})[token] = WaveDevice(
            token: token,
            environment: PushEnvironment.values.byName(environment),
            timeZone: timeZone,
          );
        case {'on': false, 'token': final String token} when json.length == 2:
          if (!_inAGroup(id)) return _noGroup;
          _devices[id]?.remove(token);
        case _:
          return FakeGroupsServer.error(400, 'bad_request');
      }
      return FakeGroupsServer.answer(204);
    };
  }

  final FakeGroupsServer server;
  final Map<String, Map<String, WaveDevice>> _devices = {};

  static http.StreamedResponse get _noGroup =>
      FakeGroupsServer.error(404, 'group_not_found');

  bool _inAGroup(String id) =>
      server.allGroups.any((g) => g.members.contains(id));

  List<WaveDevice> get devices => [
    for (final MapEntry(key: id, value: devices) in _devices.entries)
      if (_inAGroup(id)) ...devices.values,
  ];

  /// The bodies sent to it.
  List<Object?> get bodies => [
    for (final r in server.groups)
      if (r.request.url.path == '/api/groups/push') jsonDecode(r.body),
  ];
}
