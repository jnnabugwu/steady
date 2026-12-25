import 'dart:async';

import 'package:failures/failures.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_domain/testing/in_memory_groups_member_repository.dart';

/// A [GroupsRepository] with its server in memory, for tests of anything
/// built on it. It shares its member, consent, bans and request failures
/// with [members], as the real two share a server. `groups_data` runs the
/// shared contract against it, so it answers as the real one does.
class InMemoryGroupsRepository implements GroupsRepository {
  /// Creates it over [members].
  InMemoryGroupsRepository(this.members, {this.groupLimit = 3});

  /// Who the person is.
  final InMemoryGroupsMemberRepository members;

  /// The server's limit.
  int groupLimit;

  /// How many people fit in a group.
  static const int groupSize = 8;

  /// The next request's failure (consumed by one request); unlike
  /// `members.requestFailure`, only for the requests here.
  GroupsFailure? failNext;

  /// The next start happens on the server, but its answer never arrives.
  bool loseNextStart = false;

  /// Names the server refuses for a group.
  final Set<String> refusedNames = {};

  /// Every request that reached the server, in order: `list`, `start`,
  /// `join`, `makeInvite`.
  final List<String> calls = [];

  final List<_Group> _groups = [];
  final Map<String, GroupInvite> _kept = {};
  Completer<void>? _looking;
  var _groupsMade = 0;
  var _codesMade = 0;

  /// The names of every group on the server.
  List<String> get groupNames => [for (final g in _groups) g.name];

  /// Who's in [groupId], longest-standing first; empty with no such group.
  List<String> membersOf(String groupId) => [
    for (final g in _groups)
      if (g.id == groupId) ...g.members,
  ];

  /// The groups [memberId] is in.
  List<String> groupsOf(String memberId) => [
    for (final g in _groups)
      if (g.members.contains(memberId)) g.id,
  ];

  /// Someone else's group called [name] with [people] in it, the first of
  /// whom runs it. Returns a code that opens it.
  String addFriendsGroup(String name, {List<String> people = const ['Sam']}) {
    final group = _make(name);
    for (final (i, person) in people.indexed) {
      final id = 'friend-${group.id}-$i';
      members.names[id] = person;
      group.members.add(id);
    }
    return _newCode(group);
  }

  /// Someone called [name] joins the group [groupId].
  void friendJoins(String groupId, String name) {
    final id = 'friend-$groupId-$name';
    members.names[id] = name;
    _groups.singleWhere((g) => g.id == groupId).members.add(id);
  }

  /// Takes [memberId] out of [groupId]; it passes to the next person, and
  /// its code stops working.
  void takeOut(String groupId, String memberId) {
    _groups.singleWhere((g) => g.id == groupId)
      ..members.remove(memberId)
      ..invite = null;
  }

  /// The group's code stops working: expired or turned off.
  void endInvite(String groupId) =>
      _groups.singleWhere((g) => g.id == groupId).invite = null;

  /// This iPhone loses its copies of the codes, as on another iPhone.
  void forgetKeptCodes() => _kept.clear();

  @override
  ResultFuture<MyGroups> myGroups() async {
    final id = await _me();
    if (id == null) return const Ok(MyGroups());
    return await _request('list', (me) => Ok(_list(me)));
  }

  @override
  ResultFuture<FriendGroup> startGroup(String name) => _request('start', (me) {
    final trimmed = name.trim();
    if (trimmed.isEmpty ||
        trimmed.runes.length > groupNameMaxLength ||
        refusedNames.contains(trimmed)) {
      return const Err(GroupsInvalidGroupNameFailure());
    }
    if (_atLimit(me)) return Err(GroupsLimitFailure(groupLimit: groupLimit));
    final group = _make(trimmed)..members.add(me);
    if (loseNextStart) {
      loseNextStart = false;
      return const Err(GroupsOfflineFailure());
    }
    return Ok(_view(group, me));
  });

