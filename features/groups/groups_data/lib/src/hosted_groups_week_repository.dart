import 'package:failures/failures.dart';
import 'package:groups_data/src/groups_client.dart';
import 'package:groups_data/src/groups_credentials.dart';
import 'package:groups_data/src/groups_week_wire.dart';
import 'package:groups_data/src/groups_wire.dart';
import 'package:groups_domain/groups_domain.dart';

/// [GroupsWeekRepository] over Steady's server ([GroupsClient]), with the
/// member's credentials from [GroupsCredentialsStore]. Everything is safe to
/// repeat, so nothing is queued here.
class HostedGroupsWeekRepository implements GroupsWeekRepository {
  /// Creates the repository. `store` is the member repository's own.
  HostedGroupsWeekRepository({required this._client, required this._store});

  final GroupsClient _client;
  final GroupsCredentialsStore _store;

  @override
  ResultFuture<Unit> sendWeek(StoneWeek week) => _send(
    'PUT',
    GroupsWeekWire.stonesPath,
    json: stoneWeekToJson(week),
    parse: (_) => unit,
  );

  @override
  ResultFuture<GroupWeek> week(String groupId, DateTime start) => _send(
    'POST',
    GroupsWeekWire.weekPath,
    json: {'groupId': groupId, 'start': groupsDay(start)},
    parse: groupWeekFromJson,
  );

  @override
  ResultFuture<Unit> wave(String memberId, DateTime day, {WaveExtra? extra}) =>
      _send(
        'POST',
        GroupsWeekWire.wavesPath,
        json: {'memberId': memberId, 'day': groupsDay(day), 'with': ?extra?.id},
        parse: (_) => unit,
      );

  @override
  ResultFuture<List<GroupWave>> waves(DateTime day) => _send(
    'GET',
    GroupsWeekWire.wavesPath,
    query: {GroupsWeekWire.dayParameter: groupsDay(day)},
    parse: (json) => groupWavesFromJson(json, day),
  );

  /// Without consent, not even the Keychain is read.
  ResultFuture<T> _send<T extends Object>(
    String method,
    String path, {
    required T? Function(Map<String, Object?> json) parse,
    Map<String, Object?>? json,
    Map<String, String>? query,
  }) async {
    if (!_client.hasConsent) return const Err(GroupsConsentNotGivenFailure());
    final GroupsCredentials me;
    switch (await _store.read()) {
      case Ok(value: null):
        return const Err(GroupsNotAMemberFailure());
      case Ok(:final value?):
        me = value;
      case Err(:final failure):
        return Err(failure);
    }
    final Map<String, Object?> answer;
    switch (await _client.send(
      method,
      path,
      credentials: me,
      needsConsent: true,
      json: json,
      query: query,
    )) {
      case Ok(:final value):
        answer = value;
      case Err(:final failure):
        return Err(failure);
    }
    final parsed = parse(answer);
    if (parsed == null) {
      return const Err(
        GroupsServerFailure(cause: 'malformed stones or waves answer'),
      );
    }
    return Ok(parsed);
  }
}
