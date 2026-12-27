import 'package:analytics/analytics.dart';
import 'package:failures/failures.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_presentation/src/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'your_stickers.g.dart';

/// The stickers this person has unlocked (#474): one every seven stones
/// since they first used Groups, and Full cairn once ([stickersEarned]).
///
/// Worked out on this iPhone from the check-ins and the day the server says
/// they first used Groups, and kept for good ([UnlockedStickersStore]). None
/// when they can't be read.
///
/// `keepAlive`: one answer for the whole app, and what's new outlives Today.
@Riverpod(keepAlive: true)
class StickerUnlocks extends _$StickerUnlocks {
  @override
  Future<UnlockedStickers> build() async =>
      switch (await ref.watch(unlockedStickersStoreProvider).read()) {
        Ok(:final value) => value,
        Err() => const UnlockedStickers(),
      };

  /// Domain event: StickersUnlocked.
  ///
  /// Adds what the check-ins have brought by now to someone in a group who
  /// first used Groups on [memberSince]. A failure adds nothing, and the
  /// next one catches up.
  Future<void> unlockEarnedStickers(DateTime memberSince) async {
    final before = await future;
    if (!ref.mounted || before.hasEverything) return;
    final analytics = ref.read(analyticsProvider);
    final store = ref.read(unlockedStickersStoreProvider);
    final days = await ref.read(stoneDaysReaderProvider)(
      stickersCountFrom(memberSince),
      ref.read(groupsTodayProvider),
    );
    if (days case Ok(:final value)) {
      final earned = stickersEarned(memberSince: memberSince, stoneDays: value);
      var added = 0;
      final updated = await store.update((kept) {
        final after = kept.withEarned(earned);
        added = after.toShow.length - kept.toShow.length;
        return after;
      });
      if (updated case Ok(:final value)) {
        for (var i = 0; i < added; i++) {
          analytics.record(AnalyticsEvent.stickerUnlocked());
        }
        if (ref.mounted && value != state.value) state = AsyncData(value);
      }
    }
  }

  /// Domain event: NewStickersShown. They're never shown again.
  Future<void> newStickersShown() async {
    final now = await future;
    if (!ref.mounted) return;
    state = AsyncData(now.copyWith(toShow: const []));
    // Best effort: at worst they're shown once more after a relaunch.
    await ref
        .read(unlockedStickersStoreProvider)
        .update((kept) => kept.copyWith(toShow: const []));
  }

  /// Domain event: StickersForgotten. The person deleted their group data,
  /// so the server starts their count again.
  Future<void> forgetStickers() async {
    await ref.read(unlockedStickersStoreProvider).clear();
    if (ref.mounted) state = const AsyncData(UnlockedStickers());
  }
}

/// "Yours" in the wave sheet: the unlocked ones, newest first.
///
/// `keepAlive`: one answer for the whole app.
@Riverpod(keepAlive: true)
List<WaveSticker> yourStickers(Ref ref) =>
    ref.watch(stickerUnlocksProvider).value?.unlocked.reversed.toList() ??
    const [];

/// The new sticker they chose to send to a friend, while they pick whom: the
/// wave sheet opens on it.
///
/// `keepAlive`: it goes from Today to the group.
@Riverpod(keepAlive: true)
class StickerToSend extends _$StickerToSend {
  @override
  WaveSticker? build() => null;

  /// Domain event: StickerChosenToSend.
  // A method, not a setter: it's a domain event (CLAUDE.md §4).
  // ignore: use_setters_to_change_properties
  void chooseSticker(WaveSticker sticker) => state = sticker;

  /// Domain event: StickerChoiceEnded. It was sent, or they left the group's
  /// week.
  void endStickerChoice() => state = null;
}

/// Where [mine] has someone they haven't waved at today, given who they have
/// ([waved]): the first such group's ID, or `null` when there's nobody left.
String? groupWithSomeoneToWaveAt(MyGroups mine, Iterable<String> waved) {
  final done = {...waved, ?mine.memberId};
  for (final group in mine.groups) {
    if (group.members.any((member) => !done.contains(member.id))) {
      return group.id;
    }
  }
  return null;
}
