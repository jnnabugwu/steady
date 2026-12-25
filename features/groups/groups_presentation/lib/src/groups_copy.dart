import 'package:groups_domain/groups_domain.dart';

/// The words of the Groups screens (#410). "Stones", never what they're
/// about; who "runs" a group, never "admin"; and nothing here blames anyone
/// for a day without a stone.
abstract final class GroupsCopy {
  /// The app bar of the screens about groups in general.
  static const String title = 'Groups';

  /// Read while the person's groups load.
  static const String loadingGroups = 'Loading your groups';

  /// The heading for someone in no group.
  static const String introTitle = 'Stack with friends';

  /// What a group is.
  static const String intro =
      "See each other's stones for the week, and wave when someone shows up. "
      'Up to 8 people, invite only.';

  /// Under the ways in: what friends see, and what they never do. The
  /// consent screen has all of it.
  static const String friendsSee =
      'Friends see your name and your stones. Never your food, weight, '
      'workouts or promise.';

  /// Opens the Start a group screen, whose title it also is.
  static const String start = 'Start a group';

  /// Opens the Join a group screen.
  static const String haveCode = 'Join with a code';

  /// What screen readers call the + after the person's groups.
  static const String addGroup = 'Start or join another group';

  /// The same button, while it shows them.
  static const String closeAdd = 'Close';

  /// What screen readers call the gear.
  static const String settings = 'Settings';

  /// The name field's label.
  static const String yourName = 'Your name';

  /// The hint under it, the first time.
  static const String yourNameHint = 'A first name or nickname is enough.';

  /// The hint under it for someone already in a group.
  static const String yourNameEverywhere =
      "It's the same in every group you're in.";

  /// The group name field's label.
  static const String groupName = 'Group name';

  /// Under both fields.
  static const String changeLater = 'You can change both later.';

  /// Starts the group.
  static const String create = 'Create group';

  /// Read while the group is started.
  static const String creating = 'Starting your group';

  /// The Join screen's title.
  static const String joinTitle = 'Join a group';

  /// The code field's label.
  static const String code = 'Invite code';

  /// Joins the group.
  static const String join = 'Join group';

  /// Read while joining.
  static const String joining = 'Joining the group';

  /// Under "This group is full.".
  static const String fullLater =
      'Your code works again if someone leaves before it expires.';

  /// The invite screen's title, and the button that opens it.
  static const String invite = 'Invite friends';

  /// Read while the code loads.
  static const String loadingInvite = 'Getting your invite code';

  /// How long a code that [expiresAt] still works, from [now].
  static String worksFor(DateTime expiresAt, DateTime now) {
    final hours = expiresAt.difference(now).inHours;
    final days = (hours / 24).ceil();
    return days > 1
        ? 'Works for $days days, until the group is full.'
        : 'Works for less than a day, until the group is full.';
  }

  /// Opens the share sheet.
  static const String share = 'Share invite';

  /// Copies the code.
  static const String copy = 'Copy code';

  /// The same button, once copied.
  static const String copied = 'Copied';

  /// Leaves the invite screen.
  static const String done = 'Done';

  /// Who a code lets in, and where to turn it off.
  static const String anyone =
      "Anyone with this code can join and see the group's stones. Turn it "
      'off any time in Manage group.';

  /// The share sheet couldn't open.
  static const String shareFailed =
      "Couldn't open the share sheet. You can copy the code instead.";

  /// What a friend receives: the invite's [link], and its code for typing
  /// in by hand. No group or member name, and no App Store link: the page
  /// behind [link] has it for whoever doesn't have Steady, and one link
  /// leaves no doubt which to tap.
  static String shareText(GroupInvite invite, DateTime now, Uri link) =>
      "Join my group on Steady and see each other's stones through the "
      'week:\n$link\n\n'
      'Or in Steady, open Groups, tap "$haveCode" and enter '
      '${invite.displayCode}. ${worksFor(invite.expiresAt, now)}';

  /// A code works, but this iPhone doesn't have it: what a new one does.
  static const String replaceWarning =
      'If you make a new one, the old one stops working, also for anyone '
      "you've already sent it to.";

  /// Makes a new code, turning off the old one.
  static const String makeNewCode = 'Make a new code';

  /// Marks the person's own row.
  static const String you = 'You';

  /// Marks whoever runs the group.
  static const String runsGroup = 'Runs this group';

  /// The card's title when they're the only one in the group.
  static const String quietTitle = "It's quiet in here";

  /// Under it.
  static const String quiet =
      "Your friends' stones show up here once they join.";

  /// The limit screen's title: the server's number, in words.
  static String limitTitle(int? limit) => switch (limit) {
    null => "You're in as many groups as you can be",
    1 => "You're in one group",
    final n when n > 1 && n < _words.length => "You're in ${_words[n]} groups",
    final n => "You're in $n groups",
  };

  static const List<String> _words = [
    'zero', 'one', 'two', 'three', 'four', 'five', //
    'six', 'seven', 'eight', 'nine', 'ten',
  ];

  /// The limit screen's text, on Start.
  static const String limitStart =
      "That's the most for now. Leave one to start another.";

  /// The limit screen's text, on Join.
  static const String limitJoin =
      "That's the most for now. Leave one to join another. Your code still "
      'works until it expires.';

  /// Goes to the person's groups.
  static const String seeGroups = 'See my groups';

  /// Leaves.
  static const String notNow = 'Not now';

  /// The heading for someone banned from Groups.
  static const String bannedTitle = "You can't use Groups anymore";

  /// Under it.
  static const String banned =
      'If you think this is a mistake, email us. The rest of Steady works '
      'as before.';

  /// Over the short code to quote.
  static const String bannedCode = 'Quote this code in your email';

  /// Opens an email.
  static const String emailUs = 'Email us';

  /// Runs what failed again.
  static const String tryAgain = 'Try again';

  /// Opens the consent screen.
  static const String seeShared = "See what's shared";

  /// What a screen says about [error].
  static String problem(Object? error) => switch (error) {
    GroupsRateLimitedFailure(:final retryAfter?) =>
      "That's a lot of tries. Try again in ${_wait(retryAfter)}.",
    final GroupsFailure failure => failure.message,
    _ => 'Something went wrong. Try again.',
  };

  static String _wait(Duration wait) => switch ((wait.inSeconds / 60).ceil()) {
    <= 1 => 'a minute',
    final minutes && < 60 => '$minutes minutes',
    final minutes => switch ((minutes / 60).ceil()) {
      1 => 'an hour',
      final hours => '$hours hours',
    },
  };
}
