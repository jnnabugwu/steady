import 'dart:async';

import 'package:checkin_domain/checkin_domain.dart';
import 'package:failures/failures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_presentation/groups_presentation.dart';

import 'helpers/groups_harness.dart';

/// Sending the person's stones (#411). The server is the in-memory one,
/// which `groups_data`'s contract holds to the hosted one's behaviour.
void main() {
  // The week of Friday 2026-12-18, on its Tuesday.
  final friday = DateTime(2026, 12, 18);
  DateTime day(int plus) => DateTime(2026, 12, 18 + plus);
  final tuesday = day(4);

  late GroupsScreens s;
  late GroupsWeekSync sync;
  setUp(() {
    s = GroupsScreens()..now = DateTime(2026, 12, 22, 9);
    addTearDown(s.container.dispose);
    sync = s.container.read(groupsWeekSyncProvider.notifier);
  });

  Future<String> me() async =>
      (await s.members.memberId() as Ok<String?>).value!;

  /// Someone who has been in [name] since before this week.
  Future<FriendGroup> inGroup([String name = 'Crew']) async {
    if (s.members.names.isEmpty) await s.member();
    final group = await s.started(name);
    s.notes.notes = s.notes.notes.copyWith(
      joinedOn: {...s.notes.notes.joinedOn, group.id: DateTime(2026, 12)},
    );
    s.weeks.calls.clear();
    s.groups.calls.clear();
    return group;
  }

  Future<Map<DateTime, GroupStone>> friendsSee(String groupId) async =>
      (await s.weeks.week(groupId, friday) as Ok<GroupWeek>).value
          .byId(await me())!
          .stones;

  test('a stone has no way to say "skipped"', () {
    expect(GroupStone.values.map((v) => v.name), ['logged', 'partial']);
    expect(groupStoneFor(CheckInStatus.logged), GroupStone.logged);
    expect(groupStoneFor(CheckInStatus.partial), GroupStone.partial);
    expect(groupStoneFor(CheckInStatus.skipped), isNull);
    expect(groupStoneFor(null), isNull);
  });

  test('sends the whole week so far, without the skipped day', () async {
    final crew = await inGroup();
    s.checkIns.days.addAll({
      DateTime(2026, 12, 17): CheckInStatus.logged,
      friday: CheckInStatus.logged,
      day(1): CheckInStatus.skipped,
      day(2): CheckInStatus.partial,
      // Tomorrow, as from a clock that was ahead.
      day(5): CheckInStatus.logged,
    });
    await sync.syncGroupsWeek();
    expect(s.weeks.sent, [
      StoneWeek(
        start: friday,
        stones: {friday: GroupStone.logged, day(2): GroupStone.partial},
      ),
    ]);
    expect(await friendsSee(crew.id), s.weeks.sent.single.stones);
  });

  test('a check-in changed from fully to skipped takes the stone '
      'away', () async {
    final crew = await inGroup();
    s.checkIns.days[tuesday] = CheckInStatus.logged;
    await sync.syncGroupsWeek();
    expect(await friendsSee(crew.id), {tuesday: GroupStone.logged});
    s.checkIns.days[tuesday] = CheckInStatus.skipped;
    await sync.syncGroupsWeek();
    expect(s.weeks.sent.last.stones, isEmpty);
    expect(await friendsSee(crew.id), isEmpty);
  });

  test('without consent, nothing is asked or sent', () async {
    await inGroup();
    s
      ..withoutConsent()
      ..checkIns.days[tuesday] = CheckInStatus.logged;
    final before = s.members.requests;
    await sync.syncGroupsWeek();
    expect(s.members.requests, before);
  });

  test('with no member, nothing is asked', () async {
    await sync.syncGroupsWeek();
    expect(s.members.requests, 0);
  });

  test('in no group, only the groups are asked for, and what was '
      'remembered goes', () async {
    await s.member();
    s.notes.notes = GroupsWeekNotes(joinedOn: {'old': friday});
    await sync.syncGroupsWeek();
    expect(s.groups.calls, ['list']);
    expect(s.weeks.calls, isEmpty);
    expect(s.notes.notes, const GroupsWeekNotes());
  });

  test('a week with no stones still makes a request: being here is what '
      'counts', () async {
    await inGroup();
    await sync.syncGroupsWeek();
    expect(s.groups.calls, ['list']);
    expect(s.weeks.sent.single.stones, isEmpty);
  });

  group('the day they joined', () {
    test("is today for a group they just joined: earlier days aren't "
        'sent', () async {
      await s.member();
      for (var i = 0; i <= 4; i++) {
        s.checkIns.days[day(i)] = CheckInStatus.logged;
      }
      final crew = await s.started();
      await sync.groupJoined(crew.id);
      expect(s.weeks.sent.single.stones, {tuesday: GroupStone.logged});
      // The next day, today's and the day they joined.
      s
        ..now = DateTime(2026, 12, 23, 9)
        ..checkIns.days[day(5)] = CheckInStatus.partial;
      s.container.invalidate(groupsTodayProvider);
      await sync.syncGroupsWeek();
      expect(s.weeks.sent.last.stones, {
        tuesday: GroupStone.logged,
        day(5): GroupStone.partial,
      });
    });

    test('on a new iPhone, is the earliest stone the group already '
        'shows', () async {
      await s.member();
      final crew = await s.started();
      s.weeks.stones[await me()] = {day(1): GroupStone.logged};
      for (var i = 0; i <= 4; i++) {
        s.checkIns.days[day(i)] = CheckInStatus.logged;
      }
      await sync.syncGroupsWeek();
      expect(s.weeks.sent.single.stones.keys, [
        for (var i = 1; i <= 4; i++) day(i),
      ]);
      expect(s.notes.notes.joinedOn, {crew.id: day(1)});
    });

    test('is the earliest of their groups; leaving that one forgets '
        'it', () async {
      final old = await inGroup();
      for (var i = 0; i <= 4; i++) {
        s.checkIns.days[day(i)] = CheckInStatus.logged;
      }
      final next = await s.started('Hikers');
      await sync.groupJoined(next.id);
      expect(s.weeks.sent.last.stones, hasLength(5));
      expect(s.notes.notes.joinedOn[next.id], isNot(friday));

      s.groups.takeOut(old.id, await me());
      // The server deletes nothing of theirs while they're in another.
      s.notes.notes = s.notes.notes.copyWith(
        joinedOn: {...s.notes.notes.joinedOn, next.id: tuesday},
      );
      await sync.syncGroupsWeek();
      expect(s.weeks.sent.last.stones, {tuesday: GroupStone.logged});
      expect(s.notes.notes.joinedOn.keys, [next.id]);
    });

    test('is found again for a group they left and rejoined', () async {
      final crew = await inGroup();
      s.checkIns.days.addAll({
        friday: CheckInStatus.logged,
        tuesday: CheckInStatus.logged,
      });
      await sync.groupJoined(crew.id);
      expect(s.weeks.sent.single.stones, {tuesday: GroupStone.logged});
    });

    test("can't be told: nothing is sent, and the next run "
        'tries again', () async {
      await s.member();
      await s.started();
      s.checkIns.days[tuesday] = CheckInStatus.logged;
      s.weeks.failNext = const GroupsOfflineFailure();
      await sync.syncGroupsWeek();
      expect(s.weeks.sent, isEmpty);
      await sync.syncGroupsWeek();
      expect(s.weeks.sent, hasLength(1));
    });
  });

  test("a check-in that can't be read stops the week: it would lose its "
      'stone', () async {
    await inGroup();
    s.checkIns.unreadable.add(friday);
    await sync.syncGroupsWeek();
    expect(s.weeks.sent, isEmpty);
  });

  for (final failure in everyGroupsFailure) {
    test('a send that fails is dropped, and the next one has the whole '
        'week (${failure.runtimeType})', () async {
      await inGroup();
      s.checkIns.days[friday] = CheckInStatus.logged;
      s.weeks.failNext = failure;
      await sync.syncGroupsWeek();
      expect(s.weeks.sent, isEmpty);
      s.checkIns.days[tuesday] = CheckInStatus.partial;
      await sync.syncGroupsWeek();
      expect(s.weeks.sent.single.stones, {
        friday: GroupStone.logged,
        tuesday: GroupStone.partial,
      });
    });
  }

  test('"no such group" to a send reads the groups again', () async {
    await inGroup();
    final shown = s.container.listen(myGroupsProvider, (_, _) {});
    await s.container.read(myGroupsProvider.future);
    s.weeks.failNext = const GroupsNotInGroupFailure();
    final before = s.groups.calls.length;
    await sync.syncGroupsWeek();
    await s.container.read(myGroupsProvider.future);
    expect(s.groups.calls.length, before + 2);
    shown.close();
  });

  test('calls during a run share one more, with the check-ins as they are '
      'then', () async {
    await inGroup();
    s.checkIns.hold = Completer<void>();
    s.checkIns.days[tuesday] = CheckInStatus.logged;
    final first = sync.syncGroupsWeek();
    await pumpEventQueue();
    final others = [sync.syncGroupsWeek(), sync.syncGroupsWeek()];
    s.checkIns.hold!.complete();
    s.checkIns.hold = null;
    await first;
    s.checkIns.days[tuesday] = CheckInStatus.partial;
    await Future.wait(others);
    expect(s.weeks.sent, hasLength(2));
    expect(s.weeks.sent.last.stones, {tuesday: GroupStone.partial});
  });
}
