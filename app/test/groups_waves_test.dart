import 'package:checkin_presentation/checkin_presentation.dart'
    show checkInRepositoryProvider;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_domain/testing.dart';
import 'package:groups_presentation/groups_presentation.dart';
import 'package:steady/app_router.dart';
import 'package:steady/main.dart';
import 'package:steady/providers.dart';

const _uuid = '0b8f6c1e-4a7d-4a3c-9f0e-2d1c5b6a7f80';

/// Wave notifications in the real app (#414): when Steady asks, what a tap
/// opens, and when the server is told.
void main() {
  late InMemoryGroupsMemberRepository members;
  late InMemoryGroupsRepository groups;
  late InMemoryGroupsPushRepository push;
  late FakeWaveNotifications waves;

  setUp(() {
    members = InMemoryGroupsMemberRepository();
    groups = InMemoryGroupsRepository(members);
    push = InMemoryGroupsPushRepository(groups);
    waves = FakeWaveNotifications();
  });

  Future<ProviderContainer> pumpApp(
    WidgetTester tester, {
    String coldStart = '/',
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
          groupsConsentRepositoryProvider.overrideWithValue(
            InMemoryGroupsConsentRepository(
              agreed: GroupsConsent.currentVersion,
            ),
          ),
          groupsMemberRepositoryProvider.overrideWithValue(members),
          groupsRepositoryProvider.overrideWithValue(groups),
          groupsManageRepositoryProvider.overrideWithValue(
            InMemoryGroupsManageRepository(groups),
          ),
          groupsWeekRepositoryProvider.overrideWithValue(
            InMemoryGroupsWeekRepository(groups),
          ),
          groupsWeekNotesStoreProvider.overrideWithValue(
            InMemoryGroupsWeekNotesStore(),
          ),
          unlockedStickersStoreProvider.overrideWithValue(
            InMemoryUnlockedStickersStore(),
          ),
          groupsCheckInRepositoryProvider.overrideWith(
            (ref) => ref.watch(checkInRepositoryProvider),
          ),
          groupsPushRepositoryProvider.overrideWithValue(push),
          waveNotificationsProvider.overrideWithValue(waves),
          waveNotificationSettingsRepositoryProvider.overrideWithValue(
            InMemoryWaveNotificationSettingsRepository(),
          ),
        ],
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const SteadyApp()),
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

  Future<void> start(WidgetTester tester) async {
    await tester.enterText(find.byKey(const Key('startGroupYourName')), 'Maya');
    await tester.enterText(find.byKey(const Key('startGroupName')), 'Crew');
    await tester.pump();
    await tapKey(tester, 'startGroupCreate');
  }

  Future<void> join(WidgetTester tester, String code) async {
    await tester.enterText(find.byKey(const Key('joinGroupCode')), code);
    await tester.enterText(find.byKey(const Key('joinGroupYourName')), 'Maya');
    await tester.pump();
    await tapKey(tester, 'joinGroupJoin');
  }

  Future<void> leaveAndReturn(WidgetTester tester) async {
    [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ].forEach(tester.binding.handleAppLifecycleStateChanged);
    await tester.pumpAndSettle();
  }

  testWidgets('starting a first group: the invite first, then the question, '
      'then the group', (tester) async {
    final container = await pumpApp(tester, coldStart: '/groups/start');
    await start(tester);
    expect(location(container), '/groups/group-1/invite');
    expect(find.byKey(const Key('waveNotificationsAsk')), findsNothing);
    await tapKey(tester, 'groupInviteDone');
    expect(location(container), '/wave-notifications');
    expect(push.calls, isEmpty);
    await tapKey(tester, 'waveNotificationsContinue');
    expect(location(container), '/groups/group-1');
    expect(push.devices, [waves.deviceNow]);
  });

  testWidgets('joining: the question, then the group; "Not now" is the last '
      'time it asks', (tester) async {
    final container = await pumpApp(tester, coldStart: '/groups/join');
    await join(tester, groups.addFriendsGroup('Hikers'));
    expect(location(container), '/wave-notifications');
    await tapKey(tester, 'waveNotificationsNotNow');
    expect(location(container), '/groups/group-1');
    expect(waves.calls, isNot(contains('request')));

    const JoinGroupRoute().go(
      container
          .read(routerProvider)
          .routerDelegate
          .navigatorKey
          .currentContext!,
    );
    await tester.pumpAndSettle();
    await join(tester, groups.addFriendsGroup('Gym'));
    expect(location(container), '/groups/group-2');
    expect(push.calls, isEmpty);
  });

  testWidgets('an invite opened from Manage group goes back to it', (
    tester,
  ) async {
    waves.current = WavePermission.allowed;
    await members.createMember('Maya');
    await groups.startGroup('Crew');
    final container = await pumpApp(
      tester,
      coldStart: '/groups/group-1/manage',
    );
    await tapKey(tester, 'manageInviteFriends');
    expect(location(container), '/groups/group-1/invite');
    await tapKey(tester, 'groupInviteDone');
    expect(location(container), '/groups/group-1/manage');
  });

  testWidgets('where iOS already allows notifications, nothing is asked and '
      'the token goes at once', (tester) async {
    waves.current = WavePermission.allowed;
    final container = await pumpApp(tester, coldStart: '/groups/start');
    await start(tester);
    expect(push.devices, [waves.deviceNow]);
    await tapKey(tester, 'groupInviteDone');
    expect(location(container), '/groups/group-1');
    expect(waves.calls, isNot(contains('request')));
  });

  testWidgets('a tapped wave opens its group, from a cold start and while '
      'running, once each', (tester) async {
    waves.tap(_uuid);
    final container = await pumpApp(tester);
    expect(location(container), '/groups/$_uuid');
    // Not one of theirs (any more): the tab says so.
    await members.createMember('Maya');
    container.read(routerProvider).go('/week');
    await leaveAndReturn(tester);
    expect(location(container), '/week');

    waves.tap(_uuid);
    await tester.pumpAndSettle();
    expect(location(container), '/groups/$_uuid');
  });

  for (final malformed in ['', 'garbage', '../settings', '$_uuid/invite']) {
    testWidgets('a tapped wave naming "$malformed" opens the Groups '
        'tab', (tester) async {
      final container = await pumpApp(tester);
      waves.tap(malformed);
      await tester.pumpAndSettle();
      expect(location(container), '/groups');
    });
  }

  testWidgets('told at launch, and on return when it did not get through '
      'or the time zone changed', (tester) async {
    await members.createMember('Maya');
    await groups.startGroup('Crew');
    waves.current = WavePermission.allowed;
    push.failure = const GroupsServerFailure();
    await pumpApp(tester);
    expect(tester.takeException(), isNull);
    expect(push.calls, ['on']);
    push.failure = null;
    await leaveAndReturn(tester);
    expect(push.calls, ['on', 'on']);
    await leaveAndReturn(tester);
    expect(push.calls, ['on', 'on']);
    waves.deviceNow = const WaveDevice(
      token: 'a1b2c3',
      environment: PushEnvironment.production,
      timeZone: 'Asia/Tokyo',
    );
    await leaveAndReturn(tester);
    expect(push.devices.last.timeZone, 'Asia/Tokyo');
  });

  testWidgets('Settings has the switch for a member only', (tester) async {
    final container = await pumpApp(tester, coldStart: '/settings');
    final card = find.byKey(
      const Key('waveNotificationsSettings'),
      skipOffstage: false,
    );
    expect(card, findsNothing);
    await members.createMember('Maya');
    container.invalidate(waveNotificationsControllerProvider);
    await tester.pumpAndSettle();
    expect(card, findsOneWidget);
  });

  testWidgets('without Groups (the Mac), /wave-notifications goes '
      'home', (tester) async {
    final container = await pumpApp(
      tester,
      coldStart: '/wave-notifications',
      bound: false,
    );
    expect(location(container), '/');
  });
}
