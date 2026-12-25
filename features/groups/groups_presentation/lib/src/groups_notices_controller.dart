import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_presentation/src/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'groups_notices_controller.g.dart';

/// What the person has already been told about their groups, and the groups
/// that are gone since they were last read ([GroupsNotices]).
@immutable
class GroupsNoticesState {
  /// Creates the state.
  const GroupsNoticesState({
    this.leftTold = const {},
    this.tookOverTold = const {},
    this.gone = const {},
  });

  /// Groups they've been told they were taken out of for being away.
  final Set<String> leftTold;

  /// Groups they've been told they run now.
  final Set<String> tookOverTold;

  /// Groups they're no longer in and haven't been told about: ID to name.
  /// Why is never said, because the server doesn't say it.
  final Map<String, String> gone;
}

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
      leftTold: {...state.leftTold, groupId},
      tookOverTold: state.tookOverTold,
      gone: state.gone,
    );
    unawaited(ref.read(groupsManageRepositoryProvider).markLeftSeen(groupId));
  }

  /// Domain event: TookOverNoticeRead.
  void tookOverNoticeRead(String groupId) {
    state = GroupsNoticesState(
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
