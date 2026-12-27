import 'package:failures/failures.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_presentation/src/group_waves_controller.dart';
import 'package:groups_presentation/src/group_week_controller.dart';
import 'package:groups_presentation/src/groups_consent_controller.dart';
import 'package:groups_presentation/src/groups_notices_controller.dart';
import 'package:groups_presentation/src/my_groups_controller.dart';
import 'package:groups_presentation/src/providers.dart';
import 'package:groups_presentation/src/stones_to_send.dart';
import 'package:groups_presentation/src/your_stickers.dart';
import 'package:metrics_domain/metrics_domain.dart' show weekStartFor;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'groups_week_sync.g.dart';

/// Keeps the person's groups up to date with their stones (#411). The app
/// runs it at launch, on every return to Steady, after every check-in
/// (lock-screen answers too) and after they start or join a group.
///
/// Each run asks for their groups first. That is also what the server counts
/// as opening Steady, so it happens even in a week with no stones. In a
/// group, it then sends the whole current week, which the server puts in
/// place of the one it has, and reads who waved. Before that it works out
/// the stickers their stones have brought (#474).
///
/// - **Nothing without consent**, and nothing for someone in no group beyond
///   asking which they're in.
/// - **A skipped day can't be sent**: a [StoneWeek] has no way to say it. It
///   is left out like an unanswered one, which also takes back a stone that
///   was sent before the day was changed.
/// - **The whole week, whenever they joined** (#477). The server shows a
///   group no week from before the one they joined in.
/// - **Silent.** A failure is dropped, and the next run sends the same whole
///   week, so there's no queue of things to send. A check-in that can't be
///   read stops the run: sending without it would take its stone away.
/// - **One at a time.** Calls made during a run share one more run after it,
///   which reads the check-ins as they are then.
///
/// `keepAlive`: app-scoped.
@Riverpod(keepAlive: true)
class GroupsWeekSync extends _$GroupsWeekSync {
  Future<void>? _running;
  Future<void>? _next;

  @override
  void build() {}

  /// Domain event: GroupsWeekSynced.
  Future<void> syncGroupsWeek() {
    final running = _running;
    if (running == null) return _start();
    return _next ??= running.then((_) => _start());
  }

  Future<void> _start() {
    _next = null;
    return _running = _sync().whenComplete(() => _running = null);
  }

  Future<void> _sync() async {
    if (!ref.mounted || !ref.read(groupsSupportAvailableProvider)) return;
    final agreed = await readGroupsConsent(
      ref.read(groupsConsentGivenProvider.future),
    );
    if (!agreed || !ref.mounted) return;

    final MyGroups mine;
    switch (await ref.read(groupsRepositoryProvider).myGroups()) {
      case Ok(:final value):
        mine = value;
      case Err():
        // An open group's week says what's wrong.
        if (ref.mounted) ref.invalidate(groupWeekProvider);
        return;
    }
    if (!ref.mounted) return;
    // What the notification center says about their groups (#480).
    ref.read(groupsNoticesProvider.notifier).groupsRead(mine);
    if (mine.groups.isEmpty) {
      ref.read(groupWavesProvider.notifier).forgetWaves();
      await ref.read(groupsWeekNotesStoreProvider).clear();
      return;
    }
    // On this iPhone alone, so first: tonight's sticker doesn't wait for the
    // requests (#474).
    if (mine.memberSince case final since?) {
      await ref
          .read(stickerUnlocksProvider.notifier)
          .unlockEarnedStickers(since);
      if (!ref.mounted) return;
    }
    await _sendWeek();
    if (!ref.mounted) return;
    // An open group's week is read again, after the person's own stones are
    // in it.
    ref.invalidate(groupWeekProvider);
    await ref.read(groupWavesProvider.notifier).refreshWaves();
  }

  Future<void> _sendWeek() async {
    final repository = ref.read(groupsWeekRepositoryProvider);
    final checkIns = ref.read(groupsCheckInRepositoryProvider);
    final today = ref.read(groupsTodayProvider);
    final stones = <DateTime, GroupStone>{};
    for (final day in daysToSend(today)) {
      switch (await checkIns.getStatus(day)) {
        case Ok(:final value):
          if (groupStoneFor(value) case final stone?) stones[day] = stone;
        case Err():
          return;
      }
    }
    final sent = await repository.sendWeek(
      StoneWeek(start: weekStartFor(today), stones: stones),
    );
    if (sent case Err(failure: GroupsNotInGroupFailure()) when ref.mounted) {
      ref.invalidate(myGroupsProvider);
    }
  }
}
