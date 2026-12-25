import 'dart:async';

import 'package:failures/failures.dart';
import 'package:groups_data/src/forget_group_invites.dart';
import 'package:groups_data/src/group_invite_store.dart';
import 'package:groups_data/src/groups_client.dart';
import 'package:groups_data/src/groups_credentials.dart';
import 'package:groups_data/src/groups_wire.dart';
import 'package:groups_domain/groups_domain.dart';

/// [GroupsRepository] over Steady's server ([GroupsClient]), with the
/// member's credentials from [GroupsCredentialsStore] and the invite codes
/// this iPhone has in [GroupInviteStore].
///
/// Changes run one at a time, in call order, so two looks at an invite can't
/// make two codes.
class HostedGroupsRepository implements GroupsRepository {
  /// Creates the repository. `store` is the member repository's own. `now`
  /// is the person's local time, for tests to pin.
  HostedGroupsRepository({
    required this._client,
    required this._store,
    required this._invites,
    this._now = DateTime.now,
  });

  final GroupsClient _client;
  final GroupsCredentialsStore _store;
  final GroupInviteStore _invites;

  /// Starting and joining send the date where the person is: their friends
  /// see their stones from that day on.
  final DateTime Function() _now;

  Future<void> _queue = Future<void>.value();

  @override
  ResultFuture<MyGroups> myGroups() async => switch (await _store.read()) {
    Ok(value: null) => const Ok(MyGroups()),
    Ok(:final value?) => await _listAndForget(value),
    Err(:final failure) => Err(failure),
  };

  /// Their groups. Then this iPhone's copies of codes that can't work any
  /// more are forgotten: the group is gone, someone else runs it, or the
  /// code was turned off, replaced or ran out.
  ///
  /// Only copies from before the server was asked, so one made meanwhile
  /// stays.
  ResultFuture<MyGroups> _listAndForget(GroupsCredentials me) async {
    final before = switch (await _invites.read()) {
      Ok(:final value) => value.toSet(),
      Err() => const <GroupInvite>{},
    };
    final mine = await _list(me);
    final ended = switch (mine) {
      Ok(:final value) => before.where((kept) {
        final worksUntil = value.byId(kept.groupId)?.running?.inviteExpiresAt;
        return worksUntil == null || !_same(kept, worksUntil);
      }).toSet(),
      // Neither has any groups: deleting or a ban takes them out of all.
      Err(failure: GroupsNotAMemberFailure() || GroupsBannedFailure()) =>
        before,
      Err() => const <GroupInvite>{},
    };
    if (ended.isNotEmpty) {
      final forgotten = _queue.then(
        (_) => forgetGroupInvites(_invites, ended.contains),
      );
      _queue = forgotten.then<void>((_) {}, onError: (Object _) {});
      await forgotten;
    }
    return mine;
  }

  @override
  ResultFuture<FriendGroup> startGroup(String name) => _asMember((me) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return const Err(GroupsInvalidGroupNameFailure());
    final started = await _send(GroupsWire.groupsPath, me, {
      'name': trimmed,
      'today': groupsDay(_now()),
    }, _group);
    return switch (started) {
      Err(failure: GroupsInvalidNameFailure()) => const Err(
        GroupsInvalidGroupNameFailure(),
      ),
      _ => started,
    };
  });

  @override
  ResultFuture<FriendGroup> joinGroup(String code) {
    final read = readGroupInviteCode(code);
    return _asMember(
      (me) => _send(GroupsWire.joinPath, me, {
        'code': read,
        'today': groupsDay(_now()),
      }, _group),
      refuse: read == null ? const GroupsInviteInvalidFailure() : null,
    );
  }

  @override
  ResultFuture<GroupInvite> invite(String groupId) => _asMember((me) async {
    final MyGroups mine;
    switch (await _list(me)) {
      case Ok(:final value):
        mine = value;
      case Err(:final failure):
        return Err(failure);
    }
    final group = mine.byId(groupId);
    if (group == null) return const Err(GroupsNotInGroupFailure());
    final running = group.running;
    if (running == null) return const Err(GroupsNotRunnerFailure());
    final worksUntil = running.inviteExpiresAt;
    if (worksUntil == null) return await _make(me, groupId, among: mine);
    // The server says when its code stops, never which it is. The kept one
    // is that code only if they stop at the same moment.
    return switch (await _invites.read()) {
      Ok(:final value) => switch (value
          .where((i) => i.groupId == groupId && _same(i, worksUntil))
          .firstOrNull) {
        final kept? => Ok(kept),
        null => const Err(GroupsInviteElsewhereFailure()),
      },
      Err(:final failure) => Err(failure),
    };
  });

  @override
  ResultFuture<GroupInvite> makeInvite(String groupId) =>
      _asMember((me) => _make(me, groupId));

  ResultFuture<GroupInvite> _make(
    GroupsCredentials me,
    String groupId, {
    MyGroups? among,
  }) async {
    final made = await _send(GroupsWire.invitePath, me, {
      'groupId': groupId,
      'on': true,
    }, (json) => groupInviteFromJson(groupId, json));
    if (made case Ok(value: final invite)) {
      final kept = switch (await _invites.read()) {
        Ok(:final value) => value,
        Err() => const <GroupInvite>[],
      };
      // Best effort. The code works and is about to be shown; if it can't be
      // kept, the next look asks before replacing it.
      await _invites.write([
        for (final other in kept)
          if (other.groupId != groupId &&
              (among == null || among.byId(other.groupId) != null))
            other,
        invite,
      ]);
    }
    return made;
  }

  static bool _same(GroupInvite kept, DateTime worksUntil) =>
      kept.expiresAt.difference(worksUntil).abs() < const Duration(seconds: 1);

  ResultFuture<MyGroups> _list(GroupsCredentials me) async => _read(
    await _client.send(
      'GET',
      GroupsWire.groupsPath,
      credentials: me,
      needsConsent: true,
    ),
    (json) => myGroupsFromJson(json, memberId: me.memberId),
  );

  ResultFuture<T> _send<T extends Object>(
    String path,
    GroupsCredentials me,
    Map<String, Object?> json,
    T? Function(Map<String, Object?> json) parse,
  ) async => _read(
    await _client.send(
      'POST',
      path,
      credentials: me,
      needsConsent: true,
      json: json,
    ),
    parse,
  );

  static FriendGroup? _group(Map<String, Object?> json) =>
      friendGroupFromJson(json['group']);

  static Result<T> _read<T extends Object>(
    Result<Map<String, Object?>> answer,
    T? Function(Map<String, Object?> json) parse,
  ) => switch (answer) {
    Ok(:final value) => switch (parse(value)) {
      final parsed? => Ok(parsed),
      null => const Err(GroupsServerFailure(cause: 'malformed groups answer')),
    },
    Err(:final failure) => Err(failure),
  };

  /// Runs [op] as the member, after everything before it. Without consent,
  /// or with [refuse], not even the Keychain is read.
  ResultFuture<T> _asMember<T>(
    ResultFuture<T> Function(GroupsCredentials me) op, {
    GroupsFailure? refuse,
  }) {
    final next = _queue.then<Result<T>>((_) async {
      if (!_client.hasConsent) return const Err(GroupsConsentNotGivenFailure());
      if (refuse != null) return Err(refuse);
      return switch (await _store.read()) {
        Ok(value: null) => const Err(GroupsNotAMemberFailure()),
        Ok(:final value?) => await op(value),
        Err(:final failure) => Err(failure),
      };
    });
    _queue = next.then<void>((_) {}, onError: (Object _) {});
    return next;
  }
}
