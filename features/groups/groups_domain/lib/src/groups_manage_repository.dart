import 'package:failures/failures.dart';
import 'package:groups_domain/src/friend_group.dart';
import 'package:groups_domain/src/groups_consent.dart';
import 'package:groups_domain/src/groups_failures.dart';
import 'package:groups_domain/src/groups_member_repository.dart';
import 'package:groups_domain/src/groups_repository.dart';

/// How many months without opening Steady can take someone out of a group:
/// what whoever runs it picks from.
const List<int> groupInactiveMonthChoices = [1, 2, 3];

/// Why someone reports a name. Fixed, with no words of their own, so a
/// report can't collect private details.
enum GroupReportReason {
  /// "Offensive name".
  offensiveName,

  /// "Pretending to be someone".
  impersonation,

  /// "Bothering me".
  botheringMe,

  /// "Something else".
  other,
}

/// Looking after a group (#412): what whoever runs it can change, and
/// leaving and reporting, which anyone in it can do. The person's own name
/// and deleting their data are [GroupsMemberRepository]'s.
///
/// Every failure is a [GroupsFailure], returned, never thrown. **Without
/// consent ([GroupsConsent]) nothing is sent.** Changing a group someone
/// else runs is a [GroupsNotRunnerFailure]; one the person isn't in any more
/// is a [GroupsNotInGroupFailure].
///
/// Once a group's code can't work any more ([turnOffInvite], [removeMember],
/// [leaveGroup]), this iPhone's copy of it is forgotten too.
/// [GroupsRepository.myGroups] does the same for a code that ended any other
/// way.
abstract interface class GroupsManageRepository {
  /// Renames a group the person runs. A refused name is a
  /// [GroupsInvalidGroupNameFailure].
  ResultFuture<FriendGroup> renameGroup(String groupId, String name);

  /// Sets how many [months] without opening Steady take someone out, one of
  /// [groupInactiveMonthChoices].
  ///
  /// When a shorter time would take people out, nothing changes and the
  /// answer is a [GroupsConfirmInactivityFailure] with how many. Ask the
  /// person, then call it again with that number as [confirmedLeaving]. If
  /// it's more people by then, it asks again.
  ResultFuture<FriendGroup> setInactiveMonths(
    String groupId,
    int months, {
    int? confirmedLeaving,
  });

  /// Picks who takes over if the person goes, or `null` for no choice: then
  /// it's whoever has been in the group longest.
  ResultFuture<FriendGroup> setNextMember(String groupId, String? memberId);

  /// Turns off the group's code, so nobody else can join with it. Fine when
  /// none works.
  ResultFuture<Unit> turnOffInvite(String groupId);

  /// Takes someone out of a group the person runs. It turns off the invite
  /// code too. Someone who has already gone is a [GroupsMemberGoneFailure].
  ResultFuture<Unit> removeMember(String groupId, String memberId);

  /// Leaves a group. Their stones leave it at once, and with their last
  /// group their stones and waves are deleted from the server. A group
  /// they're already out of is `Ok`, so it's safe to repeat.
  ResultFuture<Unit> leaveGroup(String groupId);

  /// Reports the name of [memberId], someone in a group with the person.
  /// They aren't told. Someone who has gone is a [GroupsMemberGoneFailure].
  /// Safe to repeat.
  ResultFuture<Unit> reportMember(String memberId, GroupReportReason reason);

  /// Reports the name of a group the person is in. Safe to repeat.
  ResultFuture<Unit> reportGroup(String groupId, GroupReportReason reason);

  /// The person has been told that they run the group now
  /// ([GroupRunning.tookOver]).
  ResultFuture<Unit> markTookOverSeen(String groupId);

  /// The person has been told that they were taken out of the group for
  /// being away ([MyGroups.leftGroups]).
  ResultFuture<Unit> markLeftSeen(String groupId);
}
