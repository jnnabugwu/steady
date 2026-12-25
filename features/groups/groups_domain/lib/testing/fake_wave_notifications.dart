import 'dart:async';

import 'package:failures/failures.dart';
import 'package:groups_domain/groups_domain.dart';

/// A [WaveNotifications] in memory, standing in for iOS.
class FakeWaveNotifications implements WaveNotifications {
  /// Creates it with iOS's current answer.
  FakeWaveNotifications({this.current = WavePermission.notDetermined});

  /// iOS's answer now.
  WavePermission current;

  /// What the person says to iOS's question.
  WavePermission answer = WavePermission.allowed;

  /// Whether iOS's question was ever shown, by anything in Steady.
  bool iosAsked = false;

  /// As in [WavePermissionStatus].
  bool asked = false;

  /// As in [WavePermissionStatus].
  bool requested = false;

  /// The token and time zone Apple and iOS give now.
  WaveDevice deviceNow = const WaveDevice(
    token: 'a1b2c3',
    environment: PushEnvironment.production,
    timeZone: 'America/Chicago',
  );

  /// Every call's failure while set.
  Failure? failure;

  /// Every call but reads of the permission, in order.
  final List<String> calls = [];

  String? _opened;
  final _taps = StreamController<void>.broadcast();

  /// The person taps a wave for [groupId].
  void tap(String groupId) {
    _opened = groupId;
    _taps.add(null);
  }

  @override
  ResultFuture<WavePermissionStatus> permission() async =>
      _or(() => (permission: current, asked: asked, requested: requested));

  @override
  ResultFuture<WavePermission> requestPermission() async {
    calls.add('request');
    return _or(() {
      requested = true;
      if (!iosAsked && current != WavePermission.allowed) current = answer;
      iosAsked = true;
      return current;
    });
  }

  @override
  ResultFuture<Unit> markAsked() async {
    calls.add('markAsked');
    return _or(() {
      asked = true;
      return unit;
    });
  }

  @override
  ResultFuture<WaveDevice> device() async {
    calls.add('device');
    return _or(() => deviceNow);
  }

  @override
  ResultFuture<String?> takeOpenedGroup() async => _or(() {
    final opened = _opened;
    _opened = null;
    return opened;
  });

  @override
  Stream<void> get waveOpened => _taps.stream;

  @override
  ResultFuture<Unit> openSettings() async {
    calls.add('settings');
    return _or(() => unit);
  }

  Result<T> _or<T>(T Function() answer) =>
      failure == null ? Ok(answer()) : Err(failure!);
}

/// A [WaveNotificationSettingsRepository] in memory.
class InMemoryWaveNotificationSettingsRepository
    implements WaveNotificationSettingsRepository {
  /// What's kept.
  WaveNotificationSettings kept = const WaveNotificationSettings();

  /// Every call's failure while set.
  GroupsStorageFailure? failure;

  @override
  ResultFuture<WaveNotificationSettings> read() async => _set(kept);

  @override
  ResultFuture<WaveNotificationSettings> setOn({required bool on}) async =>
      _set(WaveNotificationSettings(on: on, sentToken: kept.sentToken));

  @override
  ResultFuture<WaveNotificationSettings> setSentToken(String? token) async =>
      _set(WaveNotificationSettings(on: kept.on, sentToken: token));

  Result<WaveNotificationSettings> _set(WaveNotificationSettings next) {
    if (failure case final failure?) return Err(failure);
    return Ok(kept = next);
  }
}
