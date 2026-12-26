import 'package:groups_data/src/groups_week_wire.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:steady_proxy/steady_proxy.dart';

/// Groups' part of the server's wire format (`README.md` in
/// `jnnabugwu/steady-backend`, "Groups"). IDs and codes go in headers or the
/// body, never the URL, because the server's request logs keep URLs.
abstract final class GroupsWire {
  /// `POST {"name"}`, with App Attest: `201 {"memberId", "secret"}`.
  static const String membersPath = '/api/groups/members';

  /// `PATCH {"name"}` or `DELETE`, with the member headers: `204`.
  static const String mePath = '/api/groups/members/me';

  /// `GET`: `200 {"groupLimit", "groups"}`. `POST {"name", "today"}`:
  /// `201 {"group"}`.
  static const String groupsPath = '/api/groups';

  /// `POST {"groupId", "on": true}`: `201 {"code", "expiresAt"}`, turning
  /// off the group's earlier code.
  static const String invitePath = '/api/groups/invite';

  /// `POST {"code", "today"}`: `200 {"group"}`, also for a group they're
  /// already in.
  static const String joinPath = '/api/groups/join';

  /// The member's ID.
  static const String memberIdHeader = 'x-steady-member-id';

  /// The member's secret.
  static const String memberSecretHeader = 'x-steady-member-secret';
}

/// The calendar day of [now] where the person is, as the server takes days.
String groupsDay(DateTime now) =>
    '${'${now.year}'.padLeft(4, '0')}-${'${now.month}'.padLeft(2, '0')}'
    '-${'${now.day}'.padLeft(2, '0')}';

/// `{"groupLimit", "groups"}` as [memberId] sees it, or `null` when it isn't
/// that.
MyGroups? myGroupsFromJson(
  Map<String, Object?> json, {
  required String memberId,
}) {
  if (json case {
    'groupLimit': final int limit,
    'groups': final List<Object?> list,
  }) {
    final groups = _all(list, friendGroupFromJson);
    if (groups != null) {
      return MyGroups(
        groups: groups,
        groupLimit: limit,
        memberId: memberId,
        nameReset: json['nameReset'] == true,
        leftGroups: _leftGroups(json['leftGroups']),
        memberSince: groupDayFromWire(json['memberSince']),
      );
    }
  }
  return null;
}

/// `[{"groupId", "name", "inactiveMonths"}]`, there only when there are any.
/// One that can't be read is left out: it's a notice, not worth the groups.
List<LeftGroup> _leftGroups(Object? json) => [
  if (json is List<Object?>)
    for (final left in json)
      if (left case {
        'groupId': final String id,
        'name': final String name,
        'inactiveMonths': final int months,
      })
        LeftGroup(id: id, name: name, inactiveMonths: months),
];

/// A group as the server sends it, or `null` when it isn't one.
FriendGroup? friendGroupFromJson(Object? json) {
  if (json case {
    'groupId': final String id,
    'name': final String name,
    'youRunIt': final bool youRunIt,
    'inactiveMonths': final int inactiveMonths,
    'members': final List<Object?> list,
  }) {
    final members = _all(
      list,
      (json) => switch (json) {
        {
          'memberId': final String id,
          'name': final String name,
          'runsGroup': final bool runsGroup,
        } =>
          GroupMember(id: id, name: name, runsGroup: runsGroup),
        _ => null,
      },
    );
    final running = _runningFromJson(json['running']);
    // Without it, someone who runs the group couldn't invite anyone.
    if (members == null || (youRunIt && running == null)) return null;
    return FriendGroup(
      id: id,
      name: name,
      youRunIt: youRunIt,
      inactiveMonths: inactiveMonths,
      members: members,
      running: youRunIt ? running : null,
    );
  }
  return null;
}

GroupRunning? _runningFromJson(Object? json) {
  if (json is! Map<String, Object?>) return null;
  final expires = json['inviteExpiresAt'];
  final expiresAt = _date(expires);
  // A date that can't be read isn't "no code works": treating it so would
  // turn off one that does.
  if (expires != null && expiresAt == null) return null;
  return GroupRunning(
    inviteExpiresAt: expiresAt,
    nextMemberId: switch (json['nextMemberId']) {
      final String id => id,
      _ => null,
    },
    tookOver: json['tookOver'] == true,
    nameReset: json['nameReset'] == true,
  );
}

