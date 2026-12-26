import 'package:groups_domain/groups_domain.dart';
import 'package:groups_presentation/src/groups_copy.dart';

/// The words of managing, leaving and reporting (#412), and of Settings →
/// Groups. The rules, and what someone taken out or renamed is told, are
/// word for word from `docs/technical_decisions.md`, the "Groups" sections.
///
/// As in [GroupsCopy]: never "admin". Nobody is told who removed or reported
/// them, or how long anyone has been away.
abstract final class GroupsManageCopy {
  /// The Manage group screen's title, and the button that opens it.
  static const String manage = 'Manage group';

  /// Read while a change is sent.
  static const String saving = 'Saving';

  /// Saves a name.
  static const String save = 'Save';

  /// The name was saved.
  static const String saved = 'Saved.';

  /// Under the person's own name.
  static const String yourNameHint =
      "It's the same in every group you're in. Changing it here changes it "
      'in all of them.';

  /// The heading over who's in the group.
  static const String people = 'People';

  /// Under it, for whoever runs the group.
  static const String peopleHintRunning =
      'Tap someone to report their name or remove them.';

  /// Under it, for everyone else.
  static const String peopleHint = 'Tap someone to report their name.';

  /// The heading over the invite code.
  static const String invite = 'Invite code';

  /// No code works.
  static const String noInvite =
      'No code works right now, so nobody new can join.';

  /// Turns the code off.
  static const String turnOffInvite = 'Turn off the code';

  /// The heading over how long someone can be away.
  static const String away = 'Time away';

  /// Under it.
  static const String awayHint =
      "Someone who doesn't open Steady for this long leaves the group. This "
      'includes you. They can rejoin with an invite.';

  /// [count] months, in words.
  static String months(int count) => count == 1 ? '1 month' : '$count months';

  /// Asks before a shorter time takes people out.
  static String awayConfirmTitle(int count) => 'Change it to ${months(count)}?';

  /// How many it takes out, never who.
  static String awayConfirm(int wouldLeave) {
    final who = wouldLeave == 1
        ? "1 person hasn't"
        : "$wouldLeave people haven't";
    return "$who opened Steady in that long, so they'll leave the group "
        'within a day. They can rejoin with an invite.';
  }

  /// Goes ahead.
  static const String change = 'Change it';

  /// The heading over who takes over.
  static const String next = 'Who takes over if you go';

  /// Under it.
  static const String nextHint = 'Only you can see this choice.';

  /// No choice.
  static const String nextLongest = 'Whoever has been here longest';

  /// The Group rules screen's title.
  static const String rules = 'Group rules';

  /// Opens the rules from Manage group.
  static const String readRules = 'Read the rules';

  /// Opens the report screen for the group's own name.
  static const String reportGroup = "Report this group's name";

  /// Leaves the group.
  static const String leave = 'Leave group';

  /// Asks first.
  static String leaveTitle(FriendGroup group) => 'Leave ${group.name}?';

  /// What leaving [group] does for the person [me]; [isLast] when it's the
  /// only group they're in.
  static String leaveBody(
    FriendGroup group, {
    required String? me,
    required bool isLast,
  }) {
    final others = [
      for (final member in group.members)
        if (member.id != me) member,
    ];
    final picked = others
        .where((m) => m.id == group.running?.nextMemberId)
        .firstOrNull;
    return [
      if (others.isEmpty)
        "You're the only one here, so the group is deleted."
      else ...[
        'Your stones leave this group at once.',
        if (group.youRunIt) _handover((picked ?? others.first).name),
      ],
      if (isLast) _lastGroup,
      if (others.isNotEmpty) 'You can rejoin with an invite.',
    ].join(' ');
  }

  static String _handover(String name) =>
      '$name will run it, and the invite code turns off.';

  static const String _lastGroup =
      "It's your only group, so your stones and waves are deleted from "
      "Steady's server. Your days in Steady stay.";

  /// Takes someone out.
  static const String remove = 'Remove from group';

  /// Asks first.
  static String removeTitle(String name) => 'Remove $name?';

  /// What removing does.
  static const String removeBody =
      'Their stones leave the group at once, and the invite code turns off. '
      "They aren't told who did it.";

  /// Goes ahead.
  static const String removeConfirm = 'Remove';

  /// Changes nothing.
  static const String cancel = 'Cancel';

  /// The heading over a report about a name.
  static const String report = 'Report this name';

  /// Under it, about someone.
  static const String reportMemberHint =
      "Pick a reason. They aren't told about it.";