  @override
  ResultFuture<FriendGroup> joinGroup(String code) async {
    if (!members.consentGiven) return const Err(GroupsConsentNotGivenFailure());
    final read = readGroupInviteCode(code);
    if (read == null) return const Err(GroupsInviteInvalidFailure());
    return await _request('join', (me) {
      final group = _groups.where((g) => g.invite?.code == read).firstOrNull;
      if (group == null) return const Err(GroupsInviteInvalidFailure());
      if (!group.members.contains(me)) {
        if (_atLimit(me)) {
          return Err(GroupsLimitFailure(groupLimit: groupLimit));
        }
        if (group.members.length >= groupSize) {
          return const Err(GroupsGroupFullFailure());
        }
        group.members.add(me);
      }
      return Ok(_view(group, me));
    });
  }

  // One look at a time, as in the real one: two can't make two codes.
  @override
  ResultFuture<GroupInvite> invite(String groupId) async {
    while (_looking != null) {
      await _looking!.future;
    }
    final looking = _looking = Completer<void>();
    try {
      return await _invite(groupId);
    } finally {
      _looking = null;
      looking.complete();
    }
  }

  ResultFuture<GroupInvite> _invite(String groupId) async {
    final works = await _request<DateTime?>('list', (me) {
      final group = _list(me).byId(groupId);
      if (group == null) return const Err(GroupsNotInGroupFailure());
      if (!group.youRunIt) return const Err(GroupsNotRunnerFailure());
      return Ok(group.running?.inviteExpiresAt);
    });
    switch (works) {
      case Err(:final failure):
        return Err(failure);
      case Ok(value: null):
        return await makeInvite(groupId);
      case Ok(:final value):
        final kept = _kept[groupId];
        return kept != null && kept.expiresAt == value
            ? Ok(kept)
            : const Err(GroupsInviteElsewhereFailure());
    }
  }

  @override
  ResultFuture<GroupInvite> makeInvite(String groupId) =>
      _request('makeInvite', (me) {
        final group = _groups
            .where((g) => g.id == groupId && g.members.contains(me))
            .firstOrNull;
        if (group == null) return const Err(GroupsNotInGroupFailure());
        if (group.members.first != me) {
          return const Err(GroupsNotRunnerFailure());
        }
        _newCode(group);
        return Ok(_kept[groupId] = group.invite!);
      });

  Future<String?> _me() async => switch (await members.memberId()) {
    Ok(:final value) => value,
    Err() => null,
  };

  Future<Result<T>> _request<T>(
    String call,
    Result<T> Function(String me) answer,
  ) async {
    if (!members.consentGiven) return const Err(GroupsConsentNotGivenFailure());
    final me = await _me();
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

  bool _atLimit(String me) =>
      _groups.where((g) => g.members.contains(me)).length >= groupLimit;

  _Group _make(String name) {
    final group = _Group('group-${++_groupsMade}', name);
    _groups.add(group);
    return group;
  }

  String _newCode(_Group group) {
    // Eight characters a code can have, different every time.
    final code = '${++_codesMade}'
        .padLeft(groupInviteCodeLength, '0')
        .split('')
        .map((digit) => 'KQMXRDACEF'[int.parse(digit)])
        .join();
    group.invite = GroupInvite(
      groupId: group.id,
      code: code,
      expiresAt: DateTime.now().toUtc().add(
        Duration(days: 7, seconds: _codesMade),
      ),
    );
    return code;
  }

  MyGroups _list(String me) => MyGroups(
    memberId: me,
    groupLimit: groupLimit,
    groups: [
      for (final g in _groups)
        if (g.members.contains(me)) _view(g, me),
    ],
  );

  FriendGroup _view(_Group group, String me) {
    final youRunIt = group.members.first == me;
    return FriendGroup(
      id: group.id,
      name: group.name,
      youRunIt: youRunIt,
      inactiveMonths: 2,
      members: [
        for (final id in group.members)
          GroupMember(
            id: id,
            name: members.names[id] ?? '',
            runsGroup: id == group.members.first,
          ),
      ],
      running: youRunIt
          ? GroupRunning(inviteExpiresAt: group.invite?.expiresAt)
          : null,
    );
  }
}

/// A group on the server. The first of [members] runs it.
class _Group {
  _Group(this.id, this.name);

  final String id;
  final String name;
  final List<String> members = [];
  GroupInvite? invite;
}
