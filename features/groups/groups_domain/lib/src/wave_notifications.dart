import 'package:failures/failures.dart';
import 'package:flutter/foundation.dart';

/// Which of Apple's push services a token belongs to. They don't share
/// tokens, so the server has to know.
enum PushEnvironment {
  /// A build run from Xcode.
  sandbox,

  /// TestFlight and the App Store.
  production,
}

/// Where a wave reaches this iPhone, and the clock it goes by. Hand-written,
/// never freezed, so [toString] can leave the token out.
@immutable
class WaveDevice {
  /// Creates it.
  const WaveDevice({
    required this.token,
    required this.environment,
    required this.timeZone,
  });

  /// Apple's push token, as hex. Only ever put in a request to Steady's
  /// server or in the device-only settings file; never logged.
  final String token;

  /// The push service that gave [token].
  final PushEnvironment environment;

  /// The iPhone's time zone, as its IANA name (`America/Chicago`): the
  /// server uses it for quiet hours and "once a day".
  final String timeZone;

  @override
  bool operator ==(Object other) =>
      other is WaveDevice &&
      other.token == token &&
      other.environment == environment &&
      other.timeZone == timeZone;

  @override
  int get hashCode => Object.hash(token, environment, timeZone);

  @override
  String toString() => 'WaveDevice(token hidden)';
}

/// iOS's one answer about notifications, for the whole app.
enum WavePermission {
  /// iOS hasn't asked yet.
  notDetermined,

  /// Off for Steady. Usually the person said no, but iOS can also say this
  /// before it ever asked, so asking once is still worth it.
  denied,

  /// Steady may notify.
  allowed,
}

/// What [WaveNotifications.permission] says: iOS's answer; whether Steady's
/// own screen about waves was `asked` on this iPhone, so it's shown once;
/// and whether iOS's question was `requested` for waves, after which only
/// iOS Settings changes a no.
typedef WavePermissionStatus = ({
  WavePermission permission,
  bool asked,
  bool requested,
});

/// The iPhone's side of wave notifications (#414): iOS's permission, this
/// iPhone's push token, and taps on a wave (`steady/wave_notifications`).
///
/// Failures are `PlatformChannelFailure`s, returned, never thrown.
abstract interface class WaveNotifications {
  /// iOS's answer, and what was already asked. Never shows anything.
  ResultFuture<WavePermissionStatus> permission();

  /// Shows iOS's question if it never has, then returns its answer.
  ResultFuture<WavePermission> requestPermission();

  /// Remembers that Steady's own screen was shown, or wasn't needed.
  ResultFuture<Unit> markAsked();

  /// This iPhone's push token as of now, from Apple. Shows nothing, and
  /// needs no permission. Fails without a connection.
  ResultFuture<WaveDevice> device();

  /// The group a tapped wave opens, once: `null` when none was tapped. As it
  /// came, so it may be empty or not an ID at all.
  ResultFuture<String?> takeOpenedGroup();

  /// Fires when a wave is tapped while Steady is running; then call
  /// [takeOpenedGroup].
  Stream<void> get waveOpened;

  /// Opens Steady's notification settings in iOS.
  ResultFuture<Unit> openSettings();
}

/// What this iPhone keeps about wave notifications.
@immutable
class WaveNotificationSettings {
  /// Creates it. Waves are on until the person turns them off.
  const WaveNotificationSettings({this.on = true, this.sentToken});

  /// Whether the person wants them.
  final bool on;

  /// The token Steady's server may have. Kept from before it's first sent
  /// until the server is known not to have it, so an answer that got lost
  /// can't leave one behind.
  final String? sentToken;

  @override
  bool operator ==(Object other) =>
      other is WaveNotificationSettings &&
      other.on == on &&
      other.sentToken == sentToken;

  @override
  int get hashCode => Object.hash(on, sentToken);

  @override
  String toString() =>
      'WaveNotificationSettings(on: $on, '
      '${sentToken == null ? 'nothing sent' : 'token hidden'})';
}

/// Where [WaveNotificationSettings] are kept: on this iPhone only, never
/// synced (CLAUDE.md §7). Failures are `GroupsStorageFailure`s.
abstract interface class WaveNotificationSettingsRepository {
  /// What's kept; the defaults when nothing was. Contents that can't be
  /// understood read as **off**: they may have been a no.
  ResultFuture<WaveNotificationSettings> read();

  /// Changes [WaveNotificationSettings.on] only, and returns the result.
  ResultFuture<WaveNotificationSettings> setOn({required bool on});

  /// Changes [WaveNotificationSettings.sentToken] only, and returns the
  /// result.
  ResultFuture<WaveNotificationSettings> setSentToken(String? token);
}
