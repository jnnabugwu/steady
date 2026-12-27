import 'package:freezed_annotation/freezed_annotation.dart';

part 'friend_group.freezed.dart';

/// The longest group name the server takes, in Unicode code points.
const int groupNameMaxLength = 40;

/// One person in a [FriendGroup].
@freezed
abstract class GroupMember with _$GroupMember {
  /// Creates a member.
  const factory GroupMember({
    /// Their random member ID. Never shown, logged or recorded.
    required String id,

    /// The name they chose.
    required String name,

    /// Whether they run the group.
    required bool runsGroup,
  }) = _GroupMember;
}

/// What only whoever runs a [FriendGroup] is told about it.
@freezed
abstract class GroupRunning with _$GroupRunning {
  /// Creates it.
  const factory GroupRunning({
    /// When the group's invite code stops working, or `null` with none that
    /// works. The server never says the code itself again.
    DateTime? inviteExpiresAt,

    /// Who takes over if they go, or `null` for no choice.
    String? nextMemberId,

    /// Whether they took the group over and haven't been told yet.
    @Default(false) bool tookOver,

    /// Whether the group's name was changed to "Group" after a report. A new
    /// name ends it.
    @Default(false) bool nameReset,
  }) = _GroupRunning;
}

/// A small private group of friends, as one of its members sees it.
@freezed
abstract class FriendGroup with _$FriendGroup {
  /// Creates a group.
  const factory FriendGroup({
    /// Its random ID.
    required String id,

    /// Its name.
    required String name,

    /// Whether the person asking runs it.
    required bool youRunIt,

    /// How many months without opening Steady takes someone out.
    required int inactiveMonths,

    /// Everyone in it, longest-standing first.
    required List<GroupMember> members,

    /// Only when [youRunIt].
    GroupRunning? running,
  }) = _FriendGroup;
}

/// A group the person was taken out of because they hadn't opened Steady
/// for its [inactiveMonths], and hasn't been told about yet.
@freezed
abstract class LeftGroup with _$LeftGroup {
  /// Creates it.
  const factory LeftGroup({
    /// The group's random ID.
    required String id,

    /// Its name.
    required String name,

    /// How many months away took them out.
    required int inactiveMonths,
  }) = _LeftGroup;
}

/// The groups the person is in, and how many they can be in.
@freezed
abstract class MyGroups with _$MyGroups {
  /// Creates it. With no member yet, everything is empty.
  const factory MyGroups({
    /// Their groups, the first they joined first.
    @Default(<FriendGroup>[]) List<FriendGroup> groups,

    /// How many groups a person can be in, as the server said it; `null`
    /// when it wasn't asked (no member yet). Never a number of the app's own.
    int? groupLimit,

    /// Their own member ID, or `null` when they have none.
    String? memberId,

    /// Whether their own name was changed to "Friend" after a report. A new
    /// name ends it.
    @Default(false) bool nameReset,

    /// Groups they were taken out of for being away, until they've been told.
    /// Never one they left, or were removed from by someone.
    @Default(<LeftGroup>[]) List<LeftGroup> leftGroups,

    /// The day they first used Groups, in UTC, which their stickers count
    /// from (#474); `null` with no member, or when the server didn't say.
    DateTime? memberSince,
  }) = _MyGroups;

  const MyGroups._();

  /// Whether they can't start or join another.
  bool get atLimit => switch (groupLimit) {
    final limit? => groups.length >= limit,
    null => false,
  };

  /// The name they go by, the same in every group, or `null` when they're in
  /// none (the server says it only as part of a group).
  String? get myName {
    for (final group in groups) {
      for (final member in group.members) {
        if (member.id == memberId) return member.name;
      }
    }
    return null;
  }

  /// The group called [id], or `null` when they aren't in it.
  FriendGroup? byId(String id) {
    for (final group in groups) {
      if (group.id == id) return group;
    }
    return null;
  }
}
