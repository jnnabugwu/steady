/// Groups (#416), iPhone only: a few friends who see each other's stones
/// for the week. Who the person is to Steady's server
/// (`GroupsMemberRepository`), what they agreed to share (`GroupsConsent`),
/// their groups and invites (`GroupsRepository`, #410), everyone's stones and
/// waves (`GroupsWeekRepository`, #411), managing, leaving and reporting
/// (`GroupsManageRepository`, #412) and everything that can go wrong
/// (`GroupsFailure`).
///
/// `package:groups_domain/testing.dart` has in-memory fakes of the
/// repositories.
library;

export 'src/friend_group.dart';
export 'src/group_invite.dart';
export 'src/group_week.dart';
export 'src/groups_consent.dart';
export 'src/groups_failures.dart';
export 'src/groups_manage_repository.dart';
export 'src/groups_member_repository.dart';
export 'src/groups_push_repository.dart';
export 'src/groups_repository.dart';
export 'src/groups_week_notes.dart';
export 'src/groups_week_repository.dart';
export 'src/unlocked_stickers.dart';
export 'src/wave_extra.dart';
export 'src/wave_notifications.dart';
