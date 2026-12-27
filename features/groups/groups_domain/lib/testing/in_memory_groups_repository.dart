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

  /// Holds the next request until completed, when set: lets a test look at a
  /// screen while it's in flight.
  Completer<void>? holdNext;

  /// The next start happens on the server, but its answer never arrives.
  bool loseNextStart = false;

  /// Names the server refuses for a group.
  final Set<String> refusedNames = {};

  /// Every request that reached the server, in order: `list`, `start`,
  /// `join`, `makeInvite`.
  final List<String> calls = [];

  /// The day the person first used Groups, as the server says it (#474).
  DateTime? memberSince;

  final List<InMemoryGroup> _groups = [];
  final Map<String, GroupInvite> _kept = {};
  Completer<void>? _looking;
  var _groupsMade = 0;
  var _codesMade = 0;

  /// The names of every group on the server.
  List<String> get groupNames => [for (final g in _groups) g.name];

  /// The groups this iPhone has a code for.
  Set<String> get keptCodes => _kept.keys.toSet();

  /// The groups the person was taken out of for being away, until they've
  /// been told.
  final List<LeftGroup> leftGroups = [];

  /// Changes the name of [memberId] after a report, until they choose
  /// another.
  void resetName(String memberId) {
    members.names[memberId] = _resetName;
    _nameReset = memberId;
  }

  static const _resetName = 'Friend';
  String? _nameReset;

  /// The group on the server called [groupId], or `null`.
  InMemoryGroup? onServer(String groupId) =>
      _groups.where((g) => g.id == groupId).firstOrNull;

  /// The groups on the server that [memberId] is in.
  Iterable<InMemoryGroup> inGroups(String memberId) =>
      _groups.where((g) => g.members.contains(memberId));

  /// [memberId] goes from [groupId], as the server does it: whoever runs it
  /// hands it on, which turns off the code, and the last one out deletes it.
  void goes(String groupId, String memberId) {
    final group = onServer(groupId);
    if (group == null) return;
    final ranIt = group.runner == memberId;
    group.members.remove(memberId);
    if (group.members.isEmpty) {
      _groups.remove(group);
    } else if (ranIt) {
      group
        ..runner = group.nextMemberId ?? group.members.first
        ..tookOver = true
        ..nextMemberId = null
        ..invite = null;
    }
    if (group.nextMemberId == memberId) group.nextMemberId = null;
  }

  /// The clean-up takes the person out of [groupId] for being away.
  void takeOutForBeingAway(String groupId, String memberId) {
    final group = onServer(groupId)!;
    leftGroups.add(
      LeftGroup(
        id: groupId,
        name: group.name,
        inactiveMonths: group.inactiveMonths,
      ),
    );
    goes(groupId, memberId);
  }

  /// This iPhone forgets its copy of the group's code.
  void forgetKeptCode(String groupId) => _kept.remove(groupId);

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
    goes(groupId, memberId);
    onServer(groupId)?.invite = null;
  }

  /// Whether [memberId] is in any group.
  bool isInAGroup(String memberId) =>
      _groups.any((g) => g.members.contains(memberId));

  /// The group's code stops working: expired or turned off.
  void endInvite(String groupId) =>
      _groups.singleWhere((g) => g.id == groupId).invite = null;

  /// This iPhone loses its copies of the codes, as on another iPhone.
  void forgetKeptCodes() => _kept.clear();

  @override
  ResultFuture<MyGroups> myGroups() async {
    final id = await _me();
    if (id == null) return const Ok(MyGroups());
    final mine = await request('list', (me) => Ok(_list(me)));
    // A code that can't work any more isn't kept, as in the real one.
    switch (mine) {
      case Ok(:final value):
        _kept.removeWhere(
          (id, kept) =>
              value.byId(id)?.running?.inviteExpiresAt != kept.expiresAt,
        );
      case Err(failure: GroupsNotAMemberFailure() || GroupsBannedFailure()):
        _kept.clear();
      case Err():
        break;
    }
    return mine;
  }

  @override
  ResultFuture<FriendGroup> startGroup(String name) => request('start', (me) {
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
    return Ok(view(group, me));
  });

  @override
  ResultFuture<FriendGroup> joinGroup(String code) async {
    if (!members.consentGiven) return const Err(GroupsConsentNotGivenFailure());
    final read = readGroupInviteCode(code);
    if (read == null) return const Err(GroupsInviteInvalidFailure());
    return await request('join', (me) {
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
        leftGroups.removeWhere((left) => left.id == group.id);
      }
      return Ok(view(group, me));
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
    final works = await request<DateTime?>('list', (me) {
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
      request('makeInvite', (me) {
        final group = _groups
            .where((g) => g.id == groupId && g.members.contains(me))
            .firstOrNull;
        if (group == null) return const Err(GroupsNotInGroupFailure());
        if (group.runner != me) {
          return const Err(GroupsNotRunnerFailure());
        }
        _newCode(group);
        return Ok(_kept[groupId] = group.invite!);
      });

  Future<String?> _me() async => switch (await members.memberId()) {
    Ok(:final value) => value,
    Err() => null,
  };

  /// Answers one request called [call] as the person's member, once they've
  /// agreed and the server knows them.
  Future<Result<T>> request<T>(
    String call,
    Result<T> Function(String me) answer,
  ) async {
    if (!members.consentGiven) return const Err(GroupsConsentNotGivenFailure());
    final me = await _me();
    if (me == null) return const Err(GroupsNotAMemberFailure());
    members.requests++;
    calls.add(call);
    if (holdNext case final hold?) {
      holdNext = null;
      await hold.future;
    }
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

  bool _atLimit(String me) => inGroups(me).length >= groupLimit;

  InMemoryGroup _make(String name) {
    final group = InMemoryGroup('group-${++_groupsMade}', name);
    _groups.add(group);
    return group;
  }

  String _newCode(InMemoryGroup group) {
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
    nameReset: _nameReset == me && members.names[me] == _resetName,
    leftGroups: [...leftGroups],
    memberSince: memberSince,
    groups: [for (final g in inGroups(me)) view(g, me)],
  );

  /// [group] as [me] sees it.
  FriendGroup view(InMemoryGroup group, String me) {
    final youRunIt = group.runner == me;
    return FriendGroup(
      id: group.id,
      name: group.name,
      youRunIt: youRunIt,
      inactiveMonths: group.inactiveMonths,
      members: [
        for (final id in group.members)
          GroupMember(
            id: id,
            name: members.names[id] ?? '',
            runsGroup: id == group.runner,
          ),
      ],
      running: youRunIt
          ? GroupRunning(
              inviteExpiresAt: group.invite?.expiresAt,
              nextMemberId: group.nextMemberId,
              tookOver: group.tookOver,
              nameReset: group.nameReset,
            )
          : null,
    );
  }
}

/// A group on the server. The first of [members] runs it until it's handed
/// on.
class InMemoryGroup {
  /// Creates one with nobody in it.
  InMemoryGroup(this.id, this.name);

  /// Its random ID.
  final String id;

  /// Its name.
  String name;

  /// Who's in it, longest-standing first.
  final List<String> members = [];

  /// Who runs it.
  String get runner => _runner ?? members.first;
  set runner(String memberId) => _runner = memberId;
  String? _runner;

  /// The working code.
  GroupInvite? invite;

  /// How many months away takes someone out.
  int inactiveMonths = 2;

  /// Who was picked to take over.
  String? nextMemberId;

  /// Whether whoever runs it hasn't been told they took over.
  bool tookOver = false;

  /// Whether its name was changed after a report.
  bool nameReset = false;

  /// How many people each number of months would take out now.
  Map<int, int> away = {};
}
