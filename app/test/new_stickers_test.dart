import 'package:analytics/analytics.dart';
import 'package:analytics/testing.dart';
import 'package:checkin_domain/checkin_domain.dart';
import 'package:checkin_presentation/checkin_presentation.dart';
import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_domain/testing.dart';
import 'package:groups_presentation/groups_presentation.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:steady/app_router.dart';
import 'package:steady/main.dart';
import 'package:steady/providers.dart';

/// "You have a new sticker" over Today (#474), in the real app with the
/// server in memory: from tonight's check-in to the wave that carries it.
void main() {
  // The Thursday of the week of Friday 2026-12-18.
  final thursday = DateTime(2026, 12, 24);
  final sheet = find.byKey(const Key('newStickersSheet'));

  late DateTime now;
  late InMemoryGroupsMemberRepository members;
  late InMemoryGroupsRepository groups;
  late InMemoryGroupsWeekRepository weeks;
  late InMemoryUnlockedStickersStore stickers;

  setUp(() {
    now = DateTime(2026, 12, 24, 20);
    members = InMemoryGroupsMemberRepository();
    groups = InMemoryGroupsRepository(members)
      ..memberSince = DateTime(2026, 12, 18);
    weeks = InMemoryGroupsWeekRepository(groups);
    stickers = InMemoryUnlockedStickersStore();
  });

  /// In Crew with Sam.
  Future<String> inCrew() async {
    await members.createMember('Maya');
    final crew = (await groups.startGroup('Crew') as Ok<FriendGroup>).value;
    groups.friendJoins(crew.id, 'Sam');
    return 'friend-${crew.id}-Sam';
  }

  /// The app at [path], with a stone on each of the [stones] nights before
  /// Thursday, and on Thursday too when it was answered on the lock screen.
  Future<ProviderContainer> pumpApp(
    WidgetTester tester, {
    int stones = 6,
    bool answeredElsewhere = false,
    String path = '/',
  }) async {
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.defaultRouteNameTestValue = path;
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    final container = ProviderContainer(
      overrides: [
        ...appProviderOverridesFor(isIOS: false),
        checkInClockProvider.overrideWithValue(() => now),
        groupsSupportAvailableProvider.overrideWithValue(true),
        groupsConsentRepositoryProvider.overrideWithValue(
          InMemoryGroupsConsentRepository(agreed: GroupsConsent.currentVersion),
        ),
        groupsMemberRepositoryProvider.overrideWithValue(members),
        groupsRepositoryProvider.overrideWithValue(groups),
        groupsManageRepositoryProvider.overrideWithValue(
          InMemoryGroupsManageRepository(groups),
        ),
        groupsWeekRepositoryProvider.overrideWithValue(weeks),
        groupsWeekNotesStoreProvider.overrideWithValue(
          InMemoryGroupsWeekNotesStore(),
        ),
        unlockedStickersStoreProvider.overrideWithValue(stickers),
        groupsCheckInRepositoryProvider.overrideWith(
          (ref) => ref.watch(checkInRepositoryProvider),
        ),
      ],
    );
    addTearDown(container.dispose);
    final checkIns = container.read(checkInRepositoryProvider);
    for (var i = answeredElsewhere ? 0 : 1; i <= stones; i++) {
      await checkIns.logCheckIn(
        DateTime(2026, 12, 24 - i),
        i.isEven ? CheckInStatus.logged : CheckInStatus.partial,
      );
    }
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: ProviderScope(
          overrides: [
            analyticsProvider.overrideWithValue(RecordingAnalytics()),
          ],
          child: const SteadyApp(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return container;
  }

  Future<void> tapKey(WidgetTester tester, String key) async {
    await tester.ensureVisible(find.byKey(Key(key)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
  }

  /// Answers tonight, and looks right after it's saved.
  Future<void> answer(
    WidgetTester tester,
    ProviderContainer container,
    String label,
  ) async {
    await tester.ensureVisible(find.text(label).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(label).last);
    await tester.pump();
    // The Mac's list, which this runs on, doesn't send the week by itself.
    await container.read(groupsWeekSyncProvider.notifier).syncGroupsWeek();
    await tester.pump(const Duration(milliseconds: 500));
  }

  String location(ProviderContainer container) =>
      container.read(routerProvider).state.matchedLocation;

  testWidgets('the seventh stone: the sheet once the stone has landed and '
      'Charles has danced, then the group, the wave and the sticker', (
    tester,
  ) async {
    final sam = await inCrew();
    final container = await pumpApp(tester);
    expect(sheet, findsNothing);
    await answer(tester, container, 'Partly');
    expect(stickers.kept.unlocked, hasLength(2));
    expect(sheet, findsNothing);
    await tester.pumpAndSettle();
    expect(sheet, findsOneWidget);
    // Both on one sheet, on the Thursday that completes the week.
    expect(find.text('You have 2 new stickers'), findsOneWidget);
    expect(find.textContaining('this week. Full cairn'), findsOneWidget);
    expect(stickers.kept.toShow, isEmpty);

    await tapKey(tester, 'newStickersChoose');
    expect(location(container), '/groups/group-1');
    await tapKey(tester, 'groupWave_$sam');
    await tapKey(tester, 'waveSheetSend');
    expect(
      weeks.sentWith(
        from: (await members.memberId() as Ok<String?>).value!,
        to: sam,
        day: thursday,
      ),
      WaveSticker.fullCairn,
    );
  });

  testWidgets('"Not now", and it is never shown again', (tester) async {
    await inCrew();
    final container = await pumpApp(tester);
    await answer(tester, container, 'Went well');
    await tester.pumpAndSettle();
    await tapKey(tester, 'newStickersNotNow');
    expect(sheet, findsNothing);
    expect(location(container), '/');
    await container.read(groupsWeekSyncProvider.notifier).syncGroupsWeek();
    await tester.pumpAndSettle();
    expect(sheet, findsNothing);
  });

  testWidgets('"Not today" never opens it, even with one waiting; the next '
      'day does', (tester) async {
    await inCrew();
    final container = await pumpApp(tester, stones: 5);
    await answer(tester, container, 'Not today');
    stickers.kept = const UnlockedStickers(
      unlocked: [WaveSticker.hiThere],
      toShow: [WaveSticker.hiThere],
    );
    container.invalidate(stickerUnlocksProvider);
    await tester.pumpAndSettle();
    expect(sheet, findsNothing);
    now = DateTime(2026, 12, 25, 9);
    container.read(checkInTodayProvider.notifier).refreshToday();
    await tester.pumpAndSettle();
    expect(find.text('You have a new sticker'), findsOneWidget);
  });

  testWidgets('answered on the lock screen: at the next open, with only Done '
      'when everyone was waved at', (tester) async {
    final sam = await inCrew();
    final container = await pumpApp(
      tester,
      answeredElsewhere: true,
      path: '/settings',
    );
    // Not over another tab.
    expect(stickers.kept.toShow, hasLength(2));
    expect(sheet, findsNothing);
    await container.read(sentWavesProvider.future);
    await container.read(sentWavesProvider.notifier).waveAt(sam);
    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('appTabBar')),
        matching: find.text('Today'),
      ),
    );
    await tester.pumpAndSettle();
    expect(sheet, findsOneWidget);
    expect(find.byKey(const Key('newStickersChoose')), findsNothing);
    await tapKey(tester, 'newStickersDone');
    expect(sheet, findsNothing);
  });

  testWidgets('nothing for someone in no group', (tester) async {
    await members.createMember('Maya');
    final container = await pumpApp(tester);
    await answer(tester, container, 'Went well');
    await tester.pumpAndSettle();
    expect(stickers.kept, const UnlockedStickers());
    expect(sheet, findsNothing);
  });
}
