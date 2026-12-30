/// Today's "You have a new sticker" (#474), iPhone only: where the check-in
/// (checkin) and the stickers it brings (groups) meet.
library;

import 'dart:async';

import 'package:checkin_domain/checkin_domain.dart';
import 'package:checkin_presentation/checkin_presentation.dart';
import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_presentation/groups_presentation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

part 'new_stickers.g.dart';

/// Whether tonight's stone is still landing, or Charles is still reacting to
/// it.
///
/// `keepAlive`: it holds a timer that Today's rebuilds must not lose.
@Riverpod(keepAlive: true)
class StoneLanding extends _$StoneLanding {
  Timer? _timer;

  @override
  bool build() {
    ref.onDispose(() => _timer?.cancel());
    return false;
  }

  /// Domain event: StoneSaved. It has landed after [takes].
  void stoneSaved({required Duration takes}) {
    _timer?.cancel();
    if (takes == Duration.zero) {
      state = false;
      return;
    }
    state = true;
    _timer = Timer(takes, () => state = false);
  }
}

/// Shows a new sticker over [child], which is Today: once, when Today is on
/// screen, nothing is over it and tonight's stone has landed.
///
/// - Never after "Not today", whatever is waiting: that's for the next time.
/// - Never to someone in no group.
/// - A check-in from the lock screen shows it at the next open.
class NewStickers extends ConsumerStatefulWidget {
  /// Watches for new stickers over [child].
  const NewStickers({
    required this.onFriendRequested,
    required this.child,
    super.key,
  });

  /// "Choose a friend": opens the group with that ID, which has someone they
  /// haven't waved at today.
  final void Function(String groupId) onFriendRequested;

  /// Today.
  final Widget child;

  @override
  ConsumerState<NewStickers> createState() => _NewStickersState();
}

class _NewStickersState extends ConsumerState<NewStickers> {
  bool _busy = false;

  /// Whether there's something to show and this is the moment.
  bool _isTime(WidgetRef ref, T Function<T>(ProviderListenable<T>) read) {
    if (!read(groupsSupportAvailableProvider)) return false;
    final waiting = read(stickerUnlocksProvider).value?.toShow ?? const [];
    if (waiting.isEmpty || read(stoneLandingProvider)) return false;
    final tonight = read(checkInControllerProvider(read(checkInTodayProvider)));
    return tonight.hasValue &&
        !tonight.isLoading &&
        tonight.value != CheckInStatus.skipped;
  }

  bool get _todayIsOnTop =>
      TickerMode.valuesOf(context).enabled &&
      !Navigator.of(context, rootNavigator: true).canPop();

  Future<void> _show() async {
    if (_busy || !mounted || !_isTime(ref, ref.read) || !_todayIsOnTop) return;
    _busy = true;
    try {
      // Can't be read: it waits for the next open.
      final MyGroups mine;
      switch (await ref.read(groupsRepositoryProvider).myGroups()) {
        case Ok(:final value) when value.groups.isNotEmpty && mounted:
          mine = value;
        case Ok() || Err():
          return;
      }
      final sent = await ref.read(sentWavesProvider.future);
      // Anything could have opened, or been answered, meanwhile.
      if (!mounted || !_isTime(ref, ref.read) || !_todayIsOnTop) return;
      final unlocks = ref.read(stickerUnlocksProvider).requireValue;
      final groupId = groupWithSomeoneToWaveAt(mine, sent.waved.keys);
      final today = ref.read(checkInTodayProvider);
      unawaited(ref.read(stickerUnlocksProvider.notifier).newStickersShown());
      final choose = await showNewStickersSheet(
        context,
        stickers: unlocks.toShow,
        canSend: groupId != null,
        weekEndsToday: today.weekday == DateTime.thursday,
        moreToCome: !WaveSticker.unlockOrder.every(unlocks.unlocked.contains),
      );
      if (!choose || groupId == null || !mounted) return;
      ref
          .read(stickerToSendProvider.notifier)
          .chooseSticker(unlocks.toShow.last);
      widget.onFriendRequested(groupId);
    } finally {
      _busy = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    // Watched, so a change in any of them looks again.
    if (_isTime(ref, ref.watch) && TickerMode.valuesOf(context).enabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_show()));
    }
    return widget.child;
  }
}
