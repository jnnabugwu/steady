/// The words of wave notifications (#414).
abstract final class WaveNotificationsCopy {
  /// The one-time screen's title.
  static const String askTitle = 'Know when a friend waves';

  /// What Steady would send, and where to stop it.
  static const String ask =
      'Steady can send a notification when someone in your group waves at '
      'you, at most once a day. You can turn it off any time in '
      'Settings → Groups.';

  /// Goes on to iOS's question.
  static const String proceed = 'Continue';

  /// Leaves iOS unasked.
  static const String notNow = 'Not now';

  /// The Settings card's title, and its switch's name.
  static const String title = 'Wave notifications';

  /// Under the title: what it does, and what the server keeps for it.
  static const String description =
      'A notification when a friend waves at you, at most once a day. While '
      "it's on, Steady's server also keeps your iPhone's notification address "
      'and time zone.';

  /// Beside the switch.
  static const String switchLabel = 'Tell me about waves';

  /// On, but iOS hasn't been asked for them.
  static const String notAllowedYet =
      "Your iPhone hasn't allowed notifications from Steady yet, so waves "
      "can't arrive.";

  /// Asks iOS.
  static const String allow = 'Allow notifications';

  /// On, but off in iOS.
  static const String offInSettings =
      'Notifications for Steady are off in iOS Settings, so waves '
      "can't arrive.";

  /// Opens iOS Settings.
  static const String openSettings = 'Open Settings';

  /// iOS Settings didn't open.
  static const String settingsFailed =
      "Couldn't open Settings. Open the Settings app, then Steady, then "
      'Notifications.';

  /// Off, but the server may not know yet.
  static const String stillTurningOff =
      "Steady couldn't reach its server, so a wave may still arrive. It will "
      'keep trying.';

  /// The answer couldn't be read or saved.
  static const String problem =
      "Couldn't read or save that on this iPhone. Try again.";
}
