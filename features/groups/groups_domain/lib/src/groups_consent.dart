import 'package:failures/failures.dart';

/// The Groups consent screen: its copy and the version of it the person
/// agrees to. Kept in one place, so the version sits next to the words it
/// numbers.
///
/// Its own consent, separate from the coach's and food estimates'. The same
/// facts as `docs/PRIVACY.md`, "Groups": change them together.
///
/// **Bump [currentVersion] when what's sent, kept or shown to others
/// changes materially.** Everyone who agreed to an earlier version is then
/// asked again. A wording fix doesn't need a bump.
///
/// Version 2 (1.4.1, #477): friends see the whole week someone joins in.
/// Version 1 said "from the day you join".
/// Version 3 (#469): a wave can carry a line or a sticker.
abstract final class GroupsConsent {
  /// The version of the text below. Agreement is stored as this number.
  static const int currentVersion = 3;

  /// Whether [agreed], the version they agreed to, is an earlier one: what's
  /// shared has changed since. `false` for someone who never agreed.
  static bool isOutdated(int? agreed) =>
      agreed != null && agreed != currentVersion;

  /// What someone who agreed to an earlier version is told (#470), on the
  /// Groups tab. Says what changed since the last released version, so it
  /// changes with [currentVersion]; so does Today's announcement
  /// (`app/lib/announcements.dart`).
  static const String changed =
      "What's shared with your group has changed. Friends now see the whole "
      'week you join in, and a wave can carry a line or a sticker. Nothing '
      'goes to your group until you agree.';

  /// The screen's title.
  static const String title = 'What your group sees';

  /// The heading over [shared].
  static const String sharedTitle = 'Shared with your group';

  /// What the people in a group see.
  static const List<String> shared = [
    'The name you choose',
    _stones,
    'Only to the friend you wave at: your wave, and its line or sticker',
  ];

  static const String _stones =
      'Your stones, full or partial, day by day. The week you join shows from '
      'its Friday, even the days before you joined';

  /// The heading over [neverShared].
  static const String neverSharedTitle = 'Never shared';

  /// What never goes to a group, or to the server for one.
  static const List<String> neverShared = [
    'Calories, food, steps, weight or workouts',
    'Cravings, or chats with Charles',
    'The words of your promise',
    'That you skipped a day: it just has no stone',
  ];

  /// The heading over [kept].
  static const String keptTitle = "Kept on Steady's server";

  /// What the server keeps, who can see it, and for how long.
  static const List<String> kept = [_where, keeps, howLong, _delete];

  static const String _where =
      "Unlike the rest of your data in Steady, this is kept on Steady's "
      'server, where the developer can see it.';

  /// What the server keeps. Also in Settings → Groups.
  static const String keeps =
      'It keeps your name, a random ID, your groups and stones, your waves '
      'and the line or sticker sent with each, the days you first and last '
      'used Groups, and any reports about a name.';

  /// For how long. Also in Settings → Groups.
  static const String howLong =
      'Stones and waves are deleted after 8 weeks. After 6 months without '
      'Groups, everything is.';

  static const String _delete =
      'No email or password. You can delete it all in Settings → Groups.';

  /// The heading over [waves].
  static const String wavesTitle = 'Wave notifications';

  /// Notifications are on by default, what they send, and where the switch
  /// is.
  static const String waves =
      'If your iPhone allows notifications, Steady tells you when a friend '
      'waves and shows their line, at most once a day. They come through '
      "Apple, so the server also keeps your iPhone's notification address and "
      "time zone. They're on unless you turn them off in Settings → Groups.";

  /// The link to Steady's privacy policy.
  static const String privacyPolicy = 'Privacy policy';

  /// The button that gives consent.
  static const String agree = 'Agree and continue';

  /// The button that leaves Groups off.
  static const String notNow = 'Not now';
}

/// Where the person's agreement to [GroupsConsent] is kept: on this iPhone
/// only, never synced (CLAUDE.md §7). Only the agreed version's number is
/// stored; whether that's [GroupsConsent.currentVersion] is the caller's
/// question.
abstract interface class GroupsConsentRepository {
  /// The version the person agreed to, or `null` if they haven't, or
  /// withdrew. A missing or unreadable store reads as `null`, never as an
  /// error.
  ResultFuture<int?> readAgreedVersion();

  /// Records agreement to [version], replacing any earlier one.
  ResultFuture<Unit> giveConsent(int version);

  /// Forgets any agreement.
  ResultFuture<Unit> withdrawConsent();
}
