import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_presentation/src/groups_manage_copy.dart';
import 'package:groups_presentation/src/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'groups_notices_controller.g.dart';

/// What the person has already been told about their groups, and the groups
/// that are gone since they were last read ([GroupsNotices]).
@immutable
class GroupsNoticesState {
  /// Creates the state.
  const GroupsNoticesState({
    this.mine,
    this.leftTold = const {},
    this.tookOverTold = const {},
    this.gone = const {},
  });

  /// Their groups when last read, or `null` before that.
  final MyGroups? mine;

  /// Groups they've been told they were taken out of for being away.
  final Set<String> leftTold;

  /// Groups they've been told they run now.
  final Set<String> tookOverTold;

  /// Groups they're no longer in and haven't been told about: ID to name.
  /// Why is never said, because the server doesn't say it.
  final Map<String, String> gone;
}

/// What a notice about a group says.
enum GroupNoticeKind {
  /// Taken out for being away.
  left,

  /// No longer in it; why isn't known.
  gone,

  /// Their own name was changed after a report.
  nameReset,

  /// They run it now.
  tookOver,

  /// Its name was changed after a report.
  groupNameReset,
}

/// One notice about the person's groups: what the top of the Groups tab and
/// the notification center (#480) both say, never who did it.
@immutable
class GroupNotice {
  /// Creates it.
  const GroupNotice({
    required this.kind,
    required this.text,
    this.groupId,
    this.groupName,
  });

  /// What it says.
  final GroupNoticeKind kind;

  /// Its words.
  final String text;

  /// The group it's about. For [GroupNoticeKind.nameReset], one to choose a
  /// new name in, or `null` in no group.
  final String? groupId;

  /// That group's name, or `null` when it's about the person's own.
  final String? groupName;
}

/// The notices about [mine] not read yet, going by [told].
List<GroupNotice> groupNoticesFor(MyGroups mine, GroupsNoticesState told) => [
  for (final left in mine.leftGroups)
    if (!told.leftTold.contains(left.id))
      GroupNotice(
        kind: GroupNoticeKind.left,
        groupId: left.id,
        groupName: left.name,
        text: GroupsManageCopy.leftForBeingAway(left.inactiveMonths),
      ),
  for (final MapEntry(key: id, value: name) in told.gone.entries)
    GroupNotice(
      kind: GroupNoticeKind.gone,
      groupId: id,
      groupName: name,
      text: const GroupsNotInGroupFailure().message,
    ),
  if (mine.nameReset)
    GroupNotice(
      kind: GroupNoticeKind.nameReset,
      groupId: mine.groups.firstOrNull?.id,
      text: GroupsManageCopy.nameReset,
    ),
  for (final group in mine.groups)
    if (group.running case final running?) ...[
      if (running.tookOver && !told.tookOverTold.contains(group.id))
        GroupNotice(
          kind: GroupNoticeKind.tookOver,
          groupId: group.id,
          groupName: group.name,
          text: GroupsManageCopy.tookOver,
        ),
      if (running.nameReset)
        GroupNotice(
          kind: GroupNoticeKind.groupNameReset,
          groupId: group.id,
          groupName: group.name,
          text: GroupsManageCopy.groupNameReset,
        ),
    ],
];

/// Which of the notices about their groups the person has read (#412).
///
/// The server remembers two of them, being taken out for being away and
/// taking a group over, until it's told they were read. If that can't be
/// sent, the notice stays away until Steady is opened afresh, and is then
/// shown again. The server says nothing about a group someone took them out
/// of, so that one is only noticed while Steady is open: a group that was
/// there and isn't.
///
/// `keepAlive`: what they've read, for as long as the app is open.
@Riverpod(keepAlive: true)
class GroupsNotices extends _$GroupsNotices {
  /// Their groups when last read: ID to name.
  Map<String, String> _known = const {};

  /// Groups they left themselves.
  final Set<String> _leftByChoice = {};

  @override
  GroupsNoticesState build() => const GroupsNoticesState();

  /// Domain event: GroupsRead.
  ///
  /// [saidAlready] is a group the screen itself says they're not in.
  void groupsRead(MyGroups mine, {String? saidAlready}) {
    final now = {for (final group in mine.groups) group.id: group.name};
    final left = {for (final group in mine.leftGroups) group.id};
    final gone =
        {
          // With no member there's nothing to be told about.
          if (mine.memberId != null) ...{...state.gone, ..._known},
        }..removeWhere(
          (id, _) =>
              now.containsKey(id) ||
              left.contains(id) ||
              _leftByChoice.contains(id) ||
              id == saidAlready,
        );
    _known = now;
    _leftByChoice.removeWhere(now.containsKey);
    state = GroupsNoticesState(
      mine: mine,
      // The server has heard. If it happens again, it's said again.
      leftTold: state.leftTold.intersection(left),
      tookOverTold: state.tookOverTold.intersection({
        for (final group in mine.groups)
          if (group.running?.tookOver ?? false) group.id,
      }),
      gone: gone,
    );
  }

  /// Domain event: LeftGroupNoticeRead.
  void leftNoticeRead(String groupId) {
    state = GroupsNoticesState(
      mine: state.mine,
      leftTold: {...state.leftTold, groupId},
      tookOverTold: state.tookOverTold,
      gone: state.gone,
    );
    unawaited(ref.read(groupsManageRepositoryProvider).markLeftSeen(groupId));
  }

  /// Domain event: TookOverNoticeRead.
  void tookOverNoticeRead(String groupId) {
    state = GroupsNoticesState(
      mine: state.mine,
      leftTold: state.leftTold,
      tookOverTold: {...state.tookOverTold, groupId},
      gone: state.gone,
    );
    unawaited(
      ref.read(groupsManageRepositoryProvider).markTookOverSeen(groupId),
    );
  }

  /// Domain event: GoneNoticeRead.
  void goneNoticeRead(String groupId) {
    state = GroupsNoticesState(
      mine: state.mine,
      leftTold: state.leftTold,
      tookOverTold: state.tookOverTold,
      gone: {...state.gone}..remove(groupId),
    );
  }

  /// Domain event: GroupLeft. Nobody needs telling what they just did.
  void groupLeft(String groupId) => _leftByChoice.add(groupId);

  /// Domain event: GroupDataDeleted.
  void groupDataDeleted() {
    _known = const {};
    _leftByChoice.clear();
    state = const GroupsNoticesState();
  }
}
