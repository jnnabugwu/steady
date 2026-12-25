import 'dart:convert';

import 'package:groups_data/groups_data.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:http/http.dart' as http;

import 'fake_groups_server.dart';

/// [FakeGroupsServer] with managing, leaving, reporting and deleting (#412),
/// from steady-backend's README ("Groups and invites", "Going", "Stones,
/// waves and reports"). Our reading of the contract, not recorded answers.
class FakeGroupsManageServer extends FakeGroupsServer {
  /// The reports stored: who sent it, what it's about and why.
  final List<({String? from, String about, String reason})> reports = [];

  /// Members whose name was changed to "Friend", and the groups each was
  /// taken out of for being away.
  final Set<String> nameResets = {};
  final Map<String, List<Map<String, Object?>>> left = {};

  /// Which people each number of months would take out of a group:
  /// group ID, then months.
  final Map<String, Map<int, Set<String>>> away = {};

  /// Everything the server holds, to look for someone in.
  String dump() => jsonEncode({
    'names': names,
    'groups': [
      for (final g in allGroups)
        {
          'id': g.id,
          'name': g.name,
          'members': g.members,
          'runner': g.runner,
          'next': g.nextMemberId,
        },
    ],
    'reports': [
      for (final r in reports)
        {'from': r.from, 'about': r.about, 'reason': r.reason},
    ],
    'nameResets': [...nameResets],
    'left': left,
  });

  void resetName(String id) {
    names[id] = 'Friend';
    nameResets.add(id);
  }

  /// The clean-up: [id] was away from [group] too long.
  void takeOutForBeingAway(String id, FakeGroup group) {
    left.putIfAbsent(id, () => []).add({
      'groupId': group.id,
      'name': group.name,
      'inactiveMonths': group.inactiveMonths,
    });
    goes(id, group);
  }

  /// `takeOut` in the server's `src/groups/groups.ts`: whoever runs it hands
  /// it on, which turns the code off, and the last one out deletes it.
  void goes(String id, FakeGroup group) {
    final ranIt = group.runner == id;
    group.members.remove(id);
    if (group.members.isEmpty) {
      allGroups.remove(group);
      return;
    }
    if (ranIt) {
      group
        ..runner = group.nextMemberId ?? group.members.first
        ..tookOver = true
        ..nextMemberId = null
        ..code = null;
    }
    if (group.nextMemberId == id) group.nextMemberId = null;
  }

  @override
  void forget(String id) {
    for (final group in [...allGroups]) {
      if (group.members.contains(id)) goes(id, group);
    }
    // A report they sent stays, without saying who sent it.
    for (final (i, r) in reports.indexed) {
      if (r.from == id) {
        reports[i] = (from: null, about: r.about, reason: r.reason);
      }
    }
    reports.removeWhere((r) => r.about == id);
    nameResets.remove(id);
    left.remove(id);
    super.forget(id);
  }

  @override
  void renamed(String id) => nameResets.remove(id);

  @override
  void joined(String id, FakeGroup group) =>
      left[id]?.removeWhere((l) => l['groupId'] == group.id);

  @override
  Map<String, Object?> listMore(String id) => {
    if (nameResets.contains(id)) 'nameReset': true,
    if (left[id] case final gone? when gone.isNotEmpty) 'leftGroups': gone,
  };

  @override
  http.StreamedResponse? more(http.BaseRequest request, String body) {
    final handle = switch ((request.method, request.url.path)) {
      ('PATCH', GroupsWire.groupsPath) => _change,
      ('POST', GroupsManageWire.leavePath) => _leave,
      ('POST', GroupsManageWire.removePath) => _remove,
      ('POST', GroupsManageWire.reportPath) => _report,
      ('POST', GroupsManageWire.leftSeenPath) => _leftSeen,
      _ => null,
    };
    if (handle == null) return null;
    return asMember(request, (id) {
      final json = jsonDecode(body);
      return json is Map<String, Object?>
          ? handle(id, json)
          : FakeGroupsServer.error(400, 'bad_request');
    });
  }

  static http.StreamedResponse get _bad =>
      FakeGroupsServer.error(400, 'bad_request');
  static http.StreamedResponse get _done => FakeGroupsServer.answer(204);

