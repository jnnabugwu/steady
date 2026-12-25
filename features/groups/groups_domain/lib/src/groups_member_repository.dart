import 'package:failures/failures.dart';
import 'package:groups_domain/src/groups_failures.dart';

/// The longest name the server takes, in Unicode code points.
const int groupsMemberNameMaxLength = 24;

/// Who the person is to Groups: a name they chose, and a random member ID
/// whose secret this iPhone keeps. No email, password or recovery
/// (`docs/technical_decisions.md`, "Groups: a few friends, a small server,
/// no sign-up"). One member for every group they're in.
///
/// The secret never leaves the data layer: nothing here returns it.
///
/// Every failure is a [GroupsFailure], returned, never thrown. **Without
/// consent (`GroupsConsent`) nothing is sent**, and the answer is a
/// [GroupsConsentNotGivenFailure]; only [deleteMember] never needs it.
abstract interface class GroupsMemberRepository {
  /// This person's member ID, or `null` when they have none. Read on this
  /// iPhone only: the server may have deleted the member since.
  ResultFuture<String?> memberId();

  /// Makes a member called [name], for starting or joining a first group.
  ///
  /// With a member already here, that one is kept and renamed instead, so
  /// calling this twice never makes two. A new one replaces it only when the
  /// server no longer knows it, and **never when it's banned**
  /// ([GroupsBannedFailure]), so a new invite doesn't get around a ban.
  ResultFuture<Unit> createMember(String name);

  /// Changes the member's name, in every group. Never makes a member: with
  /// none, [GroupsNotAMemberFailure].
  ResultFuture<Unit> renameMember(String name);

  /// Deletes the member and everything they sent from the server, then
  /// forgets them on this iPhone, in that order: until the server confirms,
  /// nothing here is lost and it can be tried again. A member the server
  /// already deleted counts as confirmed. `Ok` with no member.
  ///
  /// Works without consent and while Groups are switched off. A banned
  /// member stays here ([GroupsBannedFailure]); the ban already deleted
  /// their data.
  ResultFuture<Unit> deleteMember();
}
