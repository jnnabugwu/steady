/// Which notifications people tap, iPhone only, for the `notification_opened`
/// usage event. The iOS side is `SteadyNotificationOpens`
/// (`app/ios/Runner/AppDelegate.swift`); change both together.
library;

import 'dart:async';

import 'package:analytics/analytics.dart';
import 'package:flutter/services.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'notification_opens.g.dart';

/// The notifications tapped, kept by iOS until they're taken.
abstract interface class NotificationOpens {
  /// The kinds tapped since the last call, oldest first; forgets them.
  Future<List<NotificationKind>> takeOpened();

  /// One is tapped while Steady is running.
  Stream<void> get opened;
}

/// The real one, over `steady/notification_opens`.
class MethodChannelNotificationOpens implements NotificationOpens {
  /// Creates it over [channel] (tests pass a mocked one) and starts
  /// listening for `opened`.
  MethodChannelNotificationOpens([
    this.channel = const MethodChannel('steady/notification_opens'),
  ]) {
    channel.setMethodCallHandler((call) async {
      if (call.method == 'opened') _opened.add(null);
    });
  }

  /// The channel.
  final MethodChannel channel;

  final _opened = StreamController<void>.broadcast();

  @override
  Stream<void> get opened => _opened.stream;

  /// Empty when iOS can't say: a usage event isn't worth an error. A kind
  /// this version doesn't know is left out.
  @override
  Future<List<NotificationKind>> takeOpened() async {
    try {
      final names = await channel.invokeListMethod<String>('takeOpened');
      final kinds = NotificationKind.values.asNameMap();
      return [for (final name in names ?? const <String>[]) ?kinds[name]];
    } on PlatformException {
      return const [];
    } on MissingPluginException {
      return const [];
    }
  }
}

/// The notifications tapped: `null` except on the iPhone, where
/// `appProviderOverridesFor(isIOS: true)` binds it.
///
/// `keepAlive`: it holds the channel's listener.
@Riverpod(keepAlive: true)
NotificationOpens? notificationOpens(Ref ref) => null;
