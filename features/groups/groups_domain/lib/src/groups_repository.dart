import 'package:failures/failures.dart';
import 'package:groups_domain/src/friend_group.dart';
import 'package:groups_domain/src/group_invite.dart';
import 'package:groups_domain/src/groups_consent.dart';
import 'package:groups_domain/src/groups_failures.dart';
import 'package:groups_domain/src/groups_member_repository.dart';

/// The groups the person is in: seeing them, starting one, joining one, and
/// inviting friends (#410). Everything here is done as the member
/// [GroupsMemberRepository] keeps, so starting and joining need one first.
///
/// Every failure is a [GroupsFailure], returned, never thrown. **Without
/// consent ([GroupsConsent]) nothing is sent**, and the answer is a
/// [GroupsConsentNotGivenFailure]. Without a member nothing is sent either:
/// [GroupsNotAMemberFailure], except from [myGroups].
abstract interface class GroupsRepository {
  /// The person's groups and the server's limit. With no member yet, an
  /// empty [MyGroups], without asking the server: nobody without a member
  /// is in a group.
  ResultFuture<MyGroups> myGroups();

  /// Starts a group called [name], run by the person and with only them in
  /// it.
  ///
  /// **Not safe to repeat:** after a [GroupsOfflineFailure] or a
  /// [GroupsServerFailure] the server may have made it, so look at
  /// [myGroups] before trying again. A refused name is a
  /// [GroupsInvalidGroupNameFailure].
  ResultFuture<FriendGroup> startGroup(String name);

  /// Joins the group [code] opens, as typed or pasted
  /// ([readGroupInviteCode]). One they're already in is just returned, so
  /// it's safe to repeat. Text that can't be a code is a
  /// [GroupsInviteInvalidFailure] without asking the server.
  ResultFuture<FriendGroup> joinGroup(String code);

  /// The code for a group the person runs: the one that works now if this
  /// iPhone has it, or a new one when none works.
  ///
  /// **Never turns off a working code.** The server sends a code once and
  /// never again, so when one works that this iPhone doesn't have, the
  /// answer is [GroupsInviteElsewhereFailure], and only [makeInvite], a
  /// choice for the person, replaces it. Safe to repeat.
  ResultFuture<GroupInvite> invite(String groupId);

  /// Makes a new code for a group the person runs. **The old one stops
  /// working at once**, also for a friend who was already sent it.
  ResultFuture<GroupInvite> makeInvite(String groupId);
}