  /// Under it, about the group.
  static const String reportGroupHint =
      'Pick a reason. Nobody in the group is told who sent it.';

  /// The four reasons, as people read them.
  static String reason(GroupReportReason reason) => switch (reason) {
    GroupReportReason.offensiveName => 'Offensive name',
    GroupReportReason.impersonation => 'Pretending to be someone',
    GroupReportReason.botheringMe => 'Bothering me',
    GroupReportReason.other => 'Something else',
  };

  /// Sends it.
  static const String sendReport = 'Send report';

  /// Read while it's sent.
  static const String sendingReport = 'Sending your report';

  /// It was sent.
  static const String reportSent = "Sent. We'll look within 2 days.";

  /// The rules everyone sees.
  static List<String> generalRules(FriendGroup group) => [
    'Up to 8 people, by invite only.',
    _friendsSee,
    'A skipped day is never sent.',
    'You can wave at each person once a day.',
    _away(group.inactiveMonths),
    if (group.youRunIt)
      'You run this group. If you leave, someone else in the group takes over.'
    else
      _runs(_runner(group)),
    'You can leave at any time. Your stones leave with you.',
    'You can report a name. We look within 2 days.',
  ];

  static const String _friendsSee =
      'Friends see your stones, from the Friday of the week you joined, and '
      'nothing else about your day.';

  static String _away(int inactiveMonths) =>
      "If you don't open Steady for ${months(inactiveMonths)}, you leave "
      'the group. You can rejoin with an invite.';

  static String _runs(String name) =>
      '$name runs this group. If they leave, someone else in the '
      'group takes over.';

  static String _runner(FriendGroup group) =>
      group.members.where((m) => m.runsGroup).firstOrNull?.name ?? 'Someone';

  /// The heading over [runningRules].
  static const String running = 'Running this group';

  /// The rules only whoever runs the group sees.
  static const List<String> runningRules = [
    'Only you can invite people, rename the group or remove someone.',
    'An invite lasts 7 days. Making a new one turns off the old one.',
    'Removing someone turns off the invite.',
    _chooseAway,
    _chooseNext,
  ];

  static const String _chooseAway =
      'Choose how long someone can be away: 1, 2 or 3 months. This includes '
      'you.';

  static const String _chooseNext =
      "Choose who takes over if you go. If you don't, it's whoever has been "
      'here longest.';

  /// They were taken out for being away.
  static String leftForBeingAway(int inactiveMonths) =>
      "You haven't opened Steady in ${months(inactiveMonths)}, so you're no "
      'longer in this group. You can rejoin with an invite.';

  /// Their own name was changed after a report.
  static const String nameReset =
      'Your name was changed after a report. Choose another one.';

  /// The group's name was changed after a report.
  static const String groupNameReset =
      "This group's name was changed after a report. Choose another one.";

  /// They took the group over.
  static const String tookOver = 'You run this group now.';

  /// Opens Manage group to choose a name.
  static const String chooseName = 'Choose a name';

  /// They've read it.
  static const String ok = 'OK';

  /// The Settings card's title.
  static const String settingsTitle = 'Groups';

  /// Before what the server keeps.
  static const String settingsIntro =
      "If you join a group, Steady's server keeps some of your data, where "
      'the developer can see it.';

  /// Deletes everything.
  static const String deleteData = 'Delete my group data';

  /// Asks again.
  static const String deleteTitle = 'Delete your group data?';

  /// What it does.
  static const String deleteBody =
      'You leave every group. Your name, stones, waves and any reports about '
      "you are deleted from Steady's server. A group you run goes to someone "
      "else in it. Your days in Steady stay. This can't be undone.";

  /// Goes ahead.
  static const String deleteConfirm = 'Delete';

  /// Read while it's deleted.
  static const String deleting = 'Deleting your group data';

  /// The server confirmed.
  static const String deleted =
      'Deleted. Your group data is gone from '
      "Steady's server and this iPhone.";

  /// It didn't work: it can be tried again.
  static String deleteProblem(Object? error) => switch (error) {
    // The ban did it. Its record is all that's left.
    GroupsBannedFailure() =>
      "You can't use Groups anymore, and your group data was already "
          'deleted.',
    _ => "Couldn't delete your group data. ${problem(error)}",
  };

  /// What a screen here says about [error].
  static String problem(Object? error) => switch (error) {
    GroupsNotRunnerFailure() => "You don't run this group any more.",
    _ => GroupsCopy.problem(error),
  };
}
