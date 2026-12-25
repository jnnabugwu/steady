import 'package:analytics/analytics.dart';
import 'package:failures/failures.dart';
import 'package:flutter/foundation.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_presentation/src/groups_notices_controller.dart';
import 'package:groups_presentation/src/my_groups_controller.dart';
import 'package:groups_presentation/src/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'manage_group_controller.g.dart';

/// One of the changes on the Manage group screen.
enum ManageGroupAction {
  /// The person's own name.
  yourName,

  /// The group's name.
  groupName,

  /// Turning off the code.
  invite,

  /// Taking someone out.
  remove,

  /// How long someone can be away.
  away,

  /// Who takes over.
  next,

  /// Leaving.
  leave,
}

/// Which change is being sent, and how the last one went. Hand-written, not
/// an `AsyncValue`: each change says what went wrong in its own place while
/// the group stays on screen (CLAUDE.md §4).
@immutable
class ManageGroupState {
  /// Creates the state.
  const ManageGroupState({this.sending, this.done, this.failed, this.failure});

  /// The change being sent. Others wait for it.
  final ManageGroupAction? sending;

  /// The last change, when it worked.
  final ManageGroupAction? done;

  /// The last change, when it didn't, with [failure].
  final ManageGroupAction? failed;

  /// Why it didn't.
  final Failure? failure;
}

/// Changes to the group called [groupId] (#412). What the screen shows comes
/// from [myGroupsProvider], which is read again after each change, and after
/// a failure that says the group isn't as it was.
///
/// Each method is ignored while another change is being sent, or once
/// disposed, and answers whether it worked.
@riverpod
class ManageGroupController extends _$ManageGroupController {
  @override
  ManageGroupState build(String groupId) => const ManageGroupState();

  GroupsManageRepository get _manage =>
      ref.read(groupsManageRepositoryProvider);

  /// Domain event: MemberRenamed. In every group, not just this one.
  Future<bool> renameYou(String name) => _run(
    ManageGroupAction.yourName,
    () => ref.read(groupsMemberRepositoryProvider).renameMember(name),
  );

  /// Domain event: GroupRenamed.
  Future<bool> renameGroup(String name) => _run(
    ManageGroupAction.groupName,
    () => _manage.renameGroup(groupId, name),
  );

  /// Domain event: GroupInviteTurnedOff.
  Future<bool> turnOffInvite() =>
      _run(ManageGroupAction.invite, () => _manage.turnOffInvite(groupId));

  /// Domain event: GroupMemberRemoved.
  Future<bool> removeMember(String memberId) => _run(
    ManageGroupAction.remove,
    () => _manage.removeMember(groupId, memberId),
  );

  /// Domain event: GroupTimeAwayChosen.
  ///
  /// With a [GroupsConfirmInactivityFailure] nothing has changed: ask, then
  /// call it again with its number as [confirmedLeaving].
  Future<bool> chooseInactiveMonths(int months, {int? confirmedLeaving}) =>
      _run(
        ManageGroupAction.away,
        () => _manage.setInactiveMonths(
          groupId,
          months,
          confirmedLeaving: confirmedLeaving,
        ),
      );

  /// Domain event: NextRunnerChosen. `null` for no choice.
  Future<bool> chooseNext(String? memberId) => _run(
    ManageGroupAction.next,
    () => _manage.setNextMember(groupId, memberId),
  );

  /// Domain event: GroupLeft.
  Future<bool> leaveGroup() async {
    if (!ref.mounted) return false;
    final analytics = ref.read(analyticsProvider);
    return await _run(ManageGroupAction.leave, () async {
      final left = await _manage.leaveGroup(groupId);
      if (left is Ok) analytics.record(AnalyticsEvent.groupLeft());
      return left;
    });
  }

  Future<bool> _run(
    ManageGroupAction action,
    ResultFuture<Object?> Function() change,
  ) async {
    if (!ref.mounted || state.sending != null) return false;
    state = ManageGroupState(sending: action);
    final result = await change();
    if (!ref.mounted) return false;
    switch (result) {
      case Ok():
        state = ManageGroupState(done: action);
        if (action == ManageGroupAction.leave) {
          ref.read(groupsNoticesProvider.notifier).groupLeft(groupId);
        }
        ref.invalidate(myGroupsProvider);
        return true;
      case Err(:final failure):
        state = ManageGroupState(failed: action, failure: failure);
        if (failure
            case GroupsNotRunnerFailure() ||
                GroupsNotInGroupFailure() ||
                GroupsMemberGoneFailure() ||
                GroupsNotAMemberFailure() ||
                GroupsBannedFailure()) {
          ref.invalidate(myGroupsProvider);
        }
        return false;
    }
  }
}

/// A report about the name of a member or a group, by its ID (#412): `true`
/// once it was sent. An error is always a [GroupsFailure].
@riverpod
class GroupReportController extends _$GroupReportController {
  @override
  FutureOr<bool> build(String aboutId) => false;

  /// Domain event: GroupMemberReported.
  Future<void> reportMember(GroupReportReason reason) =>
      _send((repository) => repository.reportMember(aboutId, reason));

  /// Domain event: GroupReported.
  Future<void> reportGroup(GroupReportReason reason) =>
      _send((repository) => repository.reportGroup(aboutId, reason));

  /// Ignored while one is being sent, once it was, or once disposed.
  Future<void> _send(
    ResultFuture<Unit> Function(GroupsManageRepository repository) send,
  ) async {
    if (!ref.mounted || state.isLoading || (state.value ?? false)) return;
    state = const AsyncLoading();
    final result = await send(ref.read(groupsManageRepositoryProvider));
    if (!ref.mounted) return;
    state = switch (result) {
      Ok() => const AsyncData(true),
      Err(:final failure) => AsyncError(failure, StackTrace.current),
    };
  }
}
