import 'dart:io';

import 'package:analytics/analytics.dart';
import 'package:analytics/testing.dart';
import 'package:failures/failures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_domain/testing.dart';
import 'package:groups_presentation/groups_presentation.dart';
import 'package:steady/app_router.dart';
import 'package:steady/groups_links.dart';
import 'package:steady/main.dart';
import 'package:steady/providers.dart';
import 'package:steady/today_screen.dart';

/// `/groups` and the routes under it in the real app (#410).
void main() {
  late InMemoryGroupsConsentRepository consent;
  late InMemoryGroupsMemberRepository members;
  late InMemoryGroupsRepository groups;
  late RecordingAnalytics analytics;
  late List<Uri> links;

  setUp(() {
    consent = InMemoryGroupsConsentRepository();
    members = InMemoryGroupsMemberRepository();
    groups = InMemoryGroupsRepository(members);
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
          groupsSupportAvailableProvider.overrideWithValue(true),
          groupsConsentRepositoryProvider.overrideWithValue(consent),
          groupsMemberRepositoryProvider.overrideWithValue(members),
          groupsRepositoryProvider.overrideWithValue(groups),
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
    '/groups',
    '/groups/start',
    '/groups/join',
    '/groups/some-id',
    '/groups/some-id/invite',
  ]) {
    testWidgets('without Groups (the Mac), $path goes home', (tester) async {
      final container = await pumpApp(tester, coldStart: path, bound: false);
      expect(location(container), '/');
      expect(find.byType(TodayScreen), findsOneWidget);
    });
  }

  testWidgets('starting: consent, the names, the invite, then the group, with '
      'Groups and Today beneath', (tester) async {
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
    expect(find.text("It's quiet in here"), findsOneWidget);
    await tapKey(tester, 'groupsBack');
    expect(location(container), '/groups');
    expect(find.text('Crew'), findsOneWidget);
    await tapKey(tester, 'groupsBack');
    expect(location(container), '/');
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
    await tapKey(tester, 'groupSeeGroups');
    expect(location(container), '/groups');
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

  testWidgets('usage events name the screens, never a group, a code or a '
      'person', (tester) async {
    final crew = await inCrew();
    final code = (await groups.invite(crew.id) as Ok<GroupInvite>).value.code;
    await pumpApp(tester, coldStart: '/groups/${crew.id}/invite');
    await tapKey(tester, 'groupInviteDone');
    final sent = [for (final e in analytics.events) '${e.name} ${e.properties}']
        .join('\n');
    expect(sent, contains('groupInvite'));
    for (final private in [crew.id, code, 'Crew', 'Maya']) {
      expect(sent, isNot(contains(private)), reason: private);
    }
  });

  test('an invite is shared with the App Store page', () {
    expect(
      steadyAppStoreUrl.toString(),
      'https://apps.apple.com/app/id6826394186',
    );
  });

  test('the contact address is the one in PRIVACY.md', () {
    expect(
      File('../docs/PRIVACY.md').readAsStringSync(),
      contains(groupsContactEmail),
    );
    expect(groupsAppealEmail(null).query, 'subject=Steady%20Groups');
  });
}
