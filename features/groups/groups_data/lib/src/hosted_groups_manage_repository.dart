import 'dart:async';

import 'package:failures/failures.dart';
import 'package:groups_data/src/forget_group_invites.dart';
import 'package:groups_data/src/group_invite_store.dart';
import 'package:groups_data/src/groups_client.dart';
import 'package:groups_data/src/groups_credentials.dart';
import 'package:groups_data/src/groups_manage_wire.dart';
import 'package:groups_data/src/groups_wire.dart';
import 'package:groups_domain/groups_domain.dart';

/// [GroupsManageRepository] over Steady's server ([GroupsClient]), as the
/// member in [GroupsCredentialsStore]. When a group's code can't work any
/// more, its copy in [GroupInviteStore] is forgotten.
///
/// Changes run one at a time, in call order.
class HostedGroupsManageRepository implements GroupsManageRepository {
  /// Creates the repository. `store` and `invites` are the same ones
  /// `HostedGroupsRepository` uses.
  HostedGroupsManageRepository({
    required this._client,
    required this._store,
    required this._invites,
  });

  final GroupsClient _client;
  final GroupsCredentialsStore _store;
  final GroupInviteStore _invites;

  Future<void> _queue = Future<void>.value();

  @override
  ResultFuture<FriendGroup> renameGroup(String groupId, String name) async {
    final trimmed = name.trim();
    final renamed = await _change(groupId, {
      'name': trimmed,
    }, refuse: trimmed.isEmpty ? const GroupsInvalidGroupNameFailure() : null);
    return switch (renamed) {
      Err(failure: GroupsInvalidNameFailure()) => const Err(
        GroupsInvalidGroupNameFailure(),
      ),
      _ => renamed,
    };
  }

  @override
  ResultFuture<FriendGroup> setInactiveMonths(
    String groupId,
    int months, {
    int? confirmedLeaving,
  }) => _change(groupId, {
    'inactiveMonths': months,
    'confirmedLeaving': ?confirmedLeaving,
  });

  @override
  ResultFuture<FriendGroup> setNextMember(String groupId, String? memberId) =>
      _change(groupId, {'nextMemberId': memberId});

  @override
  ResultFuture<Unit> turnOffInvite(String groupId) => _endingInvite(
    groupId,
    GroupsWire.invitePath,
    {'groupId': groupId, 'on': false},
  );

  @override
  ResultFuture<Unit> removeMember(String groupId, String memberId) =>
      _endingInvite(groupId, GroupsManageWire.removePath, {
        'groupId': groupId,
        'memberId': memberId,
      });

  @override
  ResultFuture<Unit> leaveGroup(String groupId) async =>
      switch (await _endingInvite(groupId, GroupsManageWire.leavePath, {
        'groupId': groupId,
      })) {
        // What leaving twice, or after a lost answer, says: they're out.
        Err(failure: GroupsNotInGroupFailure()) => const Ok(unit),
        final left => left,
      };

  @override
  ResultFuture<Unit> reportMember(String memberId, GroupReportReason reason) =>
      _post(GroupsManageWire.reportPath, {
        'memberId': memberId,
        'reason': GroupsManageWire.reason(reason),
      });

  @override
  ResultFuture<Unit> reportGroup(String groupId, GroupReportReason reason) =>
      _post(GroupsManageWire.reportPath, {
        'groupId': groupId,
        'reason': GroupsManageWire.reason(reason),
      });

  @override
  ResultFuture<Unit> markTookOverSeen(String groupId) async =>
      switch (await _change(groupId, {'tookOverSeen': true})) {
        Ok() => const Ok(unit),
        Err(:final failure) => Err(failure),
      };

  @override
  ResultFuture<Unit> markLeftSeen(String groupId) =>
      _post(GroupsManageWire.leftSeenPath, {'groupId': groupId});

  ResultFuture<FriendGroup> _change(
    String groupId,
    Map<String, Object?> changes, {
    GroupsFailure? refuse,
  }) async {
    final answer = await _send('PATCH', GroupsWire.groupsPath, {
      'groupId': groupId,
      ...changes,
    }, refuse: refuse);
    return switch (answer) {
      Ok(:final value) => switch (friendGroupFromJson(value['group'])) {
        final group? => Ok(group),
        null => const Err(GroupsServerFailure(cause: 'malformed group')),
      },
      Err(:final failure) => Err(failure),
    };
  }

  /// A request after which the group's code can't work, for this person at
  /// least: also when they turn out to be out of the group, or not to run it.
  ResultFuture<Unit> _endingInvite(
    String groupId,
    String path,
    Map<String, Object?> json,
  ) => _post(
    path,
    json,
    after: (answer) async {
      if (answer
          case Ok() ||
              Err(
                failure: GroupsNotInGroupFailure() || GroupsNotRunnerFailure(),
              )) {
        await forgetGroupInvites(_invites, (kept) => kept.groupId == groupId);
      }
    },
  );

  ResultFuture<Unit> _post(
    String path,
    Map<String, Object?> json, {
    Future<void> Function(Result<Object?> answer)? after,
  }) async => switch (await _send('POST', path, json, after: after)) {
    Ok() => const Ok(unit),
    Err(:final failure) => Err(failure),
  };

  /// Sends one request as the member, after everything before it. Without
  /// consent, or with [refuse], not even the Keychain is read. [after] runs
  /// before the next request.
  ResultFuture<Map<String, Object?>> _send(
    String method,
    String path,
    Map<String, Object?> json, {
    GroupsFailure? refuse,
    Future<void> Function(Result<Object?> answer)? after,
  }) {
    final next = _queue.then<Result<Map<String, Object?>>>((_) async {
      if (!_client.hasConsent) return const Err(GroupsConsentNotGivenFailure());
      if (refuse != null) return Err(refuse);
      switch (await _store.read()) {
        case Ok(value: null):
          return const Err(GroupsNotAMemberFailure());
        case Err(:final failure):
          return Err(failure);
        case Ok(value: final me?):
          final answer = await _client.send(
            method,
            path,
            credentials: me,
            needsConsent: true,
            json: json,
          );
          await after?.call(answer);
          return answer;
      }
    });
    _queue = next.then<void>((_) {}, onError: (Object _) {});
    return next;
  }
}
