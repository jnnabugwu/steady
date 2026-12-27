import 'package:analytics/analytics.dart';
import 'package:checkin_domain/checkin_domain.dart';
import 'package:failures/failures.dart';
import 'package:flutter/widgets.dart' show Builder;
import 'package:flutter_test/flutter_test.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_presentation/groups_presentation.dart';

import 'helpers/groups_harness.dart';

/// Unlocking stickers (#474). The rule itself is `groups_domain`'s.
void main() {
  // The Thursday of the week of Friday 2026-12-18.
  final thursday = DateTime(2026, 12, 24);
  DateTime day(int plus) => DateTime(2026, 12, 18 + plus);

  late GroupsScreens s;
  setUp(() {
    s = GroupsScreens()..now = DateTime(2026, 12, 24, 20);
    s.groups.memberSince = day(0);
    for (var i = 0; i < 7; i++) {
      // Full and partial days are the same here.
      s.checkIns.days[day(i)] = i.isEven
          ? CheckInStatus.logged
          : CheckInStatus.partial;
    }
  });

  Future<void> sync() =>
      s.container.read(groupsWeekSyncProvider.notifier).syncGroupsWeek();
  Future<UnlockedStickers> unlocks() =>
      s.container.read(stickerUnlocksProvider.future);
  int events() => s.analytics.events
      .where((e) => e.name == AnalyticsEvent.stickerUnlocked().name)
      .length;

  Future<FriendGroup> inCrew() async {
    addTearDown(s.container.dispose);
    await s.member();
    return await s.started();
  }

  test('the seventh stone brings one, and a full week Full cairn with it: '
      'kept, waiting to be shown once, and each an event', () async {
    await inCrew();
    s.checkIns.days[thursday] = CheckInStatus.skipped;
    await sync();
    expect((await unlocks()).unlocked, isEmpty);
    s.checkIns.days[thursday] = CheckInStatus.partial;
    await sync();
    const both = [WaveSticker.hiThere, WaveSticker.fullCairn];
    expect((await unlocks()).toShow, both);
    expect(s.stickers.kept.unlocked, both);
    expect(s.container.read(yourStickersProvider), both.reversed);
    expect(events(), 2);

    await s.container.read(stickerUnlocksProvider.notifier).newStickersShown();
    // Changed back, and again: still theirs, and nothing new.
    s.checkIns.days[thursday] = CheckInStatus.skipped;
    await sync();
    s.checkIns.days[thursday] = CheckInStatus.logged;
    await sync();
    expect(s.stickers.kept, const UnlockedStickers(unlocked: both));
    expect(events(), 2);
  });

  test('nothing for someone in no group, and it is kept after they '
      'leave', () async {
    addTearDown(s.container.dispose);
    await s.member();
    await sync();
    expect(s.stickers.kept, const UnlockedStickers());
    final crew = await s.started();
    await sync();
    expect(s.stickers.kept.unlocked, isNotEmpty);
    s.groups.goes(crew.id, (await s.members.memberId() as Ok<String?>).value!);
    await sync();
    expect(s.stickers.kept.unlocked, isNotEmpty);
  });

  test('a check-in that cannot be read, a store that fails or an older server '
      'adds nothing', () async {
    await inCrew();
    s.checkIns.unreadable.add(day(1));
    await sync();
    s.checkIns.unreadable.clear();
    s.stickers.failure = const UnknownFailure('no');
    await sync();
    s.stickers.failure = null;
    s.groups.memberSince = null;
    await sync();
    expect((await unlocks()).unlocked, isEmpty);
    expect(events(), 0);
  });

  test('deleting group data forgets them', () async {
    await inCrew();
    await sync();
    final sub = s.container.listen(
      deleteGroupDataControllerProvider,
      (_, _) {},
    );
    addTearDown(sub.close);
    await s.container
        .read(deleteGroupDataControllerProvider.notifier)
        .deleteGroupData();
    expect(s.stickers.kept, const UnlockedStickers());
    expect((await unlocks()).unlocked, isEmpty);
  });

  test('the first group with someone they have not waved at today', () async {
    final crew = await inCrew();
    final hikers = await s.started('Hikers');
    s.groups
      ..friendJoins(crew.id, 'Sam')
      ..friendJoins(hikers.id, 'Alex');
    final mine = (await s.groups.myGroups() as Ok<MyGroups>).value;
    final sam = 'friend-${crew.id}-Sam';
    final alex = 'friend-${hikers.id}-Alex';
    expect(groupWithSomeoneToWaveAt(mine, const []), crew.id);
    expect(groupWithSomeoneToWaveAt(mine, [sam]), hikers.id);
    expect(groupWithSomeoneToWaveAt(mine, [sam, alex]), isNull);
    expect(groupWithSomeoneToWaveAt(const MyGroups(), const []), isNull);
  });

  testWidgets('waving with the chosen one: the sheet opens on it until it is '
      'sent', (tester) async {
    s.stickers.kept = const UnlockedStickers(unlocked: [WaveSticker.hiThere]);
    await s.member();
    final crew = await s.started();
    s.groups
      ..friendJoins(crew.id, 'Sam')
      ..friendJoins(crew.id, 'Alex');
    await s.pump(tester, s.home());
    s.container
        .read(stickerToSendProvider.notifier)
        .chooseSticker(WaveSticker.hiThere);
    await tapKey(tester, 'groupWave_friend-${crew.id}-Sam');
    expect(find.text('Better together'), findsOneWidget);
    await tapKey(tester, 'waveSheetClose');
    // Someone else instead.
    await tapKey(tester, 'groupWave_friend-${crew.id}-Alex');
    await tapKey(tester, 'waveSheetSend');
    expect(
      s.weeks.sentWith(
        from: (await s.members.memberId() as Ok<String?>).value!,
        to: 'friend-${crew.id}-Alex',
        day: thursday,
      ),
      WaveSticker.hiThere,
    );
    await tapKey(tester, 'groupWave_friend-${crew.id}-Sam');
    expect(find.text('Better together'), findsNothing);
  });

  testWidgets('leaving the group without sending it forgets the choice', (
    tester,
  ) async {
    await s.member();
    await s.started();
    await s.pump(tester, s.home());
    s.container
        .read(stickerToSendProvider.notifier)
        .chooseSticker(WaveSticker.hiThere);
    s.onScreen.value = false;
    await tester.pumpAndSettle();
    expect(s.container.read(stickerToSendProvider), isNull);
  });

  group('the sheet', () {
    late bool? answer;
    Future<void> open(
      WidgetTester tester,
      List<WaveSticker> stickers, {
      bool canSend = true,
      bool weekEndsToday = true,
      bool moreToCome = true,
      double textScale = 1,
    }) async {
      answer = null;
      await s.pump(
        tester,
        Builder(
          builder: (context) => GroupsButtonForTest(
            onPressed: () async => answer = await showNewStickersSheet(
              context,
              stickers: stickers,
              canSend: canSend,
              weekEndsToday: weekEndsToday,
              moreToCome: moreToCome,
            ),
          ),
        ),
        textScale: textScale,
      );
      await tapKey(tester, 'open');
      expect(tester.takeException(), isNull);
    }

    testWidgets('one: what it is, Choose a friend and Not now', (tester) async {
      await open(tester, [WaveSticker.catNap]);
      expect(find.text('You have a new sticker'), findsOneWidget);
      expect(
        find.text('Cat nap is yours to keep. Send it to a friend with a wave.'),
        findsOneWidget,
      );
      await tapKey(tester, 'newStickersChoose');
      expect(answer, isTrue);
      await tapKey(tester, 'open');
      await tapKey(tester, 'newStickersNotNow');
      expect(answer, isFalse);
    });

    testWidgets('nobody left to wave at: only Done; and nothing about more '
        'after the last', (tester) async {
      await open(
        tester,
        [WaveSticker.swimDay],
        canSend: false,
        moreToCome: false,
      );
      expect(find.text('Swim day is yours to keep.'), findsOneWidget);
      expect(find.textContaining('seven stones'), findsNothing);
      expect(byKey('newStickersChoose'), findsNothing);
      expect(byKey('newStickersNotNow'), findsNothing);
      await tapKey(tester, 'newStickersDone');
      expect(answer, isFalse);
    });

    testWidgets('fits at three times the text size', (tester) async {
      await open(tester, [
        WaveSticker.hiThere,
        WaveSticker.fullCairn,
      ], textScale: 3);
      await tapKey(tester, 'newStickersChoose');
      expect(answer, isTrue);
    });

    test('the words', () {
      String words(List<WaveSticker> stickers, {bool thursday = true}) =>
          GroupsWeekCopy.yoursToKeep(
            stickers,
            weekEndsToday: thursday,
            canSend: false,
          );
      const cairn = WaveSticker.fullCairn;
      const nap = WaveSticker.catNap;
      expect(
        words([cairn]),
        'A stone every day this week. Full cairn is yours to keep.',
      );
      // Answered on the lock screen on Thursday, opened on Friday.
      expect(
        words([cairn], thursday: false),
        startsWith('A stone every day, for a whole week.'),
      );
      expect(
        words([nap, cairn]),
        'A stone every day this week. Full cairn is yours to keep, and so is '
        'Cat nap.',
      );
      expect(
        words([nap, WaveSticker.thankYou, WaveSticker.waterBreak]),
        'Cat nap, Thank you and Water break are yours to keep.',
      );
    });
  });
}
