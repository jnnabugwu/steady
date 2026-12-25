import 'package:failures/failures.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_domain/testing/in_memory_groups_repository.dart';

/// A [GroupsManageRepository] on the same in-memory server as [groups], for
/// tests of anything built on it. `groups_data` runs the shared contract
/// against it, so it answers as the real one does.
class InMemoryGroupsManageRepository implements GroupsManageRepository {
  /// Creates it over [groups].
  InMemoryGroupsManageRepository(this.groups);

  /// The person's groups, and the server they're on.
  final InMemoryGroupsRepository groups;

  /// Every report the server stored: what it's about and why.
  /// The same one again stores nothing.
  final Set<(String about, GroupReportReason reason)> reports = {};

  @override
  ResultFuture<FriendGroup> renameGroup(String groupId, String name) =>
      _change('renameGroup', groupId, (group) {
        final trimmed = name.trim();
        if (trimmed.isEmpty ||
            trimmed.runes.length > groupNameMaxLength ||
            groups.refusedNames.contains(trimmed)) {
          return const GroupsInvalidGroupNameFailure();
        }
        group
          ..name = trimmed
          ..nameReset = false;
        return null;
      });

  @override
  ResultFuture<FriendGroup> setInactiveMonths(
    String groupId,
    int months, {
    int? confirmedLeaving,
  }) => _change('setInactiveMonths', groupId, (group) {
    final wouldLeave = group.away[months] ?? 0;
    if (months < group.inactiveMonths && wouldLeave > (confirmedLeaving ?? 0)) {
      return GroupsConfirmInactivityFailure(wouldLeave: wouldLeave);
    }
    group.inactiveMonths = months;
    return null;
  });

  @override
  ResultFuture<FriendGroup> setNextMember(String groupId, String? memberId) =>
      _change('setNextMember', groupId, (group) {
        if (memberId != null && !group.members.contains(memberId)) {
          return const GroupsMemberGoneFailure();
        }
        group.nextMemberId = memberId;
        return null;
      });

  @override
  ResultFuture<Unit> turnOffInvite(String groupId) => _done(
    _change('turnOffInvite', groupId, (group) {
      group.invite = null;
      groups.forgetKeptCode(groupId);
      return null;
    }),
  );

  @override
  ResultFuture<Unit> removeMember(String groupId, String memberId) => _done(
    _change('removeMember', groupId, (group) {
      if (!group.members.contains(memberId)) {
        return const GroupsMemberGoneFailure();
      }
      groups
        ..takeOut(groupId, memberId)
        ..forgetKeptCode(groupId);
      return null;
    }),
  );

  @override
  ResultFuture<Unit> leaveGroup(String groupId) =>
      groups.request('leaveGroup', (me) {
        final group = groups.onServer(groupId);
        if (group != null && group.members.contains(me)) {
          groups.goes(groupId, me);
        }
        groups.forgetKeptCode(groupId);
        return const Ok(unit);
      });

  @override
  ResultFuture<Unit> reportMember(String memberId, GroupReportReason reason) =>
      groups.request('reportMember', (me) {
        final together = groups
            .inGroups(me)
            .any((group) => group.members.contains(memberId));
        if (!together || memberId == me) {
          return const Err(GroupsMemberGoneFailure());
        }
        reports.add((memberId, reason));
        return const Ok(unit);
      });

  @override
  ResultFuture<Unit> reportGroup(String groupId, GroupReportReason reason) =>
      groups.request('reportGroup', (me) {
        if (!groups.inGroups(me).any((group) => group.id == groupId)) {
          return const Err(GroupsNotInGroupFailure());
        }
        reports.add((groupId, reason));
        return const Ok(unit);
      });

  @override
  ResultFuture<Unit> markTookOverSeen(String groupId) => _done(
    _change('markTookOverSeen', groupId, (group) {
      group.tookOver = false;
      return null;
    }),
  );

  @override
  ResultFuture<Unit> markLeftSeen(String groupId) =>
      groups.request('markLeftSeen', (me) {
        groups.leftGroups.removeWhere((left) => left.id == groupId);
        return const Ok(unit);
      });

  /// Runs [change] on a group the person runs, unless it says why not.
  ResultFuture<FriendGroup> _change(
    String call,
    String groupId,
    GroupsFailure? Function(InMemoryGroup group) change,
  ) => groups.request(call, (me) {
    final group = groups.inGroups(me).where((g) => g.id == groupId).firstOrNull;
    if (group == null) return const Err(GroupsNotInGroupFailure());
    if (group.runner != me) return const Err(GroupsNotRunnerFailure());
    if (change(group) case final failure?) return Err(failure);
    return Ok(groups.view(group, me));
  });

  static ResultFuture<Unit> _done(ResultFuture<FriendGroup> changed) async =>
      switch (await changed) {
        Ok() => const Ok(unit),
        Err(:final failure) => Err(failure),
      };
}
