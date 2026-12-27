import 'package:failures/failures.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:groups_domain/src/groups_failures.dart';
import 'package:groups_domain/src/wave_extra.dart';

part 'unlocked_stickers.freezed.dart';

/// How many stones bring a sticker, however long they take (#474).
const int stonesPerSticker = 7;

/// The first day whose stone counts toward a sticker, for someone the server
/// says first used Groups on [memberSince].
///
/// The server's day is UTC's, so for an evening start in the US it's already
/// the next one. The day before counts too, wherever they are: it's at most
/// one stone early, and a new iPhone in another time zone gets the same
/// stickers.
DateTime stickersCountFrom(DateTime memberSince) =>
    DateTime(memberSince.year, memberSince.month, memberSince.day - 1);

/// The stickers that the stones on [stoneDays] have brought someone who
/// first used Groups on [memberSince], in the order they come.
///
/// - One for every [stonesPerSticker] stones, in [WaveSticker.unlockOrder].
///   A day without one counts for nothing and sets nothing back.
/// - [WaveSticker.fullCairn] once, for the first Friday to Thursday week
///   with a stone every day, on top of those.
///
/// Whether a stone's day was full or partial isn't asked: they're the same
/// here. [stoneDays] are local midnights.
List<WaveSticker> stickersEarned({
  required DateTime memberSince,
  required Set<DateTime> stoneDays,
}) {
  final from = stickersCountFrom(memberSince);
  final counted = {
    for (final day in stoneDays)
      if (!day.isBefore(from)) day,
  };
  bool fullWeekFrom(DateTime friday) => Iterable<int>.generate(7).every(
    (i) =>
        counted.contains(DateTime(friday.year, friday.month, friday.day + i)),
  );
  return [
    ...WaveSticker.unlockOrder.take(counted.length ~/ stonesPerSticker),
    if (counted.any(
      (day) => day.weekday == DateTime.friday && fullWeekFrom(day),
    ))
      WaveSticker.fullCairn,
  ];
}

/// The stickers this person has unlocked, for good.
@freezed
abstract class UnlockedStickers with _$UnlockedStickers {
  /// Creates it.
  const factory UnlockedStickers({
    /// Oldest first.
    @Default(<WaveSticker>[]) List<WaveSticker> unlocked,

    /// Those among [unlocked] they haven't been shown yet.
    @Default(<WaveSticker>[]) List<WaveSticker> toShow,
  }) = _UnlockedStickers;

  const UnlockedStickers._();

  /// Whether there's nothing left to unlock.
  bool get hasEverything =>
      unlocked.contains(WaveSticker.fullCairn) &&
      WaveSticker.unlockOrder.every(unlocked.contains);

  /// This with whatever is new in [earned]. Nothing is ever taken away: a
  /// check-in changed later leaves it as it is.
  ///
  /// With nothing on this iPhone yet, several at once are what an earlier
  /// iPhone had, so they're there without being shown again. One, or one
  /// with Full cairn, is shown.
  UnlockedStickers withEarned(List<WaveSticker> earned) {
    final added = [
      for (final sticker in earned)
        if (!unlocked.contains(sticker)) sticker,
    ];
    if (added.isEmpty) return this;
    final restored =
        unlocked.isEmpty &&
        added.where((sticker) => sticker != WaveSticker.fullCairn).length > 1;
    return UnlockedStickers(
      unlocked: [...unlocked, ...added],
      toShow: [...toShow, if (!restored) ...added],
    );
  }
}

/// Where the [UnlockedStickers] are kept: on this iPhone only.
///
/// Missing or unreadable is none, and they're worked out again. A failure is
/// a [GroupsStorageFailure].
abstract interface class UnlockedStickersStore {
  /// What's kept.
  ResultFuture<UnlockedStickers> read();

  /// Changes it with [change] and returns it, one change at a time.
  ResultFuture<UnlockedStickers> update(
    UnlockedStickers Function(UnlockedStickers kept) change,
  );

  /// Forgets everything. Nothing kept is fine.
  ResultFuture<Unit> clear();
}