/// `{"code", "expiresAt"}` for [groupId], or `null` when it isn't that.
GroupInvite? groupInviteFromJson(String groupId, Map<Object?, Object?> json) =>
    switch ((json['code'], _date(json['expiresAt']))) {
      (final String code, final expiresAt?) when code.isNotEmpty => GroupInvite(
        groupId: groupId,
        code: code,
        expiresAt: expiresAt,
      ),
      _ => null,
    };

DateTime? _date(Object? json) =>
    json is String ? DateTime.tryParse(json)?.toUtc() : null;

/// Every one of [list] through [parse], or `null` when any isn't one.
List<T>? _all<T extends Object>(
  List<Object?> list,
  T? Function(Object? json) parse,
) {
  final parsed = [for (final json in list) ?parse(json)];
  return parsed.length == list.length ? parsed : null;
}

/// The failure an error answer means:
/// `{"error": {"code", "retryAfter"?, "appealCode"?, "groupLimit"?,
/// "wouldLeave"?}}`.
///
/// `invite_invalid`, `group_full`, `group_limit` and `group_not_found` are
/// answered by the groups and invites endpoints
/// (jnnabugwu/steady-backend#26). A code this doesn't know is a
/// [GroupsServerFailure]; the code itself goes in its `cause`.
GroupsFailure groupsFailureForAnswer(
  int statusCode,
  List<int> body, {
  Map<String, String> headers = const {},
}) {
  final answer = ProxyErrorFailure.fromResponse(
    statusCode,
    body,
    headers: headers,
  );
  final error = switch (decodeProxyJsonObject(body)) {
    {'error': final Map<String, Object?> error} => error,
    _ => const <String, Object?>{},
  };
  return switch (answer.code) {
    'member_auth_failed' => const GroupsNotAMemberFailure(),
    'member_banned' => GroupsBannedFailure(
      appealCode: switch (error['appealCode']) {
        final String code => code,
        _ => null,
      },
    ),
    'invalid_name' => const GroupsInvalidNameFailure(),
    'invite_invalid' => const GroupsInviteInvalidFailure(),
    'group_full' => const GroupsGroupFullFailure(),
    'group_limit' => GroupsLimitFailure(
      groupLimit: switch (error['groupLimit']) {
        final int limit => limit,
        _ => null,
      },
    ),
    'group_not_found' => const GroupsNotInGroupFailure(),
    'member_not_in_group' => const GroupsMemberGoneFailure(),
    'confirm_inactivity' when error['wouldLeave'] is int =>
      GroupsConfirmInactivityFailure(wouldLeave: error['wouldLeave']! as int),
    'not_group_owner' => const GroupsNotRunnerFailure(),
    'groups_disabled' => const GroupsTurnedOffFailure(cause: 'groups_disabled'),
    'rate_limited' => GroupsRateLimitedFailure(retryAfter: answer.retryAfter),
    // A 429 with no code isn't Steady's own answer; it still means "later".
    null when statusCode == 429 => GroupsRateLimitedFailure(
      retryAfter: answer.retryAfter,
    ),
    final code => GroupsServerFailure(
      cause: 'server error code: $code (HTTP $statusCode)',
    ),
  };
}

/// The failure for anything thrown while making a request.
GroupsFailure groupsFailureForError(Object error) => switch (error) {
  final GroupsFailure failure => failure,
  ProxyNotConfiguredFailure() => const GroupsTurnedOffFailure(
    cause: 'COACH_PROXY_URL is not set for this build',
  ),
  ProxyDeviceNotVerifiedFailure(:final cause) => GroupsDeviceNotVerifiedFailure(
    cause: cause,
  ),
  ProxyOfflineFailure(:final cause) => GroupsOfflineFailure(cause: cause),
  _ when isProxyConnectionError(error) => GroupsOfflineFailure(cause: error),
  _ => GroupsServerFailure(cause: error),
};
