import 'package:groups_data/src/groups_wire.dart';
import 'package:groups_domain/groups_domain.dart';

/// The wire format of managing, leaving and reporting (#412): `README.md` in
/// `jnnabugwu/steady-backend`, "Groups and invites" and "Stones, waves and
/// reports". Every ID goes in the body. Changing a group is `PATCH`
/// [GroupsWire.groupsPath] and turning its code off [GroupsWire.invitePath].
abstract final class GroupsManageWire {
  /// `POST {"groupId"}`: `204`.
  static const String leavePath = '/api/groups/leave';

  /// `POST {"groupId", "memberId"}`: `204`.
  static const String removePath = '/api/groups/remove';

  /// `POST {"memberId", "reason"}` or `{"groupId", "reason"}`: `204`.
  static const String reportPath = '/api/groups/report';

  /// `POST {"groupId"}`: `204`.
  static const String leftSeenPath = '/api/groups/left-seen';

  /// How a report's [reason] is written.
  static String reason(GroupReportReason reason) => switch (reason) {
    GroupReportReason.offensiveName => 'offensive_name',
    GroupReportReason.impersonation => 'impersonation',
    GroupReportReason.botheringMe => 'bothering_me',
    GroupReportReason.other => 'other',
  };
}
