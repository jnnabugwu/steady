import 'dart:async';

import 'package:failures/failures.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_domain/testing/in_memory_groups_repository.dart';

/// A [GroupsWeekRepository] with its server in memory, over the same people
/// and groups as [groups]. `groups_data` runs the shared contract against
/// it, so it answers as the real one does.
class InMemoryGroupsWeekRepository implements GroupsWeekRepository {
  /// Creates it over [groups].
  InMemoryGroupsWeekRepository(this.groups);

  /// The groups, and through them the members.
  final InMemoryGroupsRepository groups;

  /// The next request's failure (consumed by one request).
  GroupsFailure? failNext;

  /// Held by every wave until completed, when set.
  Completer<void>? holdWaves;

  /// Every request that reached the server, in order: `sendWeek`, `week`,
  /// `wave`, `waves`.
  final List<String> calls = [];

  /// Every week that was sent.
  final List<StoneWeek> sent = [];

  /// Member ID to their stones, on every day.
  final Map<String, Map<DateTime, GroupStone>> stones = {};

  /// When someone joined a group: no week from before that one shows. Not
  /// said, their stones aren't cut off.
  final Map<({String groupId, String memberId}), DateTime> joinedOn = {};

  final Map<({String from, String to, DateTime day}), WaveExtra?> _waves = {};

  /// Friend [from] waves at [to] on [day], with [extra].
  void friendWaves({
    required String from,
    required String to,
    required DateTime day,
    WaveExtra? extra,
  }) => _waves[(from: from, to: to, day: day)] = extra;

  /// How many different waves were sent by [memberId].
  int wavesFrom(String memberId) =>
      _waves.keys.where((w) => w.from == memberId).length;

  /// What [from]'s wave at [to] on [day] carried.
  WaveExtra? sentWith({
    required String from,
    required String to,
    required DateTime day,
  }) => _waves[(from: from, to: to, day: day)];

  @override
  ResultFuture<Unit> sendWeek(StoneWeek week) => _request('sendWeek', (me) {
    if (groups.groupsOf(me).isEmpty) {
      return const Err(GroupsNotInGroupFailure());
    }
    sent.add(week);
    final end = _plus(week.start, 7);
    stones[me] = {
      for (final MapEntry(key: day, value: stone)
          in (stones[me] ?? const <DateTime, GroupStone>{}).entries)
        if (day.isBefore(week.start) || !day.isBefore(end)) day: stone,
      ...week.stones,
    };
    return const Ok(unit);
  });

  @override
  ResultFuture<GroupWeek> week(String groupId, DateTime start) => _request(
    'week',
    (me) {
      final people = groups.membersOf(groupId);
      if (!people.contains(me)) return const Err(GroupsNotInGroupFailure());
      final end = _plus(start, 7);
      return Ok(
        GroupWeek(
          start: start,
          people: [
            for (final id in people)
              PersonWeek(
                memberId: id,
                name: groups.members.names[id] ?? '',
                stones: {
                  for (final MapEntry(key: day, value: stone)
                      in (stones[id] ?? const <DateTime, GroupStone>{}).entries)
                    if (!day.isBefore(start) &&
                        day.isBefore(end) &&
                        !day.isBefore(_shownFrom(groupId, id) ?? start))
                      day: stone,
                },
              ),
          ],
        ),
      );
    },
  );

  @override
  ResultFuture<Unit> wave(
    String memberId,
    DateTime day, {
    WaveExtra? extra,
  }) async {
    if (holdWaves case final hold?) await hold.future;
    return await _request('wave', (me) {
      if (memberId == me || _shared(me, memberId).isEmpty) {
        return const Err(GroupsMemberGoneFailure());
      }
      // The first one that day stays.
      _waves.putIfAbsent((from: me, to: memberId, day: day), () => extra);
      return const Ok(unit);
    });
  }

  @override
  ResultFuture<List<GroupWave>> waves(DateTime day) => _request(
    'waves',
    (me) => Ok([
      for (final MapEntry(key: wave, value: extra) in _waves.entries)
        if (wave.to == me && wave.day == day)
          if (_shared(me, wave.from) case final shared when shared.isNotEmpty)
            GroupWave(
              memberId: wave.from,
              name: groups.members.names[wave.from] ?? '',
              groupIds: shared,
              day: day,
              extra: extra,
            ),
    ]),
  );

  /// The Friday of the week [id] joined in.
  DateTime? _shownFrom(String groupId, String id) =>
      switch (joinedOn[(groupId: groupId, memberId: id)]) {
        final day? => _plus(day, -((day.weekday - DateTime.friday) % 7)),
        null => null,
      };

  List<String> _shared(String me, String other) => [
    for (final id in groups.groupsOf(me))
      if (groups.membersOf(id).contains(other)) id,
  ];

  static DateTime _plus(DateTime day, int days) =>
      DateTime(day.year, day.month, day.day + days);

  Future<Result<T>> _request<T>(
    String call,
    Result<T> Function(String me) answer,
  ) async {
    final members = groups.members;
    if (!members.consentGiven) return const Err(GroupsConsentNotGivenFailure());
    final me = (await members.memberId()).fold((_) => null, (id) => id);
    if (me == null) return const Err(GroupsNotAMemberFailure());
    members.requests++;
    calls.add(call);
    if (failNext case final failure?) {
      failNext = null;
      return Err(failure);
    }
    if (members.requestFailure case final failure?) return Err(failure);
    if (members.banned.contains(me)) {
      return const Err(GroupsBannedFailure(appealCode: 'K7QM-2XRD'));
    }
    if (!members.names.containsKey(me)) {
      return const Err(GroupsNotAMemberFailure());
    }
    return answer(me);
  }
}

/// A [GroupsWeekNotesStore] in memory.
class InMemoryGroupsWeekNotesStore implements GroupsWeekNotesStore {
  /// What's kept.
  GroupsWeekNotes notes = const GroupsWeekNotes();

  /// The failure of everything, while set.
  Failure? failure;

  @override
  ResultFuture<GroupsWeekNotes> read() async =>
      failure == null ? Ok(notes) : Err(failure!);

  @override
  ResultFuture<GroupsWeekNotes> update(
    GroupsWeekNotes Function(GroupsWeekNotes notes) change,
  ) async => failure == null ? Ok(notes = change(notes)) : Err(failure!);

  @override
  ResultFuture<Unit> clear() async {
    if (failure case final failure?) return Err(failure);
    notes = const GroupsWeekNotes();
    return const Ok(unit);
  }
}
