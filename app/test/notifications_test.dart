import 'dart:io';

import 'package:announcements_domain/testing.dart';
import 'package:announcements_presentation/announcements_presentation.dart';
import 'package:checkin_presentation/checkin_presentation.dart';
import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_domain/testing.dart';
import 'package:food_log_presentation/food_log_presentation.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_domain/testing.dart';
import 'package:groups_presentation/groups_presentation.dart';
import 'package:health_sync_data/health_sync_data.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:steady/announcements.dart';
import 'package:steady/notifications.dart';
import 'package:steady/notifications_page.dart';
import 'package:steady/providers.dart';
import 'package:ui_kit/ui_kit.dart';

/// The bell and the notification center (#480), over the in-memory
/// features. What a row's tap opens is in `groups_test.dart` and the router.
void main() {
  // A Tuesday: no recap. The recap opens on Fridays.
  final tuesday = DateTime(2026, 12, 22, 9);
  final friday = DateTime(2026, 12, 25, 10);

  late DateTime now;
  late InMemoryGroupsConsentRepository consent;
  late InMemoryGroupsMemberRepository members;
  late InMemoryGroupsRepository groups;
  late InMemoryGroupsWeekRepository weeks;
  late InMemoryGroupsWeekNotesStore notes;
  late InMemoryPendingEstimateRepository meals;
  late InMemoryAnnouncementRepository announcements;
  late InMemoryNotificationsSeenStore seen;
  late HealthKitRepository? health;
  late bool supported;
  late List<SteadyNotification> opened;
  late int groupsAsked;
  late ProviderContainer container;

  setUp(() {
    now = tuesday;
    consent = InMemoryGroupsConsentRepository();
    members = InMemoryGroupsMemberRepository();
    groups = InMemoryGroupsRepository(members);
    weeks = InMemoryGroupsWeekRepository(groups);
    notes = InMemoryGroupsWeekNotesStore();
    meals = InMemoryPendingEstimateRepository(clock: () => now);
    announcements = InMemoryAnnouncementRepository();
    seen = InMemoryNotificationsSeenStore();
    health = null;
    supported = true;
    opened = [];
    groupsAsked = 0;
  });

  Widget page() => NotificationsPage(
    onClosed: () {},
    onOpen: opened.add,
    onGroupsRequested: () => groupsAsked++,
  );
  Widget bell() => Scaffold(
    child: Center(child: NotificationBell(onPressed: () {})),
  );

  /// Shows [screen]. `launch` starts the app afresh over the same stores.
  Future<void> pump(
    WidgetTester tester,
    Widget screen, {
    bool launch = true,
    double textScale = 1,
  }) async {
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    if (launch) {
      await tester.pumpWidget(const SizedBox());
      container = ProviderContainer(
        overrides: [
          ...appProviderOverridesFor(isIOS: false),
          checkInClockProvider.overrideWithValue(() => now),
          foodLogClockProvider.overrideWithValue(() => now),
          notificationsSupportAvailableProvider.overrideWithValue(supported),
          notificationsSeenStoreProvider.overrideWithValue(seen),
          groupsSupportAvailableProvider.overrideWithValue(true),
          groupsConsentRepositoryProvider.overrideWithValue(consent),
          groupsMemberRepositoryProvider.overrideWithValue(members),
          groupsRepositoryProvider.overrideWithValue(groups),
          groupsManageRepositoryProvider.overrideWithValue(
            InMemoryGroupsManageRepository(groups),
          ),
          groupsWeekRepositoryProvider.overrideWithValue(weeks),
          groupsWeekNotesStoreProvider.overrideWithValue(notes),
          unlockedStickersStoreProvider.overrideWithValue(
            InMemoryUnlockedStickersStore(),
          ),
          groupsCheckInRepositoryProvider.overrideWith(
            (ref) => ref.watch(checkInRepositoryProvider),
          ),
          foodLogSupportAvailableProvider.overrideWithValue(true),
          pendingEstimateRepositoryProvider.overrideWithValue(meals),
          announcementCandidatesProvider.overrideWith(
            (ref) => const [foodLogAnnouncement, groupsAnnouncement],
          ),
          announcementRepositoryProvider.overrideWithValue(announcements),
          if (health case final health?)
            healthKitRepositoryProvider.overrideWithValue(health),
        ],
      );
      addTearDown(container.dispose);
      await container.read(groupsWeekSyncProvider.notifier).syncGroupsWeek();
    }
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: ShadcnApp(theme: steadyTheme, home: screen),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Maya, in Crew with Sam. Returns Sam's and her own member IDs.
  Future<({String sam, String me})> inCrew() async {
    consent.agreed = GroupsConsent.currentVersion;
    await members.createMember('Maya');
    final crew = (await groups.startGroup('Crew') as Ok<FriendGroup>).value;
    groups.friendJoins(crew.id, 'Sam');
    return (
      sam: 'friend-${crew.id}-Sam',
      me: (await members.memberId() as Ok<String?>).value!,
    );
  }

  Future<String> mealReady() async {
    final meal = (await meals.start(
      kind: FoodEstimateKind.described,
      locale: 'en_US',
      text: 'soup',
    ) as Ok<PendingEstimate>).value;
    await meals.markReady(
      meal.id,
      const FoodEstimate(
        items: [
          EstimatedItem(
            name: 'Soup',
            kcal: 1240,
            confidence: EstimateConfidence.medium,
          ),
        ],
      ),
    );
    return meal.id;
  }

  final mark = find.byKey(const Key('glassIconButtonMark'));
  double top(WidgetTester tester, String text) =>
      tester.getTopLeft(find.text(text)).dy;

  group('with nothing in it', () {
    testWidgets('in no group: an invite to stack with friends, and a plain '
        'bell', (tester) async {
      await pump(tester, bell());
      expect(find.byType(GlassIconButton), findsOneWidget);
      expect(mark, findsNothing);
      await pump(tester, page(), launch: false);
      expect(find.text(NotificationsCopy.inviteTitle), findsOneWidget);
      expect(find.text(NotificationsCopy.quiet), findsNothing);
      await tester.tap(find.text(NotificationsCopy.invite));
      await tester.pumpAndSettle();
      expect(groupsAsked, 1);
      expect(seen.ids, isEmpty);
    });

    testWidgets('in a group: all quiet, and no invite', (tester) async {
      await inCrew();
      await pump(tester, page());
      expect(find.text(NotificationsCopy.quiet), findsOneWidget);
      expect(find.text(NotificationsCopy.inviteTitle), findsNothing);
    });

    testWidgets("groups that couldn't be read are not taken for none", (
      tester,
    ) async {
      await inCrew();
      groups.failNext = const GroupsOfflineFailure();
      await pump(tester, page());
      expect(find.text(NotificationsCopy.inviteTitle), findsNothing);
      expect(find.text(NotificationsCopy.quiet), findsOneWidget);
    });
  });

  testWidgets('no bell on the Mac', (tester) async {
    supported = false;
    await pump(tester, bell());
    expect(find.byType(GlassIconButton), findsNothing);
  });

  testWidgets('the mark goes once the screen was opened, for good; the row '
      'stays, then sits under Earlier', (tester) async {
    final handle = tester.ensureSemantics();
    await mealReady();
    await pump(tester, bell());
    expect(mark, findsOneWidget);
    expect(find.bySemanticsLabel('Notifications, new'), findsOneWidget);

    await pump(tester, page(), launch: false);
    expect(find.text('New'), findsOneWidget);
    expect(find.text('Earlier'), findsNothing);
    // Still under New after it's marked seen.
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('New'), findsOneWidget);
    expect(
      find.text('About 1,240 cal, not counted until you check it'),
      findsOneWidget,
    );

    await pump(tester, bell());
    expect(mark, findsNothing);
    expect(find.bySemanticsLabel('Notifications'), findsOneWidget);
    await pump(tester, page(), launch: false);
    expect(find.text('New'), findsNothing);
    expect(find.text('Earlier'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('what arrives while something is open over it stays new', (
    tester,
  ) async {
    await pump(tester, page());
    final navigator = tester.state<NavigatorState>(find.byType(Navigator).last)
      ..push(
        PageRouteBuilder<void>(
          pageBuilder: (_, _, _) => const Scaffold(child: SizedBox.expand()),
        ),
      ).ignore();
    await tester.pumpAndSettle();
    final id = await mealReady();
    container.invalidate(pendingMealsProvider);
    await tester.pumpAndSettle();
    expect(seen.ids, isEmpty);
    navigator.pop();
    await tester.pumpAndSettle();
    expect(find.text('New'), findsOneWidget);
    expect(seen.ids, {'meal:$id'});
  });

  testWidgets('people first, then groups, meals and announcements; a tap '
      'opens it, and ids hold no names', (tester) async {
    final (:sam, :me) = await inCrew();
    weeks.friendWaves(from: sam, to: me, day: DateTime(2026, 12, 22));
    groups.resetName(me);
    final meal = await mealReady();
    announcements.seenIds.addAll({
      foodLogAnnouncement.id,
      groupsAnnouncement.id,
    });
    await pump(tester, page());
    final titles = [
      'Sam waved at you today',
      'Your name',
      FoodLogCopy.readyTitle(now),
      foodLogAnnouncement.title,
    ];
    final tops = [for (final title in titles) top(tester, title)];
    expect(tops, [...tops]..sort());
    // The invite already says it.
    expect(find.text(groupsAnnouncement.title), findsNothing);
    expect(seen.ids, {'wave:$sam:2026-12-22', 'group:nameReset', 'meal:$meal'});
    for (final title in titles) {
      await tester.ensureVisible(find.text(title));
      await tester.tap(find.text(title));
      await tester.pumpAndSettle();
    }
    expect(opened.map((item) => item.runtimeType), [
      WaveNotification,
      GroupNoticeNotification,
      MealReadyNotification,
      AnnouncementNotification,
    ]);
  });

  testWidgets("a wave says what came with it: the line, or that it's a "
      'sticker (#471)', (tester) async {
    final (:sam, :me) = await inCrew();
    weeks.friendWaves(
      from: sam,
      to: me,
      day: DateTime(2026, 12, 22),
      extra: WaveSticker.highFive,
    );
    await pump(tester, page());
    expect(find.text('Sent you a sticker · Crew'), findsOneWidget);
    expect(GroupsWeekCopy.sentYou(WaveLine.rootingForYou), '“Rooting for you”');
    expect(GroupsWeekCopy.sentYou(null), isNull);
  });

  testWidgets('an announcement Today already showed is never new', (
    tester,
  ) async {
    announcements.seenIds.add(foodLogAnnouncement.id);
    await pump(tester, bell());
    expect(mark, findsNothing);
  });

  testWidgets('the recap is listed while it is open', (tester) async {
    now = friday;
    health = InMemoryHealthKitRepository(
      status: HealthAuthorizationStatus.requested,
      clock: () => friday,
      days: [HealthDayTotals(date: DateTime(2026, 12, 19), steps: 8000)],
    );
    await pump(tester, page());
    expect(find.text('Your weekly recap'), findsOneWidget);
    expect(find.text('Fri, Dec 18 – Thu, Dec 24'), findsOneWidget);
    expect(seen.ids, {'recap:2026-12-18'});
  });

  group('waving back', () {
    testWidgets('says "Waved" only once it was sent', (tester) async {
      final (:sam, :me) = await inCrew();
      weeks.friendWaves(from: sam, to: me, day: DateTime(2026, 12, 22));
      await pump(tester, page());
      expect(find.text(NotificationsCopy.wavesStay), findsOneWidget);

      weeks.failNext = const GroupsOfflineFailure();
      await tester.tap(find.text('Wave back'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('notificationsWaveProblem')), findsOneWidget);
      expect(find.text('Waved'), findsNothing);

      await tester.tap(find.text('Wave back'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('notificationsWaveProblem')), findsNothing);
      expect(find.text('Waved'), findsOneWidget);
      expect(find.text('Wave back'), findsNothing);
      expect(weeks.wavesFrom(me), 1);
      expect(opened, isEmpty);
    });
  });

  testWidgets('everything fits with the largest text', (tester) async {
    final (:sam, :me) = await inCrew();
    weeks.friendWaves(from: sam, to: me, day: DateTime(2026, 12, 22));
    await mealReady();
    await pump(tester, page(), textScale: 3.1);
    expect(tester.takeException(), isNull);
    for (final button in ['Wave back']) {
      expect(find.text(button), findsOneWidget);
    }
    consent.agreed = null;
    await pump(tester, page(), textScale: 3.1);
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(find.text(NotificationsCopy.invite), 200);
    expect(tester.takeException(), isNull);
  });

  test('the words are calm', () {
    const words =
        '${NotificationsCopy.quiet} ${NotificationsCopy.quietBody} '
        '${NotificationsCopy.inviteTitle} ${NotificationsCopy.inviteBody} '
        '${NotificationsCopy.wavesStay}';
    expect(
      words.toLowerCase(),
      isNot(matches(RegExp('miss|skip|streak|weight|behind'))),
    );
  });

  group('the file', () {
    late Directory directory;
    late File file;
    late FileNotificationsSeenStore store;
    setUp(() {
      directory = Directory.systemTemp.createTempSync('notifications_seen');
      file = File('${directory.path}/new/notifications_seen.json');
      store = FileNotificationsSeenStore(() async => file);
    });
    tearDown(() => directory.deleteSync(recursive: true));

    test('missing, damaged or something else: nothing seen', () async {
      expect(await store.read(), isEmpty);
      file.parent.createSync();
      for (final contents in ['{', '[]', '{"seen": 3}']) {
        file.writeAsStringSync(contents);
        expect(await store.read(), isEmpty, reason: contents);
      }
    });

    test('keeps the newest ${FileNotificationsSeenStore.limit}', () async {
      await store.write({for (var i = 0; i < 205; i++) 'meal:$i'});
      final kept = await FileNotificationsSeenStore(() async => file).read();
      expect(kept, hasLength(200));
      expect(kept.first, 'meal:5');
      expect(kept.last, 'meal:204');
    });

    test('a write that fails is not thrown', () async {
      directory.createSync();
      File('${directory.path}/new').writeAsStringSync('in the way');
      await store.write({'meal:1'});
      expect(await store.read(), isEmpty);
    });
  });
}
