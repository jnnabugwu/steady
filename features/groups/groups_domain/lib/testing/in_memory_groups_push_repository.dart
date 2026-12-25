import 'package:failures/failures.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_domain/testing/in_memory_groups_member_repository.dart';
import 'package:groups_domain/testing/in_memory_groups_repository.dart';

/// A [GroupsPushRepository] with its server in memory. It shares its member,
/// groups and consent with [groups]. `groups_data` runs the shared contract
/// against it.
class InMemoryGroupsPushRepository implements GroupsPushRepository {
  /// Creates it over [groups].
  InMemoryGroupsPushRepository(this.groups);

  /// The groups that decide whether a token is kept.
  final InMemoryGroupsRepository groups;

  InMemoryGroupsMemberRepository get _members => groups.members;

  /// Every request that reached the server, in order: `on`, `off`.
  final List<String> calls = [];

  /// Every request's failure while set.
  GroupsFailure? failure;

  final Map<String, Map<String, WaveDevice>> _devices = {};

  /// The devices waves go to now.
  List<WaveDevice> get devices => [
    for (final MapEntry(key: member, value: devices) in _devices.entries)
      if (groups.isInAGroup(member)) ...devices.values,
  ];

  @override
  ResultFuture<Unit> turnOn(WaveDevice device) async {
    if (!_members.consentGiven) {
      return const Err(GroupsConsentNotGivenFailure());
    }
    return await _asMember('on', (me) {
      if (!groups.isInAGroup(me)) return const Err(GroupsNotInGroupFailure());
      (_devices[me] ??= {})[device.token] = device;
      return const Ok(unit);
    });
  }

  @override
  ResultFuture<Unit> turnOff(String token) async {
    final result = await _asMember('off', (me) {
      _devices[me]?.remove(token);
      return const Ok(unit);
    });
    return switch (result) {
      Err(failure: GroupsNotAMemberFailure() || GroupsBannedFailure()) =>
        const Ok(unit),
      _ => result,
    };
  }

  Future<Result<Unit>> _asMember(
    String call,
    Result<Unit> Function(String me) answer,
  ) async {
    final me = (await _members.memberId()).fold((_) => null, (id) => id);
    if (me == null) return const Err(GroupsNotAMemberFailure());
    _members.requests++;
    calls.add(call);
    if (failure ?? _members.requestFailure case final failure?) {
      return Err(failure);
    }
    if (_members.banned.contains(me)) return const Err(GroupsBannedFailure());
    if (!_members.names.containsKey(me)) {
      return const Err(GroupsNotAMemberFailure());
    }
    return answer(me);
  }
}
