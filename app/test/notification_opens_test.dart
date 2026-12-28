import 'dart:async';
import 'dart:io';

import 'package:analytics/analytics.dart';
import 'package:analytics/testing.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:steady/main.dart';
import 'package:steady/notification_opens.dart';
import 'package:steady/providers.dart';

class _Opens implements NotificationOpens {
  final _opened = StreamController<void>.broadcast();
  List<NotificationKind> waiting = [];

  void tap(NotificationKind kind) {
    waiting.add(kind);
    _opened.add(null);
  }

  @override
  Stream<void> get opened => _opened.stream;

  @override
  Future<List<NotificationKind>> takeOpened() async {
    final taken = waiting;
    waiting = [];
    return taken;
  }
}

void main() {
  testWidgets('a tap that launched Steady, one while it runs and one while '
      'it was away are each recorded once', (tester) async {
    final opens = _Opens()..waiting = [NotificationKind.checkIn];
    final analytics = RecordingAnalytics();
    List<AnalyticsEvent> recorded() => [
      for (final event in analytics.events)
        if (event.name == 'notification_opened') event,
    ];
    AnalyticsEvent opened(NotificationKind kind) =>
        AnalyticsEvent.notificationOpened(kind: kind);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...appProviderOverridesFor(isIOS: false),
          notificationOpensProvider.overrideWithValue(opens),
        ],
        child: ProviderScope(
          overrides: [analyticsProvider.overrideWithValue(analytics)],
          child: const SteadyApp(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(recorded(), [opened(NotificationKind.checkIn)]);

    opens.tap(NotificationKind.wave);
    await tester.pumpAndSettle();
    expect(recorded(), [
      opened(NotificationKind.checkIn),
      opened(NotificationKind.wave),
    ]);

    [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ].forEach(tester.binding.handleAppLifecycleStateChanged);
    opens.waiting = [NotificationKind.workoutEvening];
    [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ].forEach(tester.binding.handleAppLifecycleStateChanged);
    await tester.pumpAndSettle();
    expect(recorded(), [
      opened(NotificationKind.checkIn),
      opened(NotificationKind.wave),
      opened(NotificationKind.workoutEvening),
    ]);
  });

  group('the channel', () {
    TestWidgetsFlutterBinding.ensureInitialized();
    const channel = MethodChannel('steady/notification_opens');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    tearDown(() => messenger.setMockMethodCallHandler(channel, null));

    test('reads the kinds, leaving out one it doesn’t know', () async {
      messenger.setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'takeOpened');
        return ['checkIn', 'somethingNewer', 'wave'];
      });
      expect(await MethodChannelNotificationOpens().takeOpened(), [
        NotificationKind.checkIn,
        NotificationKind.wave,
      ]);
    });

    test('no answer from iOS is nothing opened', () async {
      expect(await MethodChannelNotificationOpens().takeOpened(), isEmpty);
      messenger.setMockMethodCallHandler(
        channel,
        (call) async => throw PlatformException(code: 'no'),
      );
      expect(await MethodChannelNotificationOpens().takeOpened(), isEmpty);
    });

    test('says when one is tapped', () async {
      final opens = MethodChannelNotificationOpens();
      final heard = expectLater(opens.opened, emits(null));
      await messenger.handlePlatformMessage(
        channel.name,
        channel.codec.encodeMethodCall(const MethodCall('opened')),
        (_) {},
      );
      await heard;
    });
  });

  test('the iPhone’s side sends exactly the kinds Dart knows', () {
    final sent = <String>{};
    for (final file in Directory('ios/Runner').listSync().whereType<File>()) {
      if (!file.path.endsWith('.swift')) continue;
      final calls = RegExp(r'SteadyNotificationOpens\.record\(([^)]*)\)')
          .allMatches(file.readAsStringSync());
      for (final call in calls) {
        sent.addAll(RegExp('"([^"]+)"').allMatches(call[1]!).map((m) => m[1]!));
      }
    }
    expect(sent, {for (final kind in NotificationKind.values) kind.name});
  });
}
