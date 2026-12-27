import 'package:analytics/analytics.dart';
import 'package:failures/failures.dart';
import 'package:flutter/foundation.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_presentation/src/groups_consent_controller.dart';
import 'package:groups_presentation/src/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'group_waves_controller.g.dart';

/// A friend's wave, as it's shown today.
@immutable
class ReceivedWave {
  /// Creates it.
  const ReceivedWave({
    required this.wave,
    required this.isToday,
    required this.noticedOn,
    required this.opened,
  });

  /// The wave.
  final GroupWave wave;

  /// Whether its day is today here too. When not, it was yesterday where the
  /// friend is, and nobody can say which day it was here.
  final bool isToday;

  /// The day it was here when this iPhone first read about it. The group's
  /// week shows it on that day only; the notification center the day after
  /// too.
  final DateTime noticedOn;

  /// Whether the person has seen it in a group since: it's no longer new.
  final bool opened;

  @override
  bool operator ==(Object other) =>
      other is ReceivedWave &&
      other.wave == wave &&
      other.isToday == isToday &&
      other.noticedOn == noticedOn &&
      other.opened == opened;

  @override
  int get hashCode => Object.hash(wave, isToday, noticedOn, opened);
}

/// The waves noticed today and yesterday, one per friend.
///
/// The server keeps a wave under the day it was where the friend is, so
/// today's and yesterday's are both read: a friend whose clock is behind can
/// wave now and still be on yesterday. The notification center lists a wave
/// on the day this iPhone first reads about it and the day after (#480); the
/// group's week only on the first ([ReceivedWave.noticedOn]). Names stay in
/// memory; which waves were noticed and opened is kept on this iPhone
/// ([GroupsWeekNotes]), so an opened one isn't new again after a relaunch.
///
/// Empty until [refreshWaves], and always without consent.
///
/// `keepAlive`: the notification center and the group's week share it.
@Riverpod(keepAlive: true)
class GroupWaves extends _$GroupWaves {
  /// The groups opened since the last refresh began, so one that ends after
  /// the group was opened doesn't make its waves new again.
  final Set<String> _opened = {};
  Future<void>? _reading;

  @override
  List<ReceivedWave> build() {
    final today = ref.watch(groupsTodayProvider);
    // Listened to, not watched: the answer only finishing loading must not
    // throw away waves that were just read.
    ref.listen(groupsConsentGivenProvider, (_, consent) {
      if (!consent.isLoading && !isGroupsConsentGiven(consent)) {
        forgetWaves();
      }
    });
    // A new day keeps what's still listed, without waiting for a read.
    final yesterday = _dayBefore(today);
    return [
      for (final received in stateOrNull ?? const <ReceivedWave>[])
        if (!received.wave.day.isBefore(yesterday) &&
            !received.noticedOn.isBefore(yesterday))
          ReceivedWave(
            wave: received.wave,
            isToday: received.wave.day == today,
            noticedOn: received.noticedOn,
            opened: received.opened,
          ),
    ];
  }

  /// Domain event: WavesRefreshed.
  ///
  /// Reads who waved. A failure leaves what's there. Asked again while it
  /// reads, it's the same read.
  Future<void> refreshWaves() =>
      _reading ??= _refresh().whenComplete(() => _reading = null);

  Future<void> _refresh() async {
    _opened.clear();
    final today = ref.read(groupsTodayProvider);
    final agreed = await readGroupsConsent(
      ref.read(groupsConsentGivenProvider.future),
    );
    if (!agreed || !ref.mounted) return;
    final repository = ref.read(groupsWeekRepositoryProvider);
    final yesterday = _dayBefore(today);
    final latest = <String, GroupWave>{};
    // Today's last, so it wins over the same friend's yesterday.
    for (final day in [yesterday, today]) {
      switch (await repository.waves(day)) {
        case Ok(:final value):
          for (final wave in value) {
            latest[wave.memberId] = wave;
          }
        case Err():
          return;
      }
    }
    if (!ref.mounted) return;
    final updated = await ref.read(groupsWeekNotesStoreProvider).update((
      notes,
    ) {
      final noticed = {
        for (final MapEntry(:key, :value) in notes.noticed.entries)
          if (!value.day.isBefore(yesterday)) key: value,
      };
      for (final MapEntry(:key, value: wave) in latest.entries) {
        final before = noticed[key];
        if (before == null || before.day.isBefore(wave.day)) {
          noticed[key] = NoticedWave(day: wave.day, noticedOn: today);
        }
      }
      return _open(notes.copyWith(noticed: noticed), latest.values, _opened);
    });
    if (!ref.mounted ||
        ref.read(groupsTodayProvider) != today ||
        !isGroupsConsentGiven(ref.read(groupsConsentGivenProvider))) {
      return;
    }
    if (updated case Ok(value: GroupsWeekNotes(:final noticed))) {
      state = [
        for (final wave in latest.values)
          if (noticed[wave.memberId] case final note?
              when note.day == wave.day && !note.noticedOn.isBefore(yesterday))
            ReceivedWave(
              wave: wave,
              isToday: wave.day == today,
              noticedOn: note.noticedOn,
              opened: note.opened || wave.groupIds.any(_opened.contains),
            ),
      ];
    }
  }

