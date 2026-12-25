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

  /// The member's ID.
  static const String memberIdHeader = 'x-steady-member-id';

  /// The member's secret.
  static const String memberSecretHeader = 'x-steady-member-secret';
}

/// The failure an error answer means:
/// `{"error": {"code", "retryAfter"?, "appealCode"?, "groupLimit"?}}`.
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
