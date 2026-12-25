import 'package:failures/failures.dart';

/// Why something in Groups didn't work: one per thing a screen says
/// differently (CLAUDE.md §9). Hand-written, never freezed.
///
/// The messages are plain enough to show, and never carry a name, a code
/// someone typed, a member ID or a secret.
sealed class GroupsFailure extends Failure {
  const GroupsFailure(super.message, {super.cause});
}

/// The person hasn't agreed to the current version of what
/// Groups shares (`GroupsConsent`), or took it back. Nothing was sent.
final class GroupsConsentNotGivenFailure extends GroupsFailure {
  /// The failure.
  const GroupsConsentNotGivenFailure()
    : super("Groups are off until you agree to what's shared.");
}

/// No connection, or no answer in time.
final class GroupsOfflineFailure extends GroupsFailure {
  /// The failure, with an optional [cause].
  const GroupsOfflineFailure({super.cause})
    : super("Couldn't reach Steady's server. Check your connection.");
}

/// Groups are switched off on the server, or this build has no server.
final class GroupsTurnedOffFailure extends GroupsFailure {
  /// The failure, with an optional [cause].
  const GroupsTurnedOffFailure({super.cause})
    : super('Groups are off right now. Try again later.');
}

/// This iPhone can't prove it runs the genuine app (App Attest), which
/// making a member needs. Nothing was sent.
final class GroupsDeviceNotVerifiedFailure extends GroupsFailure {
  /// The failure, with an optional [cause].
  const GroupsDeviceNotVerifiedFailure({super.cause})
    : super("Groups can't run on this iPhone.");
}

/// The name is blank, too long, or one the server doesn't allow.
final class GroupsInvalidNameFailure extends GroupsFailure {
  /// The failure.
  const GroupsInvalidNameFailure() : super('Choose another name.');
}

/// The group's name is blank, too long, or one the server doesn't allow.
/// Apart from [GroupsInvalidNameFailure], because starting a group asks for
/// both names on one screen.
final class GroupsInvalidGroupNameFailure extends GroupsFailure {
  /// The failure.
  const GroupsInvalidGroupNameFailure()
    : super('Choose another name for the group.');
}

/// The invite code is wrong, expired or turned off. The server never says
/// which.
final class GroupsInviteInvalidFailure extends GroupsFailure {
  /// The failure.
  const GroupsInviteInvalidFailure()
    : super("That code isn't working. Ask for a new one.");
}

/// The code works, but the group has no room. It can work later.
final class GroupsGroupFullFailure extends GroupsFailure {
  /// The failure.
  const GroupsGroupFullFailure() : super('This group is full.');
}

/// The person is in as many groups as they can be.
final class GroupsLimitFailure extends GroupsFailure {
  /// The failure, with the server's [groupLimit].
  const GroupsLimitFailure({this.groupLimit})
    : super("You're in as many groups as you can be.");

  /// How many groups a person can be in, as the server said it, or `null`
  /// when it didn't. Never a number of the app's own.
  final int? groupLimit;

  @override
  List<Object?> get props => [message, groupLimit];
}

/// Only whoever runs the group can do that, and it isn't this person (any
/// more).
final class GroupsNotRunnerFailure extends GroupsFailure {
  /// The failure.
  const GroupsNotRunnerFailure()
    : super('Only whoever runs this group can invite people.');
}

/// The group has a code that works, but this iPhone doesn't have it: it was
/// made on another one, or its answer got lost. A new code would turn it
/// off, so the person decides (`GroupsRepository.makeInvite`).
final class GroupsInviteElsewhereFailure extends GroupsFailure {
  /// The failure.
  const GroupsInviteElsewhereFailure()
    : super("This group has a code that works, but it isn't on this iPhone.");
}

/// The person is no longer in that group, or it's gone. The server never
/// says which. Their other groups are unaffected.
final class GroupsNotInGroupFailure extends GroupsFailure {
  /// The failure.
  const GroupsNotInGroupFailure() : super("You're no longer in this group.");
}

/// Someone else is no longer in the group (`member_not_in_group`): they left,
/// or were taken out, since the groups were last read. Read them again.
final class GroupsMemberGoneFailure extends GroupsFailure {
  /// The failure.
  const GroupsMemberGoneFailure()
    : super("They're no longer in a group with you.");
}

/// The server has no such member: deleted (from another iPhone, or after 6
/// months without use), or the secret isn't theirs. Joining again makes a
/// new member (`GroupsMemberRepository.createMember`).
final class GroupsNotAMemberFailure extends GroupsFailure {
  /// The failure.
  const GroupsNotAMemberFailure()
    : super("You're no longer in any groups. Join again to start over.");
}

/// The shorter time away the person picked would take [wouldLeave] people
/// out of the group, so nothing changed yet: say how many, and ask
/// (`GroupsManageRepository.setInactiveMonths`). Never who.
final class GroupsConfirmInactivityFailure extends GroupsFailure {
  /// The failure, with the server's count.
  const GroupsConfirmInactivityFailure({required this.wouldLeave})
    : super('A shorter time takes people out of the group.');

  /// How many people it would take out now.
  final int wouldLeave;

  @override
  List<Object?> get props => [message, wouldLeave];
}

/// The person was banned from Groups. Don't offer to start or join a group;
/// say so, with [appealCode] to quote in an email. The rest of Steady works.
final class GroupsBannedFailure extends GroupsFailure {
  /// The failure, with the code the server gave.
  const GroupsBannedFailure({this.appealCode})
    : super("You can't use Groups anymore.");

  /// The short code that finds this ban, like `K7QM-2XRD`, or `null` when
  /// the server sent none.
  final String? appealCode;

  @override
  List<Object?> get props => [message, appealCode];
}

/// Too many requests for now.
final class GroupsRateLimitedFailure extends GroupsFailure {
  /// The failure, with how long to wait when the server said.
  const GroupsRateLimitedFailure({this.retryAfter})
    : super("That's a lot of tries. Try again later.");

  /// How long until it can work again.
  final Duration? retryAfter;

  @override
  List<Object?> get props => [message, retryAfter];
}

/// Anything else the server got wrong, or an answer the app can't read.
final class GroupsServerFailure extends GroupsFailure {
  /// The failure, with an optional [cause] for diagnostics.
  const GroupsServerFailure({super.cause})
    : super("Something went wrong on Steady's side. Try again.");
}

/// This iPhone couldn't read or save what Groups keeps on it: the secret in
/// the Keychain, or the consent answer.
final class GroupsStorageFailure extends GroupsFailure {
  /// The failure, with a human-readable [message].
  const GroupsStorageFailure(super.message, {super.cause});
}
