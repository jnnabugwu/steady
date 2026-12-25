import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_domain/testing.dart';
import 'package:groups_presentation/groups_presentation.dart';

const _token = 'a1b2c3';

void main() {
  late InMemoryGroupsConsentRepository consent;
  late InMemoryGroupsMemberRepository members;
  late InMemoryGroupsRepository groups;
  late InMemoryGroupsPushRepository push;
  late FakeWaveNotifications waves;
  late InMemoryWaveNotificationSettingsRepository settings;

  setUp(() {
    consent = InMemoryGroupsConsentRepository(
      agreed: GroupsConsent.currentVersion,
    );
    members = InMemoryGroupsMemberRepository();
    groups = InMemoryGroupsRepository(members);
    push = InMemoryGroupsPushRepository(groups);
    waves = FakeWaveNotifications(current: WavePermission.allowed);
    settings = InMemoryWaveNotificationSettingsRepository();
  });

  /// Steady, just opened.
  ProviderContainer open() => ProviderContainer.test(
    overrides: [
      groupsConsentRepositoryProvider.overrideWithValue(consent),
      groupsMemberRepositoryProvider.overrideWithValue(members),
      groupsRepositoryProvider.overrideWithValue(groups),
      groupsPushRepositoryProvider.overrideWithValue(push),
      waveNotificationsProvider.overrideWithValue(waves),
      waveNotificationSettingsRepositoryProvider.overrideWithValue(settings),
    ],
  );

  WaveNotificationsSync sync(ProviderContainer steady) =>
      steady.read(waveNotificationsSyncProvider.notifier);

  Future<void> inCrew() async {
    await members.createMember('Maya');
    await groups.startGroup('Crew');
    groups.calls.clear();
  }

  test('allowed and in a group: sent once per launch, and again only when '
      'the token or time zone changes', () async {
    await inCrew();
    final steady = open();
    await sync(steady).syncWaveNotifications();
    await sync(steady).syncWaveNotifications();
    expect(push.calls, ['on']);
    expect(push.devices, [waves.deviceNow]);
    expect(settings.kept.sentToken, _token);
    expect(waves.calls, isNot(contains('request')));

    for (final next in [
      const WaveDevice(
        token: _token,
        environment: PushEnvironment.production,
        timeZone: 'Europe/Paris',
      ),
      const WaveDevice(
        token: 'd4e5f6',
        environment: PushEnvironment.production,
        timeZone: 'Europe/Paris',
      ),
    ]) {
      waves.deviceNow = next;
      await sync(steady).syncWaveNotifications();
      expect(push.devices.last, next);
    }
    expect(push.calls, hasLength(3));

    await sync(open()).syncWaveNotifications();
    expect(push.calls, hasLength(4));
  });

  test('without consent nothing at all is sent, and Apple is not asked for '
      'a token', () async {
    await inCrew();
    consent.agreed = null;
    final before = members.requests;
    await sync(open()).syncWaveNotifications();
    expect(members.requests, before);
    expect(waves.calls, isEmpty);
    expect(settings.kept.sentToken, isNull);
  });

  test('no member, or in no group: the token is never sent', () async {
    await sync(open()).syncWaveNotifications();
    expect(members.requests, 0);
    await members.createMember('Maya');
    await sync(open()).syncWaveNotifications();
    expect(push.calls, isEmpty);
    expect(settings.kept.sentToken, isNull);
  });

  for (final permission in [
    WavePermission.notDetermined,
    WavePermission.denied,
  ]) {
    test('iOS says $permission: nothing is sent and nobody is asked', () async {
      await inCrew();
      waves.current = permission;
      await sync(open()).syncWaveNotifications();
      expect(push.calls, isEmpty);
      expect(waves.calls, isEmpty);
    });
  }

  for (final failure in const [
    GroupsOfflineFailure(),
    // What a server without the endpoint yet, or a broken one, comes to.
    GroupsServerFailure(),
    GroupsTurnedOffFailure(),
  ]) {
    test('${failure.runtimeType} is silent, and the next run tries '
        'again', () async {
      await inCrew();
      final steady = open();
      push.failure = failure;
      await sync(steady).syncWaveNotifications();
      // It may have got there: it can be taken off.
      expect(settings.kept.sentToken, _token);
      push.failure = null;
      await sync(steady).syncWaveNotifications();
      expect(push.devices, [waves.deviceNow]);
      expect(push.calls, ['on', 'on']);
    });
  }

  test('turned off, the token is taken off, tried until it works', () async {
    await inCrew();
    final steady = open();
    await sync(steady).syncWaveNotifications();
    push.failure = const GroupsOfflineFailure();
    await settings.setOn(on: false);
    await sync(steady).syncWaveNotifications();
    expect(settings.kept.sentToken, _token);
    // Another launch, still offline, then not.
    final later = open();
    await sync(later).syncWaveNotifications();
    expect(settings.kept.sentToken, _token);
    push.failure = null;
    await sync(later).syncWaveNotifications();
    expect(push.devices, isEmpty);
    expect(settings.kept.sentToken, isNull);
    final sent = push.calls.length;
    await sync(later).syncWaveNotifications();
    expect(push.calls, hasLength(sent));
  });

  test('a send whose answer was lost can still be turned off', () async {
    await inCrew();
    push.failure = const GroupsOfflineFailure();
    await sync(open()).syncWaveNotifications();
    push.failure = null;
    await settings.setOn(on: false);
    await sync(open()).syncWaveNotifications();
    expect(push.calls, ['on', 'off']);
  });

  test('turned off while the token is being sent: it ends up off', () async {
    await inCrew();
    final steady = open();
    final sending = sync(steady).syncWaveNotifications();
    await settings.setOn(on: false);
    await Future.wait([sending, sync(steady).syncWaveNotifications()]);
    expect(push.devices, isEmpty);
    expect(settings.kept.sentToken, isNull);
  });

  test('notifications turned off in iOS, or consent withdrawn, takes it '
      'off', () async {
    await inCrew();
    final steady = open();
    await sync(steady).syncWaveNotifications();
    waves.current = WavePermission.denied;
    await sync(steady).syncWaveNotifications();
    expect(push.devices, isEmpty);

    waves.current = WavePermission.allowed;
    await sync(steady).syncWaveNotifications();
    expect(push.devices, isNotEmpty);
    // By itself, from the consent.
    await steady
        .read(groupsConsentGivenProvider.notifier)
        .withdrawGroupsConsent();
    await pumpEventQueue();
    expect(push.devices, isEmpty);
  });

  test('leaving the last group: forgotten and not sent again; joining '
      'another sends it', () async {
    await inCrew();
    final steady = open();
    await sync(steady).syncWaveNotifications();
    expect(push.calls, ['on']);
    steady.listen(myGroupsProvider, (_, _) {});
    await steady.read(myGroupsProvider.future);

    groups.takeOut('group-1', 'member-1');
    steady.invalidate(myGroupsProvider);
    await steady.read(myGroupsProvider.future);
    await sync(steady).syncWaveNotifications();
    expect(settings.kept.sentToken, isNull);
    expect(push.calls, ['on']);

    await groups.joinGroup(groups.addFriendsGroup('Hikers'));
    await sync(steady).enteredAGroup();
    expect(push.calls, ['on', 'on']);
    expect(push.devices, [waves.deviceNow]);
  });

  test('taken out while Steady was closed: the next group still sends '
      'it', () async {
    await inCrew();
    final steady = open();
    await sync(steady).syncWaveNotifications();
    groups.takeOut('group-1', 'member-1');
    await groups.joinGroup(groups.addFriendsGroup('Hikers'));
    await sync(steady).enteredAGroup();
    expect(push.calls, ['on', 'on']);
  });

  test('deleting the group data: forgotten, nothing sent', () async {
    await inCrew();
    final steady = open();
    await sync(steady).syncWaveNotifications();
    await members.deleteMember();
    final before = members.requests;
    await sync(steady).syncWaveNotifications();
    expect(settings.kept.sentToken, isNull);
    expect(members.requests, before);
  });

  test("it doesn't make anyone's groups load", () async {
    await inCrew();
    final steady = open();
    sync(steady);
    await Future<void>.delayed(Duration.zero);
    expect(groups.calls, isEmpty);
  });

  test('without notifications here (the Mac) nothing happens', () async {
    final mac = ProviderContainer.test();
    await sync(mac).syncWaveNotifications();
    expect(await sync(mac).shouldAskAboutWaves(), isFalse);
    expect(await mac.read(waveNotificationsControllerProvider.future), isNull);
  });

  group("Steady's own screen", () {
    test('is due once, also when iOS says denied before anyone was '
        'asked', () async {
      for (final permission in [
        WavePermission.notDetermined,
        WavePermission.denied,
      ]) {
        waves
          ..current = permission
          ..asked = false;
        expect(await sync(open()).shouldAskAboutWaves(), isTrue);
        waves.asked = true;
        expect(await sync(open()).shouldAskAboutWaves(), isFalse);
      }
    });

    test('is never due once iOS allowed notifications, even if they are '
        'turned off later', () async {
      expect(await sync(open()).shouldAskAboutWaves(), isFalse);
      waves.current = WavePermission.denied;
      expect(await sync(open()).shouldAskAboutWaves(), isFalse);
    });

    test('is not due with the switch off, or when iOS or the file cannot be '
        'read', () async {
      waves.current = WavePermission.notDetermined;
      await settings.setOn(on: false);
      expect(await sync(open()).shouldAskAboutWaves(), isFalse);
      settings
        ..kept = const WaveNotificationSettings()
        ..failure = const GroupsStorageFailure('no');
      expect(await sync(open()).shouldAskAboutWaves(), isFalse);
      settings.failure = null;
      waves.failure = const UnknownFailure('no');
      expect(await sync(open()).shouldAskAboutWaves(), isFalse);
    });
  });
}
