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

  /// Someone in [name].
  Future<FriendGroup> inGroup([String name = 'Crew']) async {
    if (s.members.names.isEmpty) await s.member();
    final group = await s.started(name);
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
    s.notes.notes = GroupsWeekNotes(wavedOn: {'old': friday});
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

  test('a group joined today gets the whole week, and none before '
      'it (#477)', () async {
    await s.member();
    for (var i = -7; i <= 4; i++) {
      s.checkIns.days[day(i)] = CheckInStatus.logged;
    }
    s.checkIns.days[day(1)] = CheckInStatus.skipped;
    final crew = await s.started();
    s.weeks.joinedOn[(groupId: crew.id, memberId: await me())] = tuesday;
    await sync.syncGroupsWeek();
    final whole = {
      for (final i in [0, 2, 3, 4]) day(i): GroupStone.logged,
    };
    expect(s.weeks.sent.single, StoneWeek(start: friday, stones: whole));
    expect(await friendsSee(crew.id), whole);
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
