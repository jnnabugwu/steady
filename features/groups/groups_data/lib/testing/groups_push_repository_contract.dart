import 'package:failures/failures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:groups_domain/groups_domain.dart';

/// What the shared contract needs to set up and look at.
abstract interface class GroupsPushHarness {
  /// Under test.
  GroupsPushRepository get repository;

  /// Whose member it sends as.
  GroupsMemberRepository get members;

  /// Whether the person agreed.
  void setConsent({required bool given});

  /// Whether requests can't get through.
  void setOffline({required bool offline});

  /// Whether Groups are switched off on the server.
  void setTurnedOff({required bool off});

  /// Puts the member in a group.
  Future<void> joinAGroup();

  /// Takes the member out of every group, as the server does.
  Future<void> leaveEveryGroup();

  /// Bans the member.
  Future<void> ban();

  /// What waves go to now.
  List<WaveDevice> get devices;

  /// How many requests about notifications reached the server.
  int get pushRequests;
}

Matcher _fails<F extends GroupsFailure>() =>
    isA<Err<Unit>>().having((e) => e.failure, 'failure', isA<F>());

/// A device to send waves to.
const waveDevice = WaveDevice(
  token: 'a1b2c3',
  environment: PushEnvironment.production,
  timeZone: 'America/Chicago',
);

/// Checks a [GroupsPushRepository] against its documentation.
void runGroupsPushRepositoryContract(GroupsPushHarness Function() create) {
  late GroupsPushHarness h;

  setUp(() async {
    h = create();
    await h.members.createMember('Maya');
    await h.joinAGroup();
  });

  test('on sends the device, and again replaces it', () async {
    expect(await h.repository.turnOn(waveDevice), isA<Ok<Unit>>());
    const moved = WaveDevice(
      token: 'a1b2c3',
      environment: PushEnvironment.production,
      timeZone: 'Europe/Paris',
    );
    expect(await h.repository.turnOn(moved), isA<Ok<Unit>>());
    expect(h.devices, [moved]);
  });

  test('off removes it, and again is fine', () async {
    await h.repository.turnOn(waveDevice);
    expect(await h.repository.turnOff('a1b2c3'), isA<Ok<Unit>>());
    expect(await h.repository.turnOff('a1b2c3'), isA<Ok<Unit>>());
    expect(h.devices, isEmpty);
  });

  test('without consent, on sends nothing; off still works', () async {
    await h.repository.turnOn(waveDevice);
    final before = h.pushRequests;
    h.setConsent(given: false);
    expect(
      await h.repository.turnOn(waveDevice),
      _fails<GroupsConsentNotGivenFailure>(),
    );
    expect(h.pushRequests, before);
    expect(await h.repository.turnOff('a1b2c3'), isA<Ok<Unit>>());
    expect(h.devices, isEmpty);
  });

  test('in no group, on says so; off is done', () async {
    await h.leaveEveryGroup();
    expect(
      await h.repository.turnOn(waveDevice),
      _fails<GroupsNotInGroupFailure>(),
    );
    expect(await h.repository.turnOff('a1b2c3'), isA<Ok<Unit>>());
  });

  test('with no member nothing is sent', () async {
    await h.members.deleteMember();
    final before = h.pushRequests;
    expect(
      await h.repository.turnOn(waveDevice),
      _fails<GroupsNotAMemberFailure>(),
    );
    expect(await h.repository.turnOff('a1b2c3'), isA<Ok<Unit>>());
    expect(h.pushRequests, before);
  });

  test('banned: on says so; off is done', () async {
    await h.ban();
    expect(
      await h.repository.turnOn(waveDevice),
      _fails<GroupsBannedFailure>(),
    );
    expect(await h.repository.turnOff('a1b2c3'), isA<Ok<Unit>>());
  });

  test('offline, or switched off: neither is done', () async {
    await h.repository.turnOn(waveDevice);
    h.setOffline(offline: true);
    for (final result in [
      await h.repository.turnOn(waveDevice),
      await h.repository.turnOff('a1b2c3'),
    ]) {
      expect(result, _fails<GroupsOfflineFailure>());
    }
    h
      ..setOffline(offline: false)
      ..setTurnedOff(off: true);
    for (final result in [
      await h.repository.turnOn(waveDevice),
      await h.repository.turnOff('a1b2c3'),
    ]) {
      expect(result, _fails<GroupsTurnedOffFailure>());
    }
    expect(h.devices, [waveDevice]);
  });
}
