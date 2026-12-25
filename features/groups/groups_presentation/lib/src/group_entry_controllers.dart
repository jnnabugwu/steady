import 'dart:async';

import 'package:analytics/analytics.dart';
import 'package:failures/failures.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_presentation/src/my_groups_controller.dart';
import 'package:groups_presentation/src/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'group_entry_controllers.g.dart';

/// "Create group" on the Start a group screen (#410). `null` until a group
/// is started, then that group; an error is always a [GroupsFailure].
///
/// It's two or three requests, and any of them can fail. **Trying again
/// never makes a second member or a second group:** the member is made (or
/// renamed) once per name, and after an answer that never came
/// ([GroupsOfflineFailure], [GroupsServerFailure]) the person's groups are
/// read again first, since the server may have made it.
@riverpod
class StartGroupController extends _$StartGroupController {
  late _Entrant _entrant;

  /// The groups they were in before a start whose answer never came, or
  /// `null` when there was none.
  Set<String>? _before;

  @override
  FutureOr<FriendGroup?> build() {
    _entrant = _Entrant(ref);
    _before = null;
    return null;
  }

  /// Domain event: GroupStarted.
  ///
  /// [mine] is what the screen opened with. Ignored while loading, once
  /// there's a group, or once disposed.
  Future<void> startGroup({
    required String yourName,
    required String groupName,
    required MyGroups mine,
  }) async {
    if (!ref.mounted || state.isLoading || state.value != null) return;
    final analytics = ref.read(analyticsProvider);
    state = const AsyncLoading();
    final result = await _start(yourName.trim(), groupName.trim(), mine);
    if (result is Ok) analytics.record(AnalyticsEvent.groupCreated());
    if (!ref.mounted || result == null) return;
    state = _settled(result);
    if (result is Ok) ref.invalidate(myGroupsProvider);
  }

  Future<Result<FriendGroup>?> _start(
    String yourName,
    String groupName,
    MyGroups mine,
  ) async {
    final repository = ref.read(groupsRepositoryProvider);
    if (_before case final before?) {
      switch (await repository.myGroups()) {
        case Ok(:final value):
          _before = null;
          // Whatever they've typed since, this is the group they started.
          for (final group in value.groups) {
            if (group.youRunIt && !before.contains(group.id)) return Ok(group);
          }
        case Err(failure: GroupsNotAMemberFailure()):
          _before = null;
        case Err(:final failure):
          return Err(failure);
      }
      if (!ref.mounted) return null;
    }
    return await _entrant.asMember(yourName, mine, () async {
      final started = await repository.startGroup(groupName);
      if (started case Err(
        failure: GroupsOfflineFailure() || GroupsServerFailure(),
      )) {
        _before = {for (final group in mine.groups) group.id};
        // Leaving now shows it too, if it was made.
        if (ref.mounted) ref.invalidate(myGroupsProvider);
      }
      return started;
    });
  }
}

/// "Join group" on the Join a group screen (#410). `null` until a group is
/// joined, then that group (also when they were already in it); an error is
/// always a [GroupsFailure].
@riverpod
class JoinGroupController extends _$JoinGroupController {
  late _Entrant _entrant;

  @override
  FutureOr<FriendGroup?> build() {
    _entrant = _Entrant(ref);
    return null;
  }

  /// Domain event: GroupJoined.
  ///
  /// [mine] is what the screen opened with. Text that can't be a code sends
  /// nothing, so a slip doesn't make a member. [fromLink] says an invite link
  /// filled the code in, for the usage event. Ignored while loading, once
  /// there's a group, or once disposed.
  Future<void> joinGroup({
    required String code,
    required String yourName,
    required MyGroups mine,
    bool fromLink = false,
  }) async {
    if (!ref.mounted || state.isLoading || state.value != null) return;
    final analytics = ref.read(analyticsProvider);
    state = const AsyncLoading();
    final result = readGroupInviteCode(code) == null
        ? const Err<FriendGroup>(GroupsInviteInvalidFailure())
        : await _entrant.asMember(
            yourName.trim(),
            mine,
            () => ref.read(groupsRepositoryProvider).joinGroup(code),
          );
    // A code for a group they're already in only opens it.
    if (result case Ok(:final value)
        when !mine.groups.any((group) => group.id == value.id)) {
      analytics.record(
        AnalyticsEvent.groupJoined(
          how: fromLink ? GroupJoinedWith.link : GroupJoinedWith.code,
        ),
      );
    }
    if (!ref.mounted || result == null) return;
    state = _settled(result);
    if (result is Ok) ref.invalidate(myGroupsProvider);
  }
}

AsyncValue<FriendGroup?> _settled(Result<FriendGroup> result) =>
    switch (result) {
      Ok(:final value) => AsyncData(value),
      Err(:final failure) => AsyncError(failure, StackTrace.current),
    };

/// Makes sure the person is a member with the name they typed before they
/// start or join a group.
class _Entrant {
  _Entrant(this._ref);

  final Ref _ref;

  /// The name the server has for them, once this screen has sent one.
  String? _named;

  /// Runs [op] as the member called [name]. `null` once the screen is gone,
  /// so nothing is started for someone who left.
  ///
  /// A name the server already has isn't sent again. A member it no longer
  /// knows is made anew, once.
  Future<Result<FriendGroup>?> asMember(
    String name,
    MyGroups mine,
    ResultFuture<FriendGroup> Function() op,
  ) async {
    if ((_named ?? mine.myName) == name) {
      final done = await op();
      if (done case Err(failure: GroupsNotAMemberFailure())) {
        if (!_ref.mounted) return null;
      } else {
        return done;
      }
    }
    final made = await _ref
        .read(groupsMemberRepositoryProvider)
        .createMember(name);
    if (!_ref.mounted) return null;
    if (made case Err(:final failure)) return Err(failure);
    _named = name;
    return await op();
  }
}
