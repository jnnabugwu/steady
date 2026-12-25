import 'dart:async';

import 'package:failures/failures.dart';
import 'package:flutter/services.dart';
import 'package:groups_domain/groups_domain.dart';

/// The wave notifications' channel (#414). The iOS side is
/// `SteadyWaveNotifications` in `app/ios/Runner/WaveNotificationChannel.swift`;
/// change both together.
const waveNotificationsChannelName = 'steady/wave_notifications';

/// A [WaveNotifications] over the `steady/wave_notifications` channel, iOS
/// only. Thin: it marshals; when to ask and what a tap opens are the
/// caller's.
///
/// Wire format (Dart → iOS):
/// - `permission` returns `{"status": "notDetermined" | "denied" |
///   "allowed", "asked": bool, "requested": bool}`. Never asks.
/// - `requestPermission` shows iOS's sheet if it never has, and returns the
///   status.
/// - `markAsked` remembers that Steady's own screen was shown.
/// - `device` registers with Apple and returns `{"token", "environment":
///   "sandbox" | "production", "timeZone"}`.
/// - `takeOpenedGroup` returns the `groupId` of the last tapped wave (`""`
///   when it had none) and forgets it, or `null`.
/// - `openSettings` opens Steady's notification settings.
///
/// iOS → Dart: `waveOpened` (no arguments) when one is tapped while the
/// engine is running.
///
/// Failures are `PlatformChannelFailure`s, never with a token in them.
class MethodChannelWaveNotifications implements WaveNotifications {
  /// Creates it on [channel] (the real one by default) and starts listening
  /// for `waveOpened`.
  MethodChannelWaveNotifications({
    MethodChannel? channel,
    this.deviceTimeout = const Duration(seconds: 20),
  }) : _channel = channel ?? const MethodChannel(waveNotificationsChannelName) {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'waveOpened') _opened.add(null);
    });
  }

  final MethodChannel _channel;

  /// The longest wait for Apple's token. Without a connection iOS may never
  /// answer at all.
  final Duration deviceTimeout;

  final _opened = StreamController<void>.broadcast();

  @override
  ResultFuture<WavePermissionStatus> permission() => _invoke(
    'permission',
    (reply) => switch (reply) {
      {
        'status': final Object? status,
        'asked': final bool asked,
        'requested': final bool requested,
      } =>
        (permission: _permission(status), asked: asked, requested: requested),
      _ => throw const FormatException(),
    },
  );

  @override
  ResultFuture<WavePermission> requestPermission() =>
      _invoke('requestPermission', _permission);

  @override
  ResultFuture<Unit> markAsked() => _invoke('markAsked', (_) => unit);

  @override
  ResultFuture<WaveDevice> device() => _invoke(
    'device',
    (reply) => switch (reply) {
      {
        'token': final String token,
        'environment': final String environment,
        'timeZone': final String timeZone,
      }
          when token.isNotEmpty && timeZone.isNotEmpty =>
        WaveDevice(
          token: token,
          environment: switch (environment) {
            'sandbox' => PushEnvironment.sandbox,
            'production' => PushEnvironment.production,
            _ => throw const FormatException(),
          },
          timeZone: timeZone,
        ),
      _ => throw const FormatException(),
    },
    timeout: deviceTimeout,
  );

  @override
  ResultFuture<String?> takeOpenedGroup() => _invoke(
    'takeOpenedGroup',
    (reply) => switch (reply) {
      null => null,
      final String groupId => groupId,
      _ => throw const FormatException(),
    },
  );

  @override
  Stream<void> get waveOpened => _opened.stream;

  @override
  ResultFuture<Unit> openSettings() => _invoke('openSettings', (_) => unit);

  static WavePermission _permission(Object? reply) => switch (reply) {
    'allowed' => WavePermission.allowed,
    'denied' => WavePermission.denied,
    'notDetermined' => WavePermission.notDetermined,
    _ => throw const FormatException(),
  };

  Future<Result<T>> _invoke<T>(
    String method,
    T Function(Object? reply) decode, {
    Duration? timeout,
  }) async {
    try {
      final reply = _channel.invokeMethod<Object?>(method);
      return Ok(
        decode(await (timeout == null ? reply : reply.timeout(timeout))),
      );
    } on PlatformException catch (e) {
      return Err(
        PlatformChannelFailure(
          'Wave notifications: $method failed: ${e.message ?? e.code}',
          code: e.code,
          cause: e,
        ),
      );
    } on Object catch (e) {
      // Not there, not in time, or an answer this can't read, which may hold
      // a token: say only which call it was.
      return Err(
        PlatformChannelFailure(
          'Wave notifications: $method gave no usable answer',
          cause: e.runtimeType,
        ),
      );
    }
  }
}
