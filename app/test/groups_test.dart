import 'dart:io';

import 'package:analytics/analytics.dart';
import 'package:analytics/testing.dart';
import 'package:announcements_domain/testing.dart';
import 'package:announcements_presentation/announcements_presentation.dart';
import 'package:checkin_presentation/checkin_presentation.dart'
    show checkInRepositoryProvider;
import 'package:failures/failures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_domain/testing.dart';
import 'package:groups_presentation/groups_presentation.dart';
import 'package:steady/announcements.dart';
import 'package:steady/app_router.dart';
import 'package:steady/groups_links.dart';
import 'package:steady/main.dart';
import 'package:steady/notifications.dart';
import 'package:steady/providers.dart';
import 'package:steady/today_screen.dart';
import 'package:ui_kit/ui_kit.dart' show SteadyTabBar;

/// `/groups` and the routes under it in the real app (#410).
void main() {
  late InMemoryGroupsConsentRepository consent;
  late InMemoryGroupsMemberRepository members;
  late InMemoryGroupsRepository groups;
  late InMemoryGroupsWeekRepository weeks;
  late InMemoryGroupsWeekNotesStore notes;
  late InMemoryAnnouncementRepository announcements;
  late RecordingAnalytics analytics;
  late List<Uri> links;

  setUp(() {
    consent = InMemoryGroupsConsentRepository();
    members = InMemoryGroupsMemberRepository();
    groups = InMemoryGroupsRepository(members);
    weeks = InMemoryGroupsWeekRepository(groups);
    notes = InMemoryGroupsWeekNotesStore();
    announcements = InMemoryAnnouncementRepository({groupsAnnouncement.id});
    analytics = RecordingAnalytics();
    links = [];
  });

  Future<ProviderContainer> pumpApp(
    WidgetTester tester, {
    String coldStart = '/groups',
    bool bound = true,
  }) async {
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.defaultRouteNameTestValue = coldStart;
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    final container = ProviderContainer(
      overrides: [
        ...appProviderOverridesFor(isIOS: false),
        if (bound) ...[
          notificationsSupportAvailableProvider.overrideWithValue(true),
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
          announcementRepositoryProvider.overrideWithValue(announcements),
          announcementCandidatesProvider.overrideWith(steadyAnnouncements),
        ],
        appLinkOpenerProvider.overrideWithValue((uri) async {
          links.add(uri);
          return true;
        }),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        // The app's list binds analyticsProvider itself, so it's overridden
        // one scope down.
        child: ProviderScope(
          overrides: [analyticsProvider.overrideWithValue(analytics)],
          child: const SteadyApp(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return container;
  }

  String location(ProviderContainer container) =>
      container.read(routerProvider).state.matchedLocation;

  Future<void> tapKey(WidgetTester tester, String key) async {
    await tester.ensureVisible(find.byKey(Key(key)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
  }

  Future<FriendGroup> inCrew() async {
    consent.agreed = GroupsConsent.currentVersion;
    await members.createMember('Maya');
    return (await groups.startGroup('Crew') as Ok<FriendGroup>).value;
  }

  for (final path in [
    '/notifications',
    '/groups',
    '/groups/start',
    '/groups/join',
    '/groups/some-id',
    '/groups/some-id/invite',
    '/groups/some-id/manage',
    '/groups/some-id/rules',
  ]) {
    testWidgets('without Groups (the Mac), $path goes home', (tester) async {
      final container = await pumpApp(tester, coldStart: path, bound: false);
      expect(location(container), '/');
      expect(find.byType(TodayScreen), findsOneWidget);
    });
  }

  testWidgets('starting: consent, the names, the invite, then the group on '
      'the tab', (tester) async {
    final container = await pumpApp(tester);
    await tapKey(tester, 'groupsStart');
    expect(location(container), '/groups-consent');
    await tapKey(tester, 'groupsConsentAgree');
    expect(location(container), '/groups/start');
    await tester.enterText(find.byKey(const Key('startGroupYourName')), 'Maya');
    await tester.enterText(find.byKey(const Key('startGroupName')), 'Crew');
    await tester.pump();
    await tapKey(tester, 'startGroupCreate');
    expect(location(container), '/groups/group-1/invite');
    expect(find.byKey(const Key('groupInviteCode')), findsOneWidget);
    await tapKey(tester, 'groupInviteDone');
    expect(location(container), '/groups/group-1');
    expect(find.text('Nobody else is here yet'), findsOneWidget);
    expect(find.text('Crew'), findsOneWidget);
  });

  group('the tab (#431)', () {
    final bar = find.byKey(const Key('appTabBar'));
    List<String> tabs(WidgetTester tester) => [
      for (final tab in tester.widget<SteadyTabBar>(bar).items) tab.label,
    ];
    int? selected(WidgetTester tester) =>
        tester.widget<SteadyTabBar>(bar).selectedIndex;
    Future<void> tapTab(WidgetTester tester, String label) async {
      await tester.tap(find.descendant(of: bar, matching: find.text(label)));
      await tester.pumpAndSettle();
    }

    testWidgets('no Groups tab where Groups are not bound (the Mac)', (
      tester,
    ) async {
      await pumpApp(tester, coldStart: '/', bound: false);
      expect(tabs(tester), ['Today', 'Week', 'Settings']);
      await tapTab(tester, 'Settings');
      expect(selected(tester), 2);
    });

    testWidgets('a cold start in no group: Stack with friends, on the third '
        'tab, with nothing sent', (tester) async {
      final container = await pumpApp(tester);
      expect(tabs(tester), ['Today', 'Week', 'Groups', 'Settings']);
      expect(selected(tester), 2);
      expect(find.text('Check in with friends'), findsOneWidget);
      expect(members.requests, 0);
      await tapTab(tester, 'Today');
      expect(location(container), '/');
      await tapTab(tester, 'Groups');
      expect(location(container), '/groups');
      expect(
        [for (final e in analytics.events) '${e.properties}'].join(),
        contains('tabGroups'),
      );
    });

    testWidgets('a cold start in one group shows it', (tester) async {
      await inCrew();
      await pumpApp(tester);
      expect(find.byKey(const Key('groupsRow_0')), findsOneWidget);
      expect(find.byKey(const Key('groupQuiet')), findsOneWidget);
    });

    testWidgets('three groups: one tap switches in place, the tab keeps the '
        'pick, and Back from Start returns to it', (tester) async {
      await inCrew();
      for (final (name, friend) in [('Hikers', 'Sam'), ('Gym', 'Alex')]) {
        await groups.joinGroup(groups.addFriendsGroup(name, people: [friend]));
      }
      final container = await pumpApp(tester);
      await tapKey(tester, 'groupsRow_2');
      expect(location(container), '/groups/group-3');
      expect(find.text('Alex'), findsOneWidget);
      expect(find.byType(GroupsHomeModule), findsOneWidget);
      expect(selected(tester), 2);
      await tapTab(tester, 'Week');
      await tapTab(tester, 'Groups');
      expect(find.text('Alex'), findsOneWidget);
      await tapKey(tester, 'groupsAdd');
      await tapKey(tester, 'groupsStart');
      expect(find.text("You're in three groups"), findsOneWidget);
      await tapKey(tester, 'groupsBack');
      expect(location(container), '/groups/group-3');
      expect(find.text('Alex'), findsOneWidget);
    });

    testWidgets('coming back to the tab reads the groups again', (
      tester,
    ) async {
      final crew = await inCrew();
      await pumpApp(tester);
      await tapTab(tester, 'Today');
      groups.friendJoins(crew.id, 'Sam');
      await tapTab(tester, 'Groups');
      expect(find.text('Sam'), findsOneWidget);
    });

    testWidgets('a cold start at a group picks it, and the gear opens '
        'Settings', (tester) async {
      await inCrew();
      await groups.joinGroup(groups.addFriendsGroup('Hikers'));
      final container = await pumpApp(tester, coldStart: '/groups/group-2');
      expect(find.text('Sam'), findsOneWidget);
      await tapKey(tester, 'groupsSettings');
      expect(location(container), '/settings');
    });

    testWidgets('a cold start at Start goes back to the tab', (tester) async {
      await inCrew();
      final container = await pumpApp(tester, coldStart: '/groups/start');
      await tapKey(tester, 'groupsBack');
      expect(location(container), '/groups');
      expect(bar.hitTestable(), findsOneWidget);
    });
  });

  group('stones and waves (#411)', () {
    Future<void> resume(WidgetTester tester) async {
      [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ].forEach(tester.binding.handleAppLifecycleStateChanged);
      await tester.pumpAndSettle();
    }

    testWidgets('launch and every return ask the server, with no stones '
        'too: that is what counts as opening Steady', (tester) async {
      await inCrew();
      groups.calls.clear();
      await pumpApp(tester, coldStart: '/');
      expect(groups.calls, ['list']);
      expect(weeks.sent.single.stones, isEmpty);
      await resume(tester);
      expect(groups.calls, ['list', 'list']);
      expect(weeks.sent, hasLength(2));
    });

    for (final (name, agreed) in [
      ('without consent', null),
      // Steady 1.4.0's: "from the day you join" (#477).
      ('having agreed to the earlier wording', 1),
    ]) {
      testWidgets('$name, no stone is sent', (tester) async {
        await inCrew();
        consent.agreed = agreed;
        final before = members.requests;
        await pumpApp(tester, coldStart: '/');
        await resume(tester);
        expect(members.requests, before);
        expect(weeks.calls, isEmpty);
      });
    }

    testWidgets('agreed to an earlier version: Today says what changed once, '
        'and agreeing sends the week at once', (tester) async {
      await inCrew();
      consent.agreed = GroupsConsent.currentVersion - 1;
      members.consentGiven = false;
      final container = await pumpApp(tester, coldStart: '/');
      expect(find.text(groupsChangedAnnouncement.title), findsOneWidget);
      expect(weeks.calls, isEmpty);
      await tester.tap(find.text("See what's shared"));
      await tester.pumpAndSettle();
      expect(location(container), '/groups-consent');
      members.consentGiven = true;
      await tapKey(tester, 'groupsConsentAgree');
      expect(location(container), '/');
      expect(weeks.sent, hasLength(1));
      expect(find.text(groupsChangedAnnouncement.title), findsNothing);
    });

    testWidgets('in a group: Charles mentions the cozy pack once, on Today', (
      tester,
    ) async {
      await inCrew();
      await pumpApp(tester, coldStart: '/');
      expect(find.text(cozyPackAnnouncement.title), findsOneWidget);
      final asked = groups.calls.length;
      await tester.tap(find.text('Got it'));
      await tester.pumpAndSettle();
      expect(find.text(cozyPackAnnouncement.title), findsNothing);
      expect(announcements.seenIds, contains(cozyPackAnnouncement.id));
      // Knowing they're in a group took no request of its own.
      expect(groups.calls, hasLength(asked));
      await resume(tester);
      expect(find.text(cozyPackAnnouncement.title), findsNothing);
    });

    testWidgets('the cozy pack again, from the bell: what it said in full, '
        'then the group', (tester) async {
      announcements.seenIds.add(cozyPackAnnouncement.id);
      await inCrew();
      final container = await pumpApp(tester, coldStart: '/');
      expect(find.text(cozyPackAnnouncement.title), findsNothing);
      await tapKey(tester, 'notificationBell');
      await tester.tap(find.text(cozyPackAnnouncement.title));
      await tester.pumpAndSettle();
      expect(find.text(cozyPackAnnouncement.body), findsOneWidget);

      // Closing it leaves them on the list.
      await tapKey(tester, 'announcementSheetClose');
      expect(find.byKey(const Key('announcementSheet')), findsNothing);
      expect(location(container), '/notifications');

      await tester.tap(find.text(cozyPackAnnouncement.title));
      await tester.pumpAndSettle();
      await tapKey(tester, 'announcementSheetOpen');
      expect(find.byKey(const Key('announcementSheet')), findsNothing);
      expect(location(container), '/groups');
      expect(find.text('Crew'), findsOneWidget);
      expect(
        analytics.events.map((e) => e.properties['button']),
        contains('openAnnouncement'),
      );
    });

    testWidgets('in no group: nothing about the cozy pack', (tester) async {
      consent.agreed = GroupsConsent.currentVersion;
      await members.createMember('Maya');
      await pumpApp(tester, coldStart: '/');
      expect(find.text(cozyPackAnnouncement.title), findsNothing);
    });

    testWidgets('"Not now" to what changed: Today does not say it again, the '
        'Groups tab still does', (tester) async {
      await inCrew();
      consent.agreed = GroupsConsent.currentVersion - 1;
      members.consentGiven = false;
      final container = await pumpApp(tester, coldStart: '/');
      await tester.tap(find.text("See what's shared"));
      await tester.pumpAndSettle();
      await tapKey(tester, 'groupsConsentNotNow');
      expect(find.text(groupsChangedAnnouncement.title), findsNothing);
      container.read(routerProvider).go('/groups');
      await tester.pumpAndSettle();
      expect(find.text(GroupsConsent.changed), findsOneWidget);
      expect(weeks.calls, isEmpty);
    });

    testWidgets('starting a group sends the week to it', (tester) async {
      consent.agreed = GroupsConsent.currentVersion;
      await members.createMember('Maya');
      await pumpApp(tester, coldStart: '/groups/start');
      await tester.enterText(
        find.byKey(const Key('startGroupYourName')),
        'Maya',
      );
      await tester.enterText(find.byKey(const Key('startGroupName')), 'Crew');
      await tester.pump();
      await tapKey(tester, 'startGroupCreate');
      expect(weeks.sent, isNotEmpty);
    });

    testWidgets("a friend's wave marks the bell; its row opens that group, "
        'and it is not new again (#480)', (tester) async {
      await inCrew();
      await groups.joinGroup(groups.addFriendsGroup('Hikers'));
      final mine = (await groups.myGroups() as Ok<MyGroups>).value;
      final sam = mine.byId('group-2')!.members.first;
      final container = await pumpApp(tester, coldStart: '/');
      final mark = find.byKey(const Key('glassIconButtonMark'));
      expect(mark, findsNothing);
      weeks.friendWaves(
        from: sam.id,
        to: mine.memberId!,
        day: container.read(groupsTodayProvider),
      );
      await resume(tester);
      expect(mark, findsOneWidget);
      expect(find.textContaining('waved at you'), findsNothing);
      await tapKey(tester, 'notificationBell');
      expect(location(container), '/notifications');
      expect(find.text('Hikers'), findsOneWidget);
      await tester.tap(find.text('Sam waved at you today'));
      await tester.pumpAndSettle();
      expect(location(container), '/groups/group-2');
      container.read(routerProvider).go('/');
      await tester.pumpAndSettle();
      await resume(tester);
      expect(mark, findsNothing);
      expect(
        analytics.events.map((e) => e.properties['button']),
        containsAll(['openNotifications', 'openNotification']),
      );
    });

    testWidgets('no bell where it is not bound (the Mac)', (tester) async {
      await pumpApp(tester, coldStart: '/', bound: false);
      expect(find.byKey(const Key('notificationBell')), findsNothing);
    });
  });

  testWidgets('"Not now" to the consent comes back to Groups, with nothing '
      'sent', (tester) async {
    final container = await pumpApp(tester);
    await tapKey(tester, 'groupsHaveCode');
    await tapKey(tester, 'groupsConsentNotNow');
    expect(location(container), '/groups');
    expect(find.byType(GroupsHomeModule), findsOneWidget);
    expect(members.requests, 0);
  });

  testWidgets('a cold start to Join asks for consent first; the code then '
      'opens the group', (tester) async {
    final code = groups.addFriendsGroup('Hikers');
    final container = await pumpApp(tester, coldStart: '/groups/join');
    expect(location(container), '/groups-consent');
    await tapKey(tester, 'groupsConsentAgree');
    await tester.enterText(find.byKey(const Key('joinGroupCode')), code);
    await tester.enterText(find.byKey(const Key('joinGroupYourName')), 'Maya');
    await tester.pump();
    await tapKey(tester, 'joinGroupJoin');
    expect(location(container), '/groups/group-1');
    expect(find.text('Hikers'), findsOneWidget);
    expect(find.text('Sam'), findsOneWidget);
  });

  testWidgets('a cold start to a group and to its invite', (tester) async {
    final crew = await inCrew();
    final container = await pumpApp(
      tester,
      coldStart: '/groups/${crew.id}/invite',
    );
    expect(find.byKey(const Key('groupInviteCode')), findsOneWidget);
    await tapKey(tester, 'groupsBack');
    expect(location(container), '/groups/${crew.id}');
    await tapKey(tester, 'groupInvite');
    expect(location(container), '/groups/${crew.id}/invite');
  });

  testWidgets("a link to a group they aren't in says so, and leads to "
      'theirs', (tester) async {
    await inCrew();
    final container = await pumpApp(tester, coldStart: '/groups/garbage');
    expect(find.text("You're no longer in this group."), findsOneWidget);
    await tapKey(tester, 'groupsRow_0');
    expect(location(container), '/groups/group-1');
  });

  testWidgets('at the limit, "See my groups" goes there', (tester) async {
    groups.groupLimit = 1;
    await inCrew();
    final container = await pumpApp(tester, coldStart: '/groups/start');
    expect(find.text("You're in one group"), findsOneWidget);
    await tapKey(tester, 'groupsLimitSeeGroups');
    expect(location(container), '/groups');
    expect(find.text('Crew'), findsOneWidget);
  });

  testWidgets('banned: an email to the contact address, quoting the '
      'code', (tester) async {
    await inCrew();
    members.banned.addAll(members.names.keys);
    await pumpApp(tester);
    expect(find.text(groupsContactEmail), findsOneWidget);
    await tapKey(tester, 'groupsEmailUs');
    expect(links.single.scheme, 'mailto');
    expect(links.single.path, groupsContactEmail);
    expect(links.single.query, 'subject=Steady%20Groups%3A%20K7QM-2XRD');
  });

  testWidgets('managing: from the group, to the rules and the invite and '
      'back, then leaving goes to the tab', (tester) async {
    final crew = await inCrew();
    final container = await pumpApp(tester);
    final manage = '/groups/${crew.id}/manage';
    await tapKey(tester, 'groupManage');
    expect(location(container), manage);
    await tapKey(tester, 'manageRules');
    expect(find.byKey(const Key('groupRules')), findsOneWidget);
    await tapKey(tester, 'groupsBack');
    expect(find.byKey(const Key('manageGroup')), findsOneWidget);
    await tapKey(tester, 'manageInviteFriends');
    expect(find.byKey(const Key('groupInviteCode')), findsOneWidget);
    await tapKey(tester, 'groupInviteDone');
    // The code just made can be turned off.
    await tapKey(tester, 'manageInviteOff');
    expect(groups.onServer(crew.id)!.invite, isNull);
    await tapKey(tester, 'manageLeave');
    await tapKey(tester, 'groupsConfirm');
    expect(location(container), '/groups');
    expect(find.text('Check in with friends'), findsOneWidget);
    expect(groups.groupNames, isEmpty);
  });

  testWidgets('a cold start to managing and to the rules: Back opens the '
      'group', (tester) async {
    final crew = await inCrew();
    for (final screen in ['manage', 'rules']) {
      final container = await pumpApp(
        tester,
        coldStart: '/groups/${crew.id}/$screen',
      );
      await tapKey(tester, 'groupsBack');
      expect(location(container), '/groups/${crew.id}', reason: screen);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('Settings: deleting group data, then the tab starts over and '
      'asks for consent again', (tester) async {
    await inCrew();
    final container = await pumpApp(tester, coldStart: '/settings');
    await tapKey(tester, 'groupsDeleteData');
    await tapKey(tester, 'groupsConfirm');
    expect(find.text(GroupsManageCopy.deleted), findsOneWidget);
    expect(members.names, isEmpty);
    container.read(routerProvider).go('/groups');
    await tester.pumpAndSettle();
    expect(find.text('Check in with friends'), findsOneWidget);
    await tapKey(tester, 'groupsStart');
    expect(location(container), '/groups-consent');
  });

  testWidgets('without Groups (the Mac), Settings has no Groups card', (
    tester,
  ) async {
    await pumpApp(tester, coldStart: '/settings', bound: false);
    expect(find.byKey(const Key('groupsSettingsCard')), findsNothing);
  });

  testWidgets('usage events name the screens, never a group, a code or a '
      'person', (tester) async {
    final crew = await inCrew();
    final code = (await groups.invite(crew.id) as Ok<GroupInvite>).value.code;
    await pumpApp(tester, coldStart: '/groups/${crew.id}/invite');
    await tapKey(tester, 'groupInviteDone');
    await tapKey(tester, 'groupManage');
    await tapKey(tester, 'manageRules');
    final sent = [for (final e in analytics.events) '${e.name} ${e.properties}']
        .join('\n');
    for (final screen in ['groupInvite', 'groupManage', 'groupRules']) {
      expect(sent, contains(screen));
    }
    for (final private in [crew.id, code, 'Crew', 'Maya']) {
      expect(sent, isNot(contains(private)), reason: private);
    }
  });

  test('the contact address is the one in PRIVACY.md', () {
    expect(
      File('../docs/PRIVACY.md').readAsStringSync(),
      contains(groupsContactEmail),
    );
    expect(groupsAppealEmail(null).query, 'subject=Steady%20Groups');
  });
}
