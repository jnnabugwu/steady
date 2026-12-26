import 'dart:async';

import 'package:failures/failures.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_presentation/src/groups_consent_controller.dart';
import 'package:groups_presentation/src/groups_notices_controller.dart';
import 'package:groups_presentation/src/my_groups_controller.dart';
import 'package:groups_presentation/src/providers.dart';
import 'package:groups_presentation/src/wave_notifications_sync.dart';
import 'package:groups_presentation/src/your_stickers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'delete_group_data_controller.g.dart';

/// "Delete my group data" in Settings (#412): `true` once the server
/// confirmed and this iPhone forgot the member, the codes, what it noted
/// about their groups' weeks (#411) and the stickers they unlocked (#474).
/// An error is always a [GroupsFailure], and it can be tried again.
@riverpod
class DeleteGroupDataController extends _$DeleteGroupDataController {
  @override
  FutureOr<bool> build() => false;

  /// Domain event: GroupDataDeleted.
  ///
  /// Works without consent, and while Groups are switched off. Afterwards
  /// the consent is taken back too, so joining a group again starts with
  /// what's shared. Finishes even if the person leaves Settings. Ignored
  /// while one is running.
  Future<void> deleteGroupData() async {
    if (!ref.mounted || state.isLoading) return;
    final link = ref.keepAlive();
    state = const AsyncLoading();
    try {
      final result = await ref
          .read(groupsMemberRepositoryProvider)
          .deleteMember();
      if (!ref.mounted) return;
      switch (result) {
        case Err(:final failure):
          state = AsyncError(failure, StackTrace.current);
        case Ok():
          ref.read(groupsNoticesProvider.notifier).groupDataDeleted();
          // Taking it back is ignored while the answer is still being read.
          await readGroupsConsent(ref.read(groupsConsentGivenProvider.future));
          if (!ref.mounted) return;
          await ref
              .read(groupsConsentGivenProvider.notifier)
              .withdrawGroupsConsent();
          // Last, so nothing still running without consent writes it again.
          // Best effort: random IDs that mean nothing to anyone now.
          await ref.read(groupsWeekNotesStoreProvider).clear();
          if (!ref.mounted) return;
          // The server counts from the start again, so this does too (#474).
          await ref.read(stickerUnlocksProvider.notifier).forgetStickers();
          if (!ref.mounted) return;
          ref.invalidate(myGroupsProvider);
          // The push token went with the member: forget it here too (#414).
          unawaited(
            ref
                .read(waveNotificationsSyncProvider.notifier)
                .syncWaveNotifications(),
          );
          state = const AsyncData(true);
      }
    } finally {
      link.close();
    }
  }
}
