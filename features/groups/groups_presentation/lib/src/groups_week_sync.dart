import 'package:failures/failures.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_presentation/src/group_waves_controller.dart';
import 'package:groups_presentation/src/group_week_controller.dart';
import 'package:groups_presentation/src/groups_consent_controller.dart';
import 'package:groups_presentation/src/my_groups_controller.dart';
import 'package:groups_presentation/src/providers.dart';
import 'package:groups_presentation/src/stones_to_send.dart';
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
/// place of the one it has, and reads who waved.
///
/// - **Nothing without consent**, and nothing for someone in no group beyond
///   asking which they're in.
/// - **A skipped day can't be sent**: a [StoneWeek] has no way to say it. It
///   is left out like an unanswered one, which also takes back a stone that
///   was sent before the day was changed.
/// - **No day from before they joined** ([_joinedOn]).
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
  final Set<String> _justJoined = {};

  @override
  void build() {}

  /// Domain event: GroupJoined.
  ///
  /// The person just started or joined [groupId]. Anything remembered about
  /// when they joined it before no longer counts.
  Future<void> groupJoined(String groupId) {
    _justJoined.add(groupId);
    return syncGroupsWeek();
  }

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
        return;
    }
    if (!ref.mounted) return;
    // The screens follow what the server just said.
    if (ref.exists(myGroupsProvider)) {
      final shown = ref.read(myGroupsProvider);
      if (shown.hasValue && !shown.isLoading && shown.value != mine) {
        ref.invalidate(myGroupsProvider);
      }
    }
    if (mine.groups.isEmpty) {
      ref.read(groupWavesProvider.notifier).forgetWaves();
      await ref.read(groupsWeekNotesStoreProvider).clear();
      return;
    }
    await _sendWeek(mine);
    if (!ref.mounted) return;
    await ref.read(groupWavesProvider.notifier).refreshWaves();
  }

  Future<void> _sendWeek(MyGroups mine) async {
    final repository = ref.read(groupsWeekRepositoryProvider);
    final checkIns = ref.read(groupsCheckInRepositoryProvider);
    final today = ref.read(groupsTodayProvider);
    final joinedOn = await _joinedOn(mine, today);
    if (joinedOn == null) return;
    final stones = <DateTime, GroupStone>{};
    for (final day in daysToSend(today: today, joinedOn: joinedOn)) {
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
    if (!ref.mounted) return;
    switch (sent) {
      case Ok():
        ref.invalidate(groupWeekProvider);
      case Err(failure: GroupsNotInGroupFailure()):
        ref.invalidate(myGroupsProvider);
      case Err():
        break;
    }
  }

  /// The first day whose stone may be sent: the earliest day the person
  /// joined any group they're in now, or `null` when it can't be told yet.
  /// The server hides the days before each later group by itself.
  ///
  /// The server doesn't say when someone joined, so this iPhone remembers
  /// the day it first saw them in each group: today, right after they start
  /// or join one. On an iPhone that wasn't there (a new one, or Steady
  /// reinstalled), the server may already have stones of theirs this week.
  /// It only shows the ones since they joined, so the earliest is a day they
  /// were in, and starting from there never takes one of them away.
  Future<DateTime?> _joinedOn(MyGroups mine, DateTime today) async {
    final store = ref.read(groupsWeekNotesStoreProvider);
    final repository = ref.read(groupsWeekRepositoryProvider);
    final fresh = {..._justJoined};
    final Map<String, DateTime> known;
    switch (await store.read()) {
      case Ok(:final value):
        known = value.joinedOn;
      case Err():
        return null;
    }
    final joined = <String, DateTime>{};
    for (final group in mine.groups) {
      if (known[group.id] case final day? when !fresh.contains(group.id)) {
        joined[group.id] = day;
        continue;
      }
      switch (await repository.week(group.id, weekStartFor(today))) {
        case Ok(:final value):
          joined[group.id] = [
            today,
            ...?value.byId(mine.memberId)?.stones.keys,
          ].reduce((a, b) => a.isBefore(b) ? a : b);
        case Err(failure: GroupsNotInGroupFailure()):
          if (ref.mounted) ref.invalidate(myGroupsProvider);
          return null;
        case Err():
          return null;
      }
    }
    if (await store.update((notes) => notes.copyWith(joinedOn: joined))
        case Err()) {
      return null;
    }
    _justJoined.removeAll(fresh);
    return joined.values.reduce((a, b) => a.isBefore(b) ? a : b);
  }
}
