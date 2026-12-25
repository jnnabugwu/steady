import 'dart:async';

import 'package:failures/failures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:groups_data/groups_data.dart';
import 'package:groups_domain/groups_domain.dart';

T value<T>(Result<T> result) => (result as Ok<T>).value;

/// The wire format against a stand-in for `WaveNotificationChannel.swift`.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel(waveNotificationsChannelName);
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late MethodChannelWaveNotifications waves;
  Object? reply;

  setUp(() {
    messenger.setMockMethodCallHandler(channel, (_) async => reply);
    waves = MethodChannelWaveNotifications(
      deviceTimeout: const Duration(milliseconds: 20),
    );
  });
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test('the permission, and what was asked', () async {
    for (final status in WavePermission.values) {
      reply = {'status': status.name, 'asked': true, 'requested': false};
      expect(value(await waves.permission()), (
        permission: status,
        asked: true,
        requested: false,
      ));
    }
    reply = 'denied';
    expect(value(await waves.requestPermission()), WavePermission.denied);
  });

  test('the device', () async {
    reply = {
      'token': 'a1b2c3',
      'environment': 'sandbox',
      'timeZone': 'Europe/Paris',
    };
    final device = value(await waves.device());
    expect(
      device,
      const WaveDevice(
        token: 'a1b2c3',
        environment: PushEnvironment.sandbox,
        timeZone: 'Europe/Paris',
      ),
    );
    expect('$device', isNot(contains('a1b2c3')));
  });

  test('an answer it cannot read fails without quoting the token', () async {
    reply = {'token': 'a1b2c3', 'environment': 'moon', 'timeZone': 'X'};
    final failure = (await waves.device() as Err<WaveDevice>).failure;
    expect(failure, isA<PlatformChannelFailure>());
    expect('$failure ${failure.cause}', isNot(contains('a1b2c3')));
  });

  test('Apple never answering (no connection) is a failure', () async {
    messenger.setMockMethodCallHandler(
      channel,
      (_) => Completer<Object?>().future,
    );
    expect(await waves.device(), isA<Err<WaveDevice>>());
  });

  test('a tap: the group, once, and the call that says so', () async {
    reply = 'some-group';
    expect(value(await waves.takeOpenedGroup()), 'some-group');
    reply = null;
    expect(value(await waves.takeOpenedGroup()), isNull);
    final opened = waves.waveOpened.first;
    await messenger.handlePlatformMessage(
      waveNotificationsChannelName,
      const StandardMethodCodec().encodeMethodCall(
        const MethodCall('waveOpened'),
      ),
      (_) {},
    );
    await opened;
  });

  test('no channel here (the Mac) is a failure, not a crash', () async {
    messenger.setMockMethodCallHandler(channel, null);
    expect(await waves.permission(), isA<Err<WavePermissionStatus>>());
    expect(await waves.markAsked(), isA<Err<Unit>>());
    expect(await waves.openSettings(), isA<Err<Unit>>());
  });
}
