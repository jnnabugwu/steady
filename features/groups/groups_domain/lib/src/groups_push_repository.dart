import 'package:failures/failures.dart';
import 'package:groups_domain/src/groups_failures.dart';
import 'package:groups_domain/src/wave_notifications.dart';

/// Tells Steady's server where to send this person's waves (#414), as the
/// member `GroupsMemberRepository` keeps.
///
/// Every failure is a [GroupsFailure], returned, never thrown. Both are safe
/// to repeat.
abstract interface class GroupsPushRepository {
  /// Sends waves to [device] from now on.
  ///
  /// Without consent nothing is sent ([GroupsConsentNotGivenFailure]).
  /// [GroupsNotInGroupFailure] means the person is in no group, and
  /// [GroupsNotAMemberFailure] or [GroupsBannedFailure] that there's no such
  /// member: then the server keeps no token.
  ResultFuture<Unit> turnOn(WaveDevice device);

  /// Stops sending waves to [token]. `Ok` once the server certainly doesn't
  /// have it, also because the member or their last group is gone.
  ///
  /// **Works without consent**, like deleting the member: it only takes
  /// something off the server.
  ResultFuture<Unit> turnOff(String token);
}
