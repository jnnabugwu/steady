import 'package:groups_domain/groups_domain.dart';

/// Wave notifications' part of the server's wire format (`README.md` in
/// `jnnabugwu/steady-backend`, "Wave notifications").
abstract final class GroupsPushWire {
  /// `POST {"on": true, "token", "environment", "timeZone"}` or
  /// `{"on": false, "token"}`: `204`, or `group_not_found` for someone in no
  /// group.
  static const String path = '/api/groups/push';

  /// The body that sends waves to [device].
  static Map<String, Object?> on(WaveDevice device) => {
    'on': true,
    'token': device.token,
    'environment': switch (device.environment) {
      PushEnvironment.sandbox => 'sandbox',
      PushEnvironment.production => 'production',
    },
    'timeZone': device.timeZone,
  };

  /// The body that stops sending them to [token].
  static Map<String, Object?> off(String token) => {
    'on': false,
    'token': token,
  };
}