  FakeGroup? _in(String id, Object? groupId) => allGroups
      .where((g) => g.id == groupId && g.members.contains(id))
      .firstOrNull;

  /// The group [id] runs, or the answer when they don't.
  (FakeGroup?, http.StreamedResponse?) _run(String id, Object? groupId) =>
      switch (_in(id, groupId)) {
        null => (null, FakeGroupsServer.error(404, 'group_not_found')),
        final group when group.runner != id => (
          null,
          FakeGroupsServer.error(403, 'not_group_owner'),
        ),
        final group => (group, null),
      };

  /// All of the changes, or none.
  http.StreamedResponse _change(String id, Map<String, Object?> json) {
    const known = {
      'groupId',
      'name',
      'inactiveMonths',
      'confirmedLeaving',
      'nextMemberId',
      'tookOverSeen',
    };
    if (json.length < 2 || !known.containsAll(json.keys)) return _bad;
    final (group, refused) = _run(id, json['groupId']);
    if (group == null) return refused!;
    final name = (json['name'] as String?)?.trim();
    if (name != null &&
        (name.isEmpty || name.runes.length > groupNameMaxLength)) {
      return FakeGroupsServer.error(422, 'invalid_name');
    }
    final next = json['nextMemberId'] as String?;
    if (next != null && !group.members.contains(next)) {
      return FakeGroupsServer.error(404, 'member_not_in_group');
    }
    final months = json['inactiveMonths'] as int?;
    if (months != null) {
      if (months < 1 || months > 3) return _bad;
      final wouldLeave = away[group.id]?[months]?.length ?? 0;
      final confirmed = json['confirmedLeaving'] as int? ?? 0;
      if (months < group.inactiveMonths && wouldLeave > confirmed) {
        return FakeGroupsServer.error(409, 'confirm_inactivity', {
          'wouldLeave': wouldLeave,
        });
      }
      group.inactiveMonths = months;
    }
    if (name != null) {
      group
        ..name = name
        ..nameReset = false;
    }
    if (json.containsKey('nextMemberId')) group.nextMemberId = next;
    if (json['tookOverSeen'] == true) group.tookOver = false;
    return FakeGroupsServer.answer(200, {'group': view(group, id)});
  }

  http.StreamedResponse _leave(String id, Map<String, Object?> json) {
    if (json.length != 1) return _bad;
    final group = _in(id, json['groupId']);
    if (group == null) return FakeGroupsServer.error(404, 'group_not_found');
    goes(id, group);
    return _done;
  }

  http.StreamedResponse _remove(String id, Map<String, Object?> json) {
    if (json.length != 2) return _bad;
    final (group, refused) = _run(id, json['groupId']);
    if (group == null) return refused!;
    final memberId = json['memberId'];
    if (memberId is! String || !group.members.contains(memberId)) {
      return FakeGroupsServer.error(404, 'member_not_in_group');
    }
    goes(memberId, group);
    group.code = null;
    return _done;
  }

  http.StreamedResponse _report(String id, Map<String, Object?> json) {
    final reason = json['reason'];
    if (json.length != 2 ||
        !const {
          'offensive_name',
          'impersonation',
          'bothering_me',
          'other',
        }.contains(reason)) {
      return _bad;
    }
    final String about;
    if (json case {'groupId': final String groupId}) {
      if (_in(id, groupId) == null) {
        return FakeGroupsServer.error(404, 'group_not_found');
      }
      about = groupId;
    } else if (json case {'memberId': final String memberId}) {
      final together = allGroups.any(
        (g) => g.members.contains(id) && g.members.contains(memberId),
      );
      if (!together || memberId == id) {
        return FakeGroupsServer.error(404, 'member_not_in_group');
      }
      about = memberId;
    } else {
      return _bad;
    }
    final report = (from: id, about: about, reason: reason! as String);
    // The same one again, while the first is waiting, stores nothing.
    if (!reports.contains(report)) reports.add(report);
    return _done;
  }

  http.StreamedResponse _leftSeen(String id, Map<String, Object?> json) {
    if (json.length != 1) return _bad;
    left[id]?.removeWhere((l) => l['groupId'] == json['groupId']);
    return _done;
  }
}