  /// Domain event: GroupWavesOpened.
  ///
  /// The person has [groupId]'s week on screen: its waves aren't new any
  /// more, for good.
  Future<void> openWavesIn(String groupId) async {
    _opened.add(groupId);
    final waves = [
      for (final received in state)
        if (!received.opened && received.wave.groupIds.contains(groupId))
          received.wave,
    ];
    if (waves.isEmpty) return;
    state = [
      for (final received in state)
        if (waves.contains(received.wave))
          ReceivedWave(
            wave: received.wave,
            isToday: received.isToday,
            noticedOn: received.noticedOn,
            opened: true,
          )
        else
          received,
    ];
    // Best effort: at worst they're new again after a relaunch.
    await ref
        .read(groupsWeekNotesStoreProvider)
        .update((notes) => _open(notes, waves, {groupId}));
  }

  /// Domain event: GroupWavesForgotten. The person is in no group now, or
  /// took their consent back.
  void forgetWaves() {
    if (state.isNotEmpty) state = const [];
  }

  static DateTime _dayBefore(DateTime day) =>
      DateTime(day.year, day.month, day.day - 1);

  static GroupsWeekNotes _open(
    GroupsWeekNotes notes,
    Iterable<GroupWave> waves,
    Set<String> groupIds,
  ) => notes.copyWith(
    noticed: {
      ...notes.noticed,
      for (final wave in waves)
        if (wave.groupIds.any(groupIds.contains))
          if (notes.noticed[wave.memberId] case final note?
              when note.day == wave.day)
            wave.memberId: note.copyWith(opened: true),
    },
  );
}

/// The person's own waves today: who they've waved at, with what they picked
/// (`null` for a plain wave), and who a wave is on its way to.
typedef WavesSent = ({Map<String, WaveExtra?> waved, Set<String> sending});

/// Waving at friends, once a day each, whatever groups they share.
///
/// The server doesn't say which waves someone sent, so this iPhone keeps the
/// day of the last one to each friend ([GroupsWeekNotes]), and the button
/// still says it's done after a relaunch. On another iPhone it can be tapped
/// again, which does nothing.
///
/// `keepAlive`: the same friend can be in two groups.
@Riverpod(keepAlive: true)
class SentWaves extends _$SentWaves {
  @override
  Future<WavesSent> build() async {
    final today = ref.watch(groupsTodayProvider);
    final notes = await ref.watch(groupsWeekNotesStoreProvider).read();
    return (
      waved: switch (notes) {
        Ok(:final value) => {
          for (final MapEntry(:key, value: day) in value.wavedOn.entries)
            if (day == today) key: value.wavedWith[key],
        },
        // Waving again does no harm.
        Err() => const <String, WaveExtra?>{},
      },
      sending: const <String>{},
    );
  }

  /// Domain event: WaveSent.
  ///
  /// Waves at [memberId], with [extra] if they picked something.
  ///
  /// `null` when it wasn't sent because one is on its
  /// way or was sent today.
  Future<Result<Unit>?> waveAt(String memberId, {WaveExtra? extra}) async {
    final now = state.value;
    if (now == null ||
        now.waved.containsKey(memberId) ||
        now.sending.contains(memberId)) {
      return null;
    }
    final today = ref.read(groupsTodayProvider);
    final store = ref.read(groupsWeekNotesStoreProvider);
    final analytics = ref.read(analyticsProvider);
    _set((s) => (waved: s.waved, sending: {...s.sending, memberId}));
    final result = await ref
        .read(groupsWeekRepositoryProvider)
        .wave(memberId, today, extra: extra);
    if (result is Ok) {
      analytics.record(
        AnalyticsEvent.waveSent(
          carried: switch (extra) {
            null => WaveSentWith.nothing,
            WaveLine() => WaveSentWith.line,
            WaveSticker() => WaveSentWith.sticker,
          },
        ),
      );
      await store.update(
        (notes) => notes.copyWith(
          wavedOn: {
            for (final MapEntry(:key, :value) in notes.wavedOn.entries)
              if (value == today) key: value,
            memberId: today,
          },
          wavedWith: {
            for (final MapEntry(:key, :value) in notes.wavedWith.entries)
              if (key != memberId && notes.wavedOn[key] == today) key: value,
            memberId: ?extra,
          },
        ),
      );
    }
    if (!ref.mounted) return result;
    // After midnight it's a new day, and a new wave.
    final waved = result is Ok && ref.read(groupsTodayProvider) == today;
    _set(
      (s) => (
        waved: {...s.waved, if (waved) memberId: extra},
        sending: {...s.sending}..remove(memberId),
      ),
    );
    return result;
  }

  void _set(WavesSent Function(WavesSent now) change) {
    if (state.value case final now?) state = AsyncData(change(now));
  }
}
