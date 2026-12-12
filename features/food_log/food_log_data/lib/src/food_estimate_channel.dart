import 'dart:async';

import 'package:failures/failures.dart';
import 'package:flutter/services.dart';
import 'package:food_log_domain/food_log_domain.dart';

/// The food estimates' channel name (#231). The iOS side is
/// `SteadyFoodEstimates` in `app/ios/Runner/FoodEstimateChannel.swift`;
/// change both together.
const foodEstimatesChannelName = 'steady/food_estimates';

/// A [FoodEstimateNotifications] over the `steady/food_estimates` channel,
/// iOS only. Thin: it marshals; the copy and when to post are the caller's.
///
/// Wire format (Dart → iOS):
/// - `permission` returns `{"status": "notDetermined" | "denied" |
///   "allowed", "asked": bool}`. iOS's `provisional` and `ephemeral` are
///   `allowed`. Never asks.
/// - `requestPermission` shows iOS's sheet if it never has (alerts only),
///   records that Steady asked, and returns the status.
/// - `markAsked` records that Steady asked, showing nothing.
/// - `notifyReady` with `{"id", "title", "body"}` posts the meal's
///   notification now: silent, not time-sensitive, replacing one for the
///   same meal.
/// - `withdraw` with `{"id"}` removes the meal's notification, delivered
///   or pending.
/// - `takeOpenedMeals` returns the ids of meals whose notification was
///   tapped (`[String]`, oldest first), and forgets them.
///
/// iOS → Dart: `mealsOpened` (no arguments) when one is tapped while the
/// engine is running.
///
/// Errors are `PlatformChannelFailure`s.
class MethodChannelFoodEstimateNotifications
    implements FoodEstimateNotifications {
  /// Creates it on [channel] (the real one by default) and starts
  /// listening for `mealsOpened`.
  MethodChannelFoodEstimateNotifications({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel(foodEstimatesChannelName) {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'mealsOpened') _opened.add(null);
    });
  }

  final MethodChannel _channel;
  final _opened = StreamController<void>.broadcast();

  @override
  ResultFuture<EstimateNotificationStatus> permission() => _invoke(
    _channel,
    'permission',
    decode: (reply) => switch (reply) {
      {'status': final Object? status, 'asked': final bool asked} => (
        permission: _decodePermission(status),
        asked: asked,
      ),
      _ => throw FormatException('Unknown permission answer', reply),
    },
  );

  @override
  ResultFuture<EstimateNotificationPermission> requestPermission() =>
      _invoke(_channel, 'requestPermission', decode: _decodePermission);

  @override
  ResultFuture<Unit> markAsked() =>
      _invoke(_channel, 'markAsked', decode: (_) => unit);

  @override
  ResultFuture<Unit> notifyReady(
    String mealId, {
    required String title,
    required String body,
  }) => _invoke(
    _channel,
    'notifyReady',
    arguments: {'id': mealId, 'title': title, 'body': body},
    decode: (_) => unit,
  );

  @override
  ResultFuture<Unit> withdraw(String mealId) => _invoke(
    _channel,
    'withdraw',
    arguments: {'id': mealId},
    decode: (_) => unit,
  );

  @override
  ResultFuture<List<String>> takeOpenedMeals() => _invoke(
    _channel,
    'takeOpenedMeals',
    decode: (reply) => switch (reply) {
      null => const <String>[],
      final List<Object?> ids => [
        for (final id in ids)
          if (id is String && id.isNotEmpty) id,
      ],
      _ => throw FormatException('Unknown opened meals', reply),
    },
  );

  @override
  Stream<void> get mealsOpened => _opened.stream;

  static EstimateNotificationPermission _decodePermission(Object? reply) =>
      switch (reply) {
        'allowed' => EstimateNotificationPermission.allowed,
        'denied' => EstimateNotificationPermission.denied,
        'notDetermined' => EstimateNotificationPermission.notDetermined,
        _ => throw FormatException('Unknown permission', reply),
      };
}

/// A [FoodBackgroundWork] over the `steady/food_estimates` channel, iOS
/// only: `UIApplication.beginBackgroundTask`, which gives about 30 seconds
/// once Steady leaves the screen.
///
/// Wire format: `beginBackgroundTask` with `{"name"}` returns the task's
/// id (`int`), or `null` when iOS gave none; `endBackgroundTask` with
/// `{"id"}` ends it (nothing if iOS already expired it).
///
/// Never fails: a channel error means [run] does its work without a task.
class MethodChannelBackgroundWork implements FoodBackgroundWork {
  /// Creates it on [channel] (the real one by default).
  const MethodChannelBackgroundWork({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel(foodEstimatesChannelName);

  final MethodChannel _channel;

  @override
  Future<T> run<T>(String name, Future<T> Function() work) async {
    final begun = await _invoke(
      _channel,
      'beginBackgroundTask',
      arguments: {'name': name},
      decode: (reply) => reply is int ? reply : null,
    );
    final id = begun.fold<int?>((_) => null, (id) => id);
    try {
      return await work();
    } finally {
      if (id != null) {
        await _invoke(
          _channel,
          'endBackgroundTask',
          arguments: {'id': id},
          decode: (_) => unit,
        );
      }
    }
  }
}

Future<Result<T>> _invoke<T>(
  MethodChannel channel,
  String method, {
  required T Function(Object? reply) decode,
  Object? arguments,
}) async {
  try {
    final reply = await channel.invokeMethod<Object?>(method, arguments);
    return Ok(decode(reply));
  } on PlatformException catch (e) {
    return Err(
      PlatformChannelFailure(
        'Food estimates: $method failed: ${e.message ?? e.code}',
        code: e.code,
        cause: e,
      ),
    );
  } on MissingPluginException catch (e) {
    return Err(
      PlatformChannelFailure(
        'Food estimates: $method is not available here',
        cause: e,
      ),
    );
  } on FormatException catch (e) {
    return Err(
      PlatformChannelFailure(
        'Food estimates: $method answered something unexpected',
        cause: e,
      ),
    );
  }
}
