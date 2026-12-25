import 'package:failures/failures.dart';
import 'package:groups_data/src/groups_client.dart';
import 'package:groups_data/src/groups_credentials.dart';
import 'package:groups_data/src/groups_push_wire.dart';
import 'package:groups_domain/groups_domain.dart';

/// [GroupsPushRepository] over Steady's server ([GroupsClient]).
///
/// An answer without the server's own `group_not_found` (a `404` for a path
/// it doesn't have yet, a `500`) is a [GroupsServerFailure], so it's never
/// mistaken for "in no group".
class HostedGroupsPushRepository implements GroupsPushRepository {
  /// Creates the repository. `store` is the member repository's own.
  const HostedGroupsPushRepository({
    required this._client,
    required this._store,
  });

  final GroupsClient _client;
  final GroupsCredentialsStore _store;

  @override
  ResultFuture<Unit> turnOn(WaveDevice device) async {
    if (!_client.hasConsent) return const Err(GroupsConsentNotGivenFailure());
    return await _send(GroupsPushWire.on(device), needsConsent: true);
  }

  @override
  ResultFuture<Unit> turnOff(String token) async =>
      switch (await _send(GroupsPushWire.off(token), needsConsent: false)) {
        // No member, or none of their groups left: the server deleted every
        // token with them.
        Err(
          failure: GroupsNotInGroupFailure() ||
              GroupsNotAMemberFailure() ||
              GroupsBannedFailure(),
        ) =>
          const Ok(unit),
        final result => result,
      };

  ResultFuture<Unit> _send(
    Map<String, Object?> json, {
    required bool needsConsent,
  }) async {
    final GroupsCredentials me;
    switch (await _store.read()) {
      case Ok(value: null):
        return const Err(GroupsNotAMemberFailure());
      case Ok(:final value?):
        me = value;
      case Err(:final failure):
        return Err(failure);
    }
    return switch (await _client.send(
      'POST',
      GroupsPushWire.path,
      credentials: me,
      needsConsent: needsConsent,
      json: json,
    )) {
      Ok() => const Ok(unit),
      Err(:final failure) => Err(failure),
    };
  }
}
