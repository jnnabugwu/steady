import 'dart:async';

import 'package:failures/failures.dart';
import 'package:flutter/painting.dart' show Rect, Size;
import 'package:flutter_test/flutter_test.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_presentation/groups_presentation.dart';
import 'package:ui_kit/ui_kit.dart';

import 'helpers/groups_harness.dart';

/// A group's week on the Groups tab (#411).
void main() {
  // Tuesday of the week of Friday 2026-12-18.
  DateTime day(int plus) => DateTime(2026, 12, 18 + plus);

  late GroupsScreens s;
  setUp(() => s = GroupsScreens()..now = DateTime(2026, 12, 22, 9, 5));

  Future<FriendGroup> crewWith(List<String> friends) async {
    await s.member();
    final crew = await s.started();
    for (final name in friends) {
      s.groups.friendJoins(crew.id, name);
    }
    return crew;
  }

  Future<String> me() async =>
      (await s.members.memberId() as Ok<String?>).value!;
  String friend(FriendGroup group, String name) => 'friend-${group.id}-$name';

  List<String> spoken(WidgetTester tester) => [
    for (final cairn in tester.widgetList<CairnWeek>(find.byType(CairnWeek)))
      cairn.spokenLabel!,
  ];

  testWidgets("everyone's stones, you first and then as they joined, never "
      'by how many', (tester) async {
    final crew = await crewWith(['Sam', 'Alex', 'Jo']);
    s.weeks.stones[await me()] = {day(4): GroupStone.partial};
    s.weeks.stones[friend(crew, 'Jo')] = {
      for (var i = 0; i <= 4; i++) day(i): GroupStone.logged,
    };
    s.weeks.stones[friend(crew, 'Sam')] = {
      day(0): GroupStone.logged,
      day(2): GroupStone.partial,
    };
    await s.pump(tester, s.home());
    // Drawn from the back of the landscape to the front.
    expect(spoken(tester), hasLength(4));
    String sentence(int place) => tester
        .widget<CairnWeek>(
          find.descendant(
            of: byKey('groupMember_$place'),
            matching: find.byType(CairnWeek),
          ),
        )
        .spokenLabel!;
    final sentences = [for (var i = 0; i < 4; i++) sentence(i)];
    expect(
      sentences[0],
      'Your stones this week: Friday no stone, Saturday no stone, Sunday no '
      'stone, Monday no stone, today partial stone, the rest of the week '
      'still to come.',
    );
    expect(
      sentences[1],
      "Sam's stones this week: Friday full stone, Saturday no stone, Sunday "
      'partial stone, Monday no stone, today no stone, the rest of the '
      'week still to come.',
    );
    expect(
      sentences[2],
      startsWith("Alex's stones this week: Friday no stone"),
    );
    expect(
      sentences[3],
      startsWith("Jo's stones this week: Friday full stone"),
    );
    // Three at the front, the next one on the hill behind them.
    final [you, sam, alex, jo] = [
      for (var i = 0; i < 4; i++) tester.getTopLeft(byKey('groupMember_$i')),
    ];
    expect(you.dy, sam.dy);
    expect(sam.dx, greaterThan(you.dx));
    expect(alex.dy, you.dy);
    expect(alex.dx, greaterThan(sam.dx));
    expect(jo.dy, lessThan(you.dy));
    expect(find.text(GroupsWeekCopy.whatAStoneMeans), findsOneWidget);
    // You can't wave at yourself.
    expect(byKey('groupWave_${await me()}'), findsNothing);
  });

  testWidgets('VoiceOver reads one sentence per person, and never "missed" '
      'or "skipped"', (tester) async {
    final semantics = tester.ensureSemantics();
    final crew = await crewWith(['Sam']);
    s.weeks.friendWaves(from: friend(crew, 'Sam'), to: await me(), day: day(4));
    await s.pump(tester, s.home());
    expect(
      find.bySemanticsLabel(
        RegExp(r"^Sam's stones this week: .*\. Wave at Sam$"),
      ),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('Sam waved at you today'), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        RegExp('missed|skipped|not checked in|streak', caseSensitive: false),
      ),
      findsNothing,
    );
    semantics.dispose();
  });

  testWidgets('eight people fit, scrolling', (tester) async {
    await crewWith([for (var i = 1; i < 8; i++) 'Friend $i']);
    await s.pump(tester, s.home());
    expect(find.byType(CairnWeek), findsNWidgets(8));
    // A color each, none twice; the person's own has none.
    final colors = [
      for (final cairn in tester.widgetList<CairnWeek>(find.byType(CairnWeek)))
        cairn.color,
    ];
    expect(colors.toSet(), hasLength(8));
    expect(colors.where((color) => color == null), hasLength(1));
    await tester.ensureVisible(byKey('groupInvite'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('VoiceOver reads the front shelf first', (tester) async {
    final semantics = tester.ensureSemantics();
    await crewWith(['Sam', 'Alex', 'Jo']);
    await s.pump(tester, s.home());
    final read = [
      for (final node in tester.semantics.simulatedAccessibilityTraversal())
        if (node.label.contains('stones this week'))
          node.label.split(' ').first,
    ];
    expect(read, ['Your', "Sam's", "Alex's", "Jo's"]);
    semantics.dispose();
  });

  testWidgets('fits at three times the text size, one across', (tester) async {
    final crew = await crewWith(['Alexandria the long name']);
    s.weeks.friendWaves(
      from: friend(crew, 'Alexandria the long name'),
      to: await me(),
      day: day(4),
    );
    await s.pump(tester, s.home(), textScale: 3);
    expect(tester.takeException(), isNull);
    expect(
      tester.getTopLeft(byKey('groupMember_0')).dy,
      greaterThanOrEqualTo(tester.getBottomLeft(byKey('groupMember_1')).dy),
    );
    await tapKey(
      tester,
      'groupWave_${friend(crew, 'Alexandria the long name')}',
    );
    expect(tester.takeException(), isNull);
    await tapKey(tester, 'waveLine_hopeTodaysGood');
    await tapKey(tester, 'waveSheetSend');
    expect(tester.takeException(), isNull);
    // Under their name, and where Wave back was.
    expect(find.text('Waved'), findsNWidgets(2));
  });

  testWidgets('waving: one a day, and the button says it is done', (
    tester,
  ) async {
    final crew = await crewWith(['Sam']);
    final wave = 'groupWave_${friend(crew, 'Sam')}';
    await s.pump(tester, s.home());
    expect(tester.getSize(byKey(wave)).height, greaterThanOrEqualTo(44));
    await tapKey(tester, wave);
    expect(find.text('Wave at Sam'), findsOneWidget);
    await tapKey(tester, 'waveSheetSend');
    expect(byKey('waveSheet'), findsNothing);
    expect(find.text('Waved'), findsOneWidget);
    // Tapping them again does nothing.
    await tapKey(tester, wave);
    expect(byKey('waveSheet'), findsNothing);
    expect(s.weeks.calls.where((c) => c == 'wave'), hasLength(1));
    expect(
      s.weeks.sentWith(from: await me(), to: friend(crew, 'Sam'), day: day(4)),
      isNull,
    );
  });

  testWidgets("the friend's own stack is at the top of the sheet, where "
      'there is room', (tester) async {
    final crew = await crewWith(['Sam', 'Alex']);
    await s.pump(tester, s.home());
    CairnWeek stackIn(String key) => tester.widget(
      find.descendant(of: byKey(key), matching: find.byType(CairnWeek)),
    );
    final alex = stackIn('groupMember_2');
    await tapKey(tester, 'groupWave_${friend(crew, 'Alex')}');
    final onSheet = stackIn('waveSheetStack');
    expect(onSheet.spokenLabel, alex.spokenLabel);
    expect(onSheet.color, alex.color);
    expect(onSheet.seed, alex.seed);

    tester.view.physicalSize = const Size(375, 667) * 3;
    await tester.pumpAndSettle();
    expect(byKey('waveSheetStack'), findsNothing);
    await tapKey(tester, 'waveSheetClose');
    expect(byKey('waveSheet'), findsNothing);
  });

  testWidgets('the sheet has every line, and one goes with the wave', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final crew = await crewWith(['Sam']);
    await s.pump(tester, s.home());
    await tapKey(tester, 'groupWave_${friend(crew, 'Sam')}');
    for (final line in WaveLine.values) {
      expect(find.text(line.words), findsOneWidget);
      expect(
        tester.getSize(byKey('waveLine_${line.name}')).height,
        greaterThanOrEqualTo(44),
      );
    }
    bool selected(WaveLine line) => tester
        .getSemantics(find.bySemanticsLabel(line.words))
        .flagsCollection
        .isSelected
        .toBoolOrNull()!;
    // One at a time, and VoiceOver says which.
    await tapKey(tester, 'waveLine_thankYou');
    await tapKey(tester, 'waveLine_rootingForYou');
    expect(selected(WaveLine.rootingForYou), isTrue);
    expect(selected(WaveLine.thankYou), isFalse);
    await tapKey(tester, 'waveSheetSend');
    expect(
      find.bySemanticsLabel(
        RegExp(r'You waved at Sam today: Rooting for you$'),
      ),
      findsOneWidget,
    );
    expect(
      s.weeks.sentWith(from: await me(), to: friend(crew, 'Sam'), day: day(4)),
      WaveLine.rootingForYou,
    );
    semantics.dispose();
  });

  testWidgets('tapping a picked line unpicks it; closing sends nothing', (
    tester,
  ) async {
    final crew = await crewWith(['Sam']);
    final sam = friend(crew, 'Sam');
    await s.pump(tester, s.home());
    await tapKey(tester, 'groupWave_$sam');
    await tapKey(tester, 'waveLine_thankYou');
    await tapKey(tester, 'waveSheetClose');
    expect(byKey('waveSheet'), findsNothing);
    expect(s.weeks.calls, isNot(contains('wave')));
    await tapKey(tester, 'groupWave_$sam');
    await tapKey(tester, 'waveLine_thankYou');
    await tapKey(tester, 'waveLine_thankYou');
    await tapKey(tester, 'waveSheetSend');
    expect(find.text('Waved'), findsOneWidget);
    expect(s.weeks.sentWith(from: await me(), to: sam, day: day(4)), isNull);
  });

  testWidgets('the Stickers tab has the ten Better together ones, and one '
      'goes with the wave; nothing about any other (#473)', (tester) async {
    final semantics = tester.ensureSemantics();
    final crew = await crewWith(['Sam']);
    await s.pump(tester, s.home());
    await tapKey(tester, 'groupWave_${friend(crew, 'Sam')}');
    expect(find.byType(CharlesStickerArt), findsNothing);
    await tapKey(tester, 'waveTab_stickers');
    expect(find.text('Better together'), findsOneWidget);
    expect(find.text('Yours'), findsNothing);
    expect(
      tester
          .widgetList<CharlesStickerArt>(find.byType(CharlesStickerArt))
          .map((art) => art.sticker.name),
      WaveSticker.betterTogether.map((sticker) => sticker.name),
    );
    await tapKey(tester, 'waveSticker_danceWithMe');
    expect(
      tester
          .getSemantics(find.bySemanticsLabel('Dance with me sticker'))
          .flagsCollection
          .isSelected
          .toBoolOrNull(),
      isTrue,
    );
    await tapKey(tester, 'waveSheetSend');
    expect(
      find.bySemanticsLabel(
        RegExp(r'You waved at Sam today: Dance with me sticker$'),
      ),
      findsOneWidget,
    );
    expect(
      s.weeks.sentWith(from: await me(), to: friend(crew, 'Sam'), day: day(4)),
      WaveSticker.danceWithMe,
    );
    semantics.dispose();
  });

  testWidgets('a line or a sticker, never both, and never one that is off '
      'screen', (tester) async {
    final crew = await crewWith(['Sam']);
    await s.pump(tester, s.home());
    await tapKey(tester, 'groupWave_${friend(crew, 'Sam')}');
    await tapKey(tester, 'waveLine_thankYou');
    await tapKey(tester, 'waveTab_stickers');
    await tapKey(tester, 'waveSheetSend');
    expect(
      s.weeks.sentWith(from: await me(), to: friend(crew, 'Sam'), day: day(4)),
      isNull,
    );
    expect(find.text('Waved'), findsOneWidget);
  });

  testWidgets("the ones they've unlocked are first, three across", (
    tester,
  ) async {
    s.stickers.kept = const UnlockedStickers(
      unlocked: [
        WaveSticker.fullCairn,
        WaveSticker.hiThere,
        WaveSticker.gymTime,
        WaveSticker.catNap,
      ],
    );
    final crew = await crewWith(['Sam']);
    await s.pump(tester, s.home());
    await tapKey(tester, 'groupWave_${friend(crew, 'Sam')}');
    await tapKey(tester, 'waveTab_stickers');
    Rect at(WaveSticker sticker) =>
        tester.getRect(byKey('waveSticker_${sticker.name}'));
    expect(at(WaveSticker.hiThere).top, at(WaveSticker.catNap).top);
    expect(
      at(WaveSticker.fullCairn).top,
      greaterThan(at(WaveSticker.catNap).bottom),
    );
    expect(
      tester.getTopLeft(find.text('Better together')).dy,
      greaterThan(at(WaveSticker.fullCairn).bottom),
    );
    expect(
      at(WaveSticker.stargazing).width,
      greaterThan(at(WaveSticker.catNap).width * 1.3),
    );
  });

  for (final (size, textScale) in [
    (const Size(390, 844), 1.0),
    (const Size(320, 568), 1.0),
    (const Size(320, 568), 2.0),
    (const Size(375, 667), 3.0),
  ]) {
    testWidgets('Send wave stays in place while the stickers scroll: '
        '${size.width.toInt()} wide, text at $textScale', (tester) async {
      final crew = await crewWith(['Alexandria the long name']);
      final id = friend(crew, 'Alexandria the long name');
      await s.pump(tester, s.home(), textScale: textScale);
      tester.view.physicalSize = size * 3;
      await tester.pumpAndSettle();
      await tapKey(tester, 'groupWave_$id');
      await tapKey(tester, 'waveTab_stickers');
      final send = tester.getRect(byKey('waveSheetSend'));
      expect(send.bottom, lessThan(size.height));
      await tapKey(tester, 'waveSticker_danceWithMe');
      expect(tester.getRect(byKey('waveSheetSend')), send);
      expect(
        tester.getRect(byKey('waveSticker_danceWithMe')).bottom,
        lessThanOrEqualTo(send.top),
      );
      expect(tester.takeException(), isNull);
      // A problem fits too.
      s.weeks.failNext = const GroupsOfflineFailure();
      await tapKey(tester, 'waveSheetSend');
      expect(
        tester.getTopLeft(byKey('groupWaveProblem')).dy,
        inInclusiveRange(0, size.height),
      );
      expect(
        tester.getRect(byKey('waveSheetSend')).bottom,
        lessThan(size.height),
      );
      await tapKey(tester, 'waveSheetSend');
      expect(byKey('waveSheet'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets("while it's sent, the sheet stays and nothing in it answers", (
    tester,
  ) async {
    final crew = await crewWith(['Sam']);
    await s.pump(tester, s.home());
    await tapKey(tester, 'groupWave_${friend(crew, 'Sam')}');
    s.weeks.holdWaves = Completer<void>();
    await tester.tap(byKey('waveSheetSend'));
    await tester.pump();
    expect(enabled(tester, 'waveSheetSend'), isFalse);
    // Outside the sheet, which otherwise closes it.
    await tester.tapAt(const Offset(195, 20));
    await tester.pump(const Duration(seconds: 1));
    expect(byKey('waveSheet'), findsOneWidget);
    s.weeks.holdWaves!.complete();
    await tester.pumpAndSettle();
    expect(byKey('waveSheet'), findsNothing);
    expect(s.weeks.calls.where((c) => c == 'wave'), hasLength(1));
  });

  testWidgets('a friend waved: said once the group is open, which takes it '
      'off Today', (tester) async {
    final crew = await crewWith(['Sam', 'Alex']);
    s.weeks
      ..friendWaves(from: friend(crew, 'Sam'), to: await me(), day: day(4))
      ..friendWaves(from: friend(crew, 'Alex'), to: await me(), day: day(3));
    await s.pump(tester, s.home());
    expect(find.text('Sam waved at you today'), findsOneWidget);
    // Yesterday where Alex is: which day it was here can't be told.
    expect(find.text('Alex waved at you'), findsOneWidget);
    expect(s.container.read(groupWavesProvider).every((w) => w.opened), isTrue);
  });

  testWidgets('what came with a wave is under it: the line, or the sticker, '
      'which VoiceOver reads by name (#471)', (tester) async {
    final semantics = tester.ensureSemantics();
    final crew = await crewWith(['Sam', 'Alex', 'Kim']);
    final [sam, alex, kim] = [
      for (final name in ['Sam', 'Alex', 'Kim']) friend(crew, name),
    ];
    s.weeks
      ..friendWaves(
        from: sam,
        to: await me(),
        day: day(4),
        extra: WaveLine.hopeTodaysGood,
      )
      ..friendWaves(
        from: alex,
        to: await me(),
        day: day(4),
        extra: WaveSticker.highFive,
      )
      ..friendWaves(from: kim, to: await me(), day: day(4));
    await s.pump(tester, s.home());
    Finder on(String id, Finder what) =>
        find.descendant(of: byKey('groupWaveCarried_$id'), matching: what);
    expect(
      on(sam, find.text('“${WaveLine.hopeTodaysGood.words}”')),
      findsOneWidget,
    );
    expect(
      tester
          .widget<CharlesStickerArt>(on(alex, find.byType(CharlesStickerArt)))
          .sticker,
      CharlesSticker.highFive,
    );
    expect(find.bySemanticsLabel('High five sticker'), findsOneWidget);
    expect(byKey('groupWaveCarried_$kim'), findsNothing);
    semantics.dispose();
  });

  testWidgets('a sticker fits at three times the text size', (tester) async {
    final crew = await crewWith(['Sam']);
    s.weeks.friendWaves(
      from: friend(crew, 'Sam'),
      to: await me(),
      day: day(4),
      extra: WaveSticker.wholeCrew,
    );
    await s.pump(tester, s.home(), textScale: 3);
    expect(find.byType(CharlesStickerArt), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('every sticker has its drawing', () {
    for (final sticker in WaveSticker.values) {
      expect(sticker.art.name, sticker.name);
    }
    expect(WaveSticker.betterTogether, hasLength(10));
  });

  testWidgets('a tab that is not on screen opens nothing, and reads again '
      'when it comes back', (tester) async {
    final crew = await crewWith(['Sam']);
    await s.pump(tester, s.home());
    s.onScreen.value = false;
    await tester.pumpAndSettle();
    s.weeks.friendWaves(from: friend(crew, 'Sam'), to: await me(), day: day(4));
    s.weeks.stones[friend(crew, 'Sam')] = {day(4): GroupStone.logged};
    await s.container.read(groupWavesProvider.notifier).refreshWaves();
    await tester.pumpAndSettle();
    expect(s.container.read(groupWavesProvider).single.opened, isFalse);
    expect(spoken(tester).last, contains('today no stone'));
    s.onScreen.value = true;
    await tester.pumpAndSettle();
    expect(s.container.read(groupWavesProvider).single.opened, isTrue);
    expect(spoken(tester).last, contains('today full stone'));
  });

  group('when the week cannot be read', () {
    test('every failure is covered', expectEveryFailureListed);

    for (final failure in everyGroupsFailure) {
      testWidgets('for the first time: ${failure.runtimeType}', (tester) async {
        await crewWith(['Sam']);
        s.weeks.failNext = failure;
        await s.pump(tester, s.home());
        expect(find.text(GroupsCopy.problem(failure)), findsOneWidget);
        expect(find.byType(CairnWeek), findsNothing);
        expect(byKey('groupWeekLastLoaded'), findsNothing);
        if (failure is GroupsConsentNotGivenFailure) return;
        await tapKey(tester, 'groupsTryAgain');
        expect(find.byType(CairnWeek), findsNWidgets(2));
      });

      testWidgets('after it was: ${failure.runtimeType}', (tester) async {
        final crew = await crewWith(['Sam']);
        await s.pump(tester, s.home());
        s.now = DateTime(2026, 12, 22, 21, 30);
        s.weeks.failNext = failure;
        s.container.invalidate(groupWeekProvider(crew.id));
        await tester.pumpAndSettle();
        expect(find.text(GroupsCopy.problem(failure)), findsOneWidget);
        final keeps = canShowLastGroupWeek(failure);
        expect(find.byType(CairnWeek), findsNWidgets(keeps ? 2 : 0));
        expect(
          find.text('This is from Tuesday at 9:05 AM.'),
          keeps ? findsOneWidget : findsNothing,
        );
      });

      testWidgets('a wave: ${failure.runtimeType}', (tester) async {
        final crew = await crewWith(['Sam']);
        await s.pump(tester, s.home());
        s.weeks.failNext = failure;
        await tapKey(tester, 'groupWave_${friend(crew, 'Sam')}');
        await tapKey(tester, 'waveLine_thankYou');
        await tapKey(tester, 'waveSheetSend');
        // It stays open, with the pick, and sends when tried again.
        expect(byKey('groupWaveProblem'), findsOneWidget);
        await tapKey(tester, 'waveSheetSend');
        expect(byKey('waveSheet'), findsNothing);
        expect(
          s.weeks.sentWith(
            from: await me(),
            to: friend(crew, 'Sam'),
            day: day(4),
          ),
          WaveLine.thankYou,
        );
      });
    }
  });

  testWidgets('taken out of the group: the tab reads the groups again and '
      'says so', (tester) async {
    final crew = await crewWith(['Sam']);
    await s.pump(tester, s.home(groupId: crew.id));
    s.groups.takeOut(crew.id, await me());
    s.container.invalidate(groupWeekProvider(crew.id));
    await tester.pumpAndSettle();
    expect(find.text("You're no longer in this group."), findsOneWidget);
    expect(find.byType(CairnWeek), findsNothing);
  });

  testWidgets("yesterday's wave stays in the notification center, and opening "
      'the group still opens it (#480)', (tester) async {
    final crew = await crewWith(['Sam']);
    s.weeks.friendWaves(from: friend(crew, 'Sam'), to: await me(), day: day(4));
    final waves = s.container.read(groupWavesProvider.notifier);
    await waves.refreshWaves();
    s.now = s.now.add(const Duration(days: 1));
    s.container.invalidate(groupsTodayProvider);
    expect(s.container.read(groupWavesProvider).single.opened, isFalse);
    await s.pump(tester, s.home(groupId: crew.id));
    expect(find.textContaining('waved at you'), findsNothing);
    expect(s.container.read(groupWavesProvider).single.opened, isTrue);
  });

  test('the words blame nobody and count nothing', () {
    final words = [
      GroupsWeekCopy.whatAStoneMeans,
      GroupsWeekCopy.waveBack,
      GroupsWeekCopy.wavedAtYou('Sam', today: true),
      GroupsWeekCopy.loading,
    ].join(' ').toLowerCase();
    expect(
      words,
      isNot(matches(RegExp('missed|skipped|streak|logged|food|promise'))),
    );
  });

  test('the last loaded time, on both clocks', () {
    String at(int hour, {required bool use24Hour}) => GroupsWeekCopy.lastLoaded(
      DateTime(2026, 12, 22, hour, 5),
      use24Hour: use24Hour,
    );
    expect(at(0, use24Hour: false), 'This is from Tuesday at 12:05 AM.');
    expect(at(12, use24Hour: false), 'This is from Tuesday at 12:05 PM.');
    expect(at(21, use24Hour: false), 'This is from Tuesday at 9:05 PM.');
    expect(at(9, use24Hour: true), 'This is from Tuesday at 09:05.');
  });
}
