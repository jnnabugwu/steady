import 'package:failures/failures.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_presentation/src/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'group_invite_controller.g.dart';

/// A [Failure] was already mapped at the `_data` boundary: surface it at
/// once instead of retrying (CLAUDE.md §4).
Duration? _retryUnlessFailure(int retryCount, Object error) =>
    error is Failure ? null : ProviderContainer.defaultRetry(retryCount, error);

/// The invite of the group called [groupId], for whoever runs it (#410).
///
/// Opening the screen shows the code that works now, or makes one when none
/// does. **It never turns off a working code by itself:** one that isn't on
/// this iPhone is a [GroupsInviteElsewhereFailure], and only
/// [replaceInvite] makes another. Trying again after any failure is
/// `ref.invalidate`, which is just as safe.
@Riverpod(retry: _retryUnlessFailure)
class GroupInviteController extends _$GroupInviteController {
  @override
  Future<GroupInvite> build(String groupId) async =>
      switch (await ref.read(groupsRepositoryProvider).invite(groupId)) {
        Ok(:final value) => value,
        Err(:final failure) => throw failure,
      };

  /// Domain event: GroupInviteReplaced.
  ///
  /// "Make a new code": the old one stops working at once. Ignored while
  /// loading or once disposed.
  Future<void> replaceInvite() async {
    if (!ref.mounted || state.isLoading) return;
    state = const AsyncLoading();
    final result = await ref.read(groupsRepositoryProvider).makeInvite(groupId);
    if (!ref.mounted) return;
    state = switch (result) {
      Ok(:final value) => AsyncData(value),
      Err(:final failure) => AsyncError(failure, StackTrace.current),
    };
  }
}
