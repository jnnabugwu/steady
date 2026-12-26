import 'package:flutter_test/flutter_test.dart';
import 'package:groups_domain/groups_domain.dart';

void main() {
  // A Friday.
  final friday = DateTime(2026, 12, 25);
  DateTime day(int plus) => DateTime(2026, 12, 25 + plus);
  Set<DateTime> days(Iterable<int> plus) => plus.map(day).toSet();
  List<WaveSticker> earned(Set<DateTime> stoneDays, {DateTime? since}) =>
      stickersEarned(memberSince: since ?? friday, stoneDays: stoneDays);

  test('one sticker every seven stones, however long they take', () {
    expect(earned({}), isEmpty);
    // Every third day: gaps set nothing back.
    expect(earned(days([for (var i = 0; i < 6; i++) i * 3])), isEmpty);
    expect(earned(days([for (var i = 0; i < 7; i++) i * 3])), [
      WaveSticker.hiThere,
    ]);
    expect(earned(days([for (var i = 0; i < 13; i++) i * 3])), hasLength(1));
    expect(earned(days([for (var i = 0; i < 14; i++) i * 3])), [
      WaveSticker.hiThere,
      WaveSticker.gymTime,
    ]);
  });

  test('all of them, then nothing more', () {
    final lots = days([for (var i = 0; i < 400; i++) i * 2]);
    expect(earned(lots), WaveSticker.unlockOrder);
    expect(
      const UnlockedStickers(
        unlocked: [...WaveSticker.unlockOrder, WaveSticker.fullCairn],
      ).hasEverything,
      isTrue,
    );
    expect(
      const UnlockedStickers(unlocked: WaveSticker.unlockOrder).hasEverything,
      isFalse,
    );
  });

  test('the cozy pack comes after the first ten, the same way', () {
    final ten = earned(days([for (var i = 0; i < 76; i++) i * 2]));
    expect(ten, WaveSticker.unlockOrder.take(10));
    final next = earned(days([for (var i = 0; i < 77; i++) i * 2]));
    expect(next, [...ten, WaveSticker.cozy]);
    // Someone who had everything there was gets it as a new one.
    final had = UnlockedStickers(unlocked: [...ten, WaveSticker.fullCairn]);
    expect(had.hasEverything, isFalse);
    expect(had.withEarned(next).toShow, [WaveSticker.cozy]);
    expect(WaveSticker.unlockOrder.skip(10).map((sticker) => sticker.id), [
      'sticker.cozy',
      'sticker.snow-day',
      'sticker.blanket-day',
      'sticker.tea-time',
      'sticker.campfire',
    ]);
  });

  test('Full cairn: a stone every day, Friday to Thursday, once', () {
    expect(earned(days(Iterable.generate(6))), isEmpty);
    expect(earned(days(Iterable.generate(7))), [
      WaveSticker.hiThere,
      WaveSticker.fullCairn,
    ]);
    expect(earned(days(Iterable.generate(14))), [
      WaveSticker.hiThere,
      WaveSticker.gymTime,
      WaveSticker.fullCairn,
    ]);
    // Seven in a row across two weeks isn't one.
    expect(earned(days(Iterable.generate(7, (i) => i + 2))), [
      WaveSticker.hiThere,
    ]);
  });

  test('stones count from the day before the one the server says: its day is '
      "UTC's, and an evening in the US is already the next one", () {
    final stones = days(Iterable.generate(7));
    expect(earned(stones, since: day(1)), [
      WaveSticker.hiThere,
      WaveSticker.fullCairn,
    ]);
    // Two days after, the first stone is from before Groups.
    expect(earned(stones, since: day(2)), isEmpty);
    expect(stickersCountFrom(DateTime(2027)), DateTime(2026, 12, 31));
  });

  test('a week across the clocks changing is still a week', () {
    // 2027-03-14 in the US, 2027-03-28 in Europe.
    for (final start in [DateTime(2027, 3, 12), DateTime(2027, 3, 26)]) {
      expect(
        stickersEarned(
          memberSince: start,
          stoneDays: {
            for (var i = 0; i < 7; i++)
              DateTime(start.year, start.month, start.day + i),
          },
        ),
        contains(WaveSticker.fullCairn),
      );
    }
  });

  group('withEarned', () {
    const hi = WaveSticker.hiThere;
    const gym = WaveSticker.gymTime;
    const cairn = WaveSticker.fullCairn;

    test('a new one is kept and waits to be shown; both can come on one '
        'night', () {
      final first = const UnlockedStickers().withEarned([hi, cairn]);
      expect(first.unlocked, [hi, cairn]);
      expect(first.toShow, [hi, cairn]);
      final second = first.copyWith(toShow: []).withEarned([hi, gym, cairn]);
      expect(second.unlocked, [hi, cairn, gym]);
      expect(second.toShow, [gym]);
    });

    test('kept for good: a check-in changed back takes nothing away, and '
        'earning it again is nothing new', () {
      const kept = UnlockedStickers(unlocked: [hi]);
      expect(kept.withEarned(const []), kept);
      expect(kept.withEarned([hi]), kept);
    });

    test('a new iPhone gets them all, without showing them again', () {
      final restored = const UnlockedStickers().withEarned([hi, gym, cairn]);
      expect(restored.unlocked, [hi, gym, cairn]);
      expect(restored.toShow, isEmpty);
    });
  });

  test('every sticker is in one place', () {
    expect({
      ...WaveSticker.betterTogether,
      ...WaveSticker.unlockOrder,
      WaveSticker.fullCairn,
    }, WaveSticker.values.toSet());
    expect(WaveSticker.unlockOrder, hasLength(15));
  });
}
