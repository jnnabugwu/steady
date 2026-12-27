import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_domain/testing.dart';
import 'package:groups_presentation/groups_presentation.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

void main() {
  late InMemoryGroupsMemberRepository members;
  late InMemoryGroupsRepository groups;
  late InMemoryGroupsPushRepository push;
  late FakeWaveNotifications waves;
  late InMemoryWaveNotificationSettingsRepository settings;
  late int done;

  setUp(() async {
    members = InMemoryGroupsMemberRepository();
    groups = InMemoryGroupsRepository(members);
    push = InMemoryGroupsPushRepository(groups);
    waves = FakeWaveNotifications();
    settings = InMemoryWaveNotificationSettingsRepository();
    done = 0;
    await members.createMember('Maya');
    await groups.startGroup('Crew');
  });

  Finder byKey(String key) => find.byKey(Key(key));

  Future<void> tapKey(WidgetTester tester, String key) async {
    await tester.ensureVisible(byKey(key));
    await tester.tap(byKey(key));
    await tester.pumpAndSettle();
  }

  Future<void> pump(
    WidgetTester tester,
    Widget screen, {
    double textScale = 1,
  }) async {
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          groupsSupportAvailableProvider.overrideWithValue(true),
          unlockedStickersStoreProvider.overrideWithValue(
            InMemoryUnlockedStickersStore(),
          ),
          groupsWeekNotesStoreProvider.overrideWithValue(
            InMemoryGroupsWeekNotesStore(),
          ),
          groupsConsentRepositoryProvider.overrideWithValue(
            InMemoryGroupsConsentRepository(
              agreed: GroupsConsent.currentVersion,
            ),
          ),
          groupsMemberRepositoryProvider.overrideWithValue(members),
          groupsRepositoryProvider.overrideWithValue(groups),
          groupsPushRepositoryProvider.overrideWithValue(push),
          waveNotificationsProvider.overrideWithValue(waves),
          waveNotificationSettingsRepositoryProvider.overrideWithValue(
            settings,
          ),
        ],
        child: ShadcnApp(theme: steadyTheme, home: screen),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('the one-time screen', () {
    Widget ask() => WaveNotificationsModule(onDone: () => done++);

    testWidgets('Continue asks iOS, then sends the token', (tester) async {
      await pump(tester, ask());
      expect(waves.calls, ['markAsked']);
      await tapKey(tester, 'waveNotificationsContinue');
      expect(waves.calls, ['markAsked', 'request', 'device']);
      expect(done, 1);
      expect(push.devices, [waves.deviceNow]);
    });

    testWidgets('Continue, and a no to iOS: on we go, nothing sent', (
      tester,
    ) async {
      waves.answer = WavePermission.denied;
      await pump(tester, ask());
      await tapKey(tester, 'waveNotificationsContinue');
      expect(done, 1);
      expect(push.calls, isEmpty);
    });

    testWidgets('Not now leaves iOS unasked, and is remembered', (
      tester,
    ) async {
      await pump(tester, ask());
      await tapKey(tester, 'waveNotificationsNotNow');
      expect(done, 1);
      expect(waves.asked, isTrue);
      expect(waves.calls, isNot(contains('request')));
    });

    testWidgets('reads at 3x text size', (tester) async {
      await pump(tester, ask(), textScale: 3);
      await tapKey(tester, 'waveNotificationsNotNow');
      expect(done, 1);
      expect(tester.takeException(), isNull);
    });
  });

  group('the Settings card', () {
    Widget card() => const Scaffold(
      child: SingleChildScrollView(
        child: GroupsSettingsCard(children: [WaveNotificationsSettings()]),
      ),
    );
    bool isOn(WidgetTester tester) =>
        tester.widget<Switch>(byKey('waveNotificationsSwitch')).value;

    testWidgets('nothing for someone who is no member', (tester) async {
      await members.deleteMember();
      await pump(tester, card());
      expect(byKey('waveNotificationsSettings'), findsNothing);
    });

    testWidgets('deleting group data forgets the token and takes the switch '
        'away', (tester) async {
      waves.current = WavePermission.allowed;
      settings.kept = const WaveNotificationSettings(sentToken: 'a1b2c3');
      await pump(tester, card());
      await tapKey(tester, 'groupsDeleteData');
      await tapKey(tester, 'groupsConfirm');
      expect(settings.kept.sentToken, isNull);
      expect(byKey('waveNotificationsSettings'), findsNothing);
    });

    testWidgets('on until turned off; off takes the token off', (tester) async {
      waves.current = WavePermission.allowed;
      await pump(tester, card());
      expect(isOn(tester), isTrue);
      await tapKey(tester, 'waveNotificationsSwitch');
      expect(isOn(tester), isFalse);
      expect(settings.kept.on, isFalse);
      await tapKey(tester, 'waveNotificationsSwitch');
      expect(isOn(tester), isTrue);
      expect(push.devices, [waves.deviceNow]);
      await tapKey(tester, 'waveNotificationsSwitch');
      expect(push.devices, isEmpty);
      expect(find.text(WaveNotificationsCopy.stillTurningOff), findsNothing);
    });

    testWidgets('off, but the server could not be told: it says so', (
      tester,
    ) async {
      waves.current = WavePermission.allowed;
      settings.kept = const WaveNotificationSettings(sentToken: 'a1b2c3');
      push.failure = const GroupsOfflineFailure();
      await pump(tester, card());
      await tapKey(tester, 'waveNotificationsSwitch');
      expect(isOn(tester), isFalse);
      expect(find.text(WaveNotificationsCopy.stillTurningOff), findsOneWidget);
    });

    testWidgets('after "Not now", it can still ask iOS', (tester) async {
      waves.asked = true;
      await pump(tester, card());
      expect(find.text(WaveNotificationsCopy.notAllowedYet), findsOneWidget);
      await tapKey(tester, 'waveNotificationsAllow');
      expect(byKey('waveNotificationsAllow'), findsNothing);
      expect(push.devices, [waves.deviceNow]);
    });

    testWidgets('off in iOS: says so and opens Settings; coming back with '
        'them on clears it', (tester) async {
      waves
        ..current = WavePermission.denied
        ..iosAsked = true
        ..requested = true;
      await pump(tester, card());
      expect(find.text(WaveNotificationsCopy.offInSettings), findsOneWidget);
      await tapKey(tester, 'waveNotificationsOpenSettings');
      expect(waves.calls, ['settings']);
      waves.failure = const UnknownFailure('no');
      await tapKey(tester, 'waveNotificationsOpenSettings');
      expect(find.text(WaveNotificationsCopy.settingsFailed), findsOneWidget);
      waves
        ..failure = null
        ..current = WavePermission.allowed;
      [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ].forEach(tester.binding.handleAppLifecycleStateChanged);
      await tester.pumpAndSettle();
      expect(find.text(WaveNotificationsCopy.offInSettings), findsNothing);
    });

    testWidgets("a change that can't be saved leaves the switch where it "
        'was', (tester) async {
      waves.current = WavePermission.allowed;
      await pump(tester, card());
      settings.failure = const GroupsStorageFailure('no');
      await tapKey(tester, 'waveNotificationsSwitch');
      expect(isOn(tester), isTrue);
      expect(find.text(WaveNotificationsCopy.problem), findsOneWidget);
      settings.failure = null;
      await tapKey(tester, 'waveNotificationsSwitch');
      expect(isOn(tester), isFalse);
      expect(find.text(WaveNotificationsCopy.problem), findsNothing);
    });

    testWidgets('one label for the switch, 44 px targets, 3x text', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      waves.asked = true;
      await pump(tester, card(), textScale: 3);
      expect(tester.takeException(), isNull);
      expect(
        find.bySemanticsLabel(WaveNotificationsCopy.switchLabel),
        findsOneWidget,
      );
      expect(
        tester.getSize(byKey('waveNotificationsAllow')).height,
        greaterThanOrEqualTo(44),
      );
      semantics.dispose();
    });
  });
}
