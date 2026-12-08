import 'dart:async';

import 'package:analytics/analytics.dart';
import 'package:analytics/testing.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:steady/app_router.dart';
import 'package:steady/main.dart';
import 'package:steady/providers.dart';
import 'package:steady/screen_tracking.dart';
import 'package:steady/usage_sharing.dart';

/// Every route path template in [routes], absolute (`/checkin/:date`).
List<String> routeTemplates(List<RouteBase> routes, [String parent = '']) => [
  for (final route in routes)
    if (route is GoRoute) ...[
      _join(parent, route.path),
      ...routeTemplates(route.routes, _join(parent, route.path)),
    ] else
      ...routeTemplates(route.routes, parent),
];

String _join(String parent, String path) => path.startsWith('/')
    ? path
    : parent == '/'
    ? '/$path'
    : '$parent/$path';

void main() {
  group('analyticsScreenFor', () {
    test("every route in the app has a screen, so none is sent as 'other'", () {
      final templates = routeTemplates($appRoutes);
      // Guards the walk itself: a nested and a pushed route are in it.
      expect(templates, containsAll(['/checkin/:date', '/subscribe']));
      for (final template in templates) {
        expect(
          analyticsScreenFor(template),
          isNot(AnalyticsScreen.other),
          reason: '$template needs a screen in analyticsScreenFor',
        );
      }
    });

    test('each screen is named by one route only', () {
      final screens = routeTemplates($appRoutes).map(analyticsScreenFor);
      expect(screens.toSet(), hasLength(screens.length));
    });

    test('a location is never a template: a date in it goes nowhere', () {
      expect(analyticsScreenFor('/checkin/2026-12-08'), AnalyticsScreen.other);
      expect(analyticsScreenFor(null), AnalyticsScreen.other);
    });
  });

  group('ScreenTracker', () {
    late RecordingAnalytics analytics;
    late DateTime now;
    late ScreenTracker tracker;

    setUp(() {
      analytics = RecordingAnalytics();
      now = DateTime(2026, 12, 8, 21);
      tracker = ScreenTracker(analytics, clock: () => now);
    });

    test('views a screen, and leaves it with its seconds for the next', () {
      tracker.show(AnalyticsScreen.today);
      now = now.add(const Duration(seconds: 42, milliseconds: 900));
      tracker.show(AnalyticsScreen.checkIn);

      expect(analytics.events, [
        AnalyticsEvent.screenViewed(AnalyticsScreen.today),
        AnalyticsEvent.screenLeft(
          screen: AnalyticsScreen.today,
          seconds: 42,
          backgrounded: false,
        ),
        AnalyticsEvent.screenViewed(AnalyticsScreen.checkIn),
      ]);
    });

    test('the same screen again is not a new view', () {
      tracker
        ..show(AnalyticsScreen.week)
        ..show(AnalyticsScreen.week);
      expect(analytics.events, [
        AnalyticsEvent.screenViewed(AnalyticsScreen.week),
      ]);
    });

    test('leaving the app leaves the screen, and coming back views it '
        'again', () {
      tracker.show(AnalyticsScreen.paywall);
      now = now.add(const Duration(seconds: 7));
      tracker.background();
      now = now.add(const Duration(hours: 3));
      tracker
        ..background()
        ..foreground();

      expect(analytics.events, [
        AnalyticsEvent.screenViewed(AnalyticsScreen.paywall),
        AnalyticsEvent.screenLeft(
          screen: AnalyticsScreen.paywall,
          seconds: 7,
          backgrounded: true,
        ),
        AnalyticsEvent.screenViewed(AnalyticsScreen.paywall),
      ]);
    });

    test('a route change while away is viewed on return, not before', () {
      tracker
        ..show(AnalyticsScreen.today)
        ..background()
        ..show(AnalyticsScreen.checkIn);
      expect(analytics.events, hasLength(2));

      tracker.foreground();
      expect(
        analytics.events.last,
        AnalyticsEvent.screenViewed(AnalyticsScreen.checkIn),
      );
    });
  });

  /// The real app with the real override list, its usage events going
  /// through a real [PostHogAnalytics] (App Store install, sharing on) to a
  /// fake PostHog client.
  group('the app', () {
    late _FakePostHogClient client;

    Future<ProviderContainer> pumpApp(WidgetTester tester) async {
      client = _FakePostHogClient();
      final postHog = PostHogAnalytics(
        client: client,
        installSource: const _AppStore(),
        store: _SharingOn(),
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...appProviderOverrides,
            postHogAnalyticsProvider.overrideWithValue(postHog),
          ],
          child: const SteadyApp(),
        ),
      );
      await tester.runAsync(() => postHog.status);
      await tester.pumpAndSettle();
      return ProviderScope.containerOf(tester.element(find.byType(SteadyApp)));
    }

    List<Map<String, Object>> sent(String name) => [
      for (final (n, properties) in client.captured)
        if (n == name) properties,
    ];

    testWidgets('reports tabs, nested routes and pushed routes by name, as '
        "PostHog's screen events", (tester) async {
      final container = await pumpApp(tester);
      final router = container.read(routerProvider);
      expect(client.screens, ['today']);

      // A tab, through the bar, records its button too.
      await tester.tap(
        find.descendant(
          of: find.byKey(const Key('appTabBar')),
          matching: find.text('Week'),
        ),
      );
      await tester.pumpAndSettle();
      expect(sent('button_tapped'), [
        {'button': 'tabWeek'},
      ]);

      // Pushed over the shell, then popped back.
      unawaited(router.push<void>(const ImportRoute().location));
      await tester.pumpAndSettle();
      router.pop();
      await tester.pumpAndSettle();

      // A dated route, by its template: the date never leaves.
      router.go(CheckInRoute(date: DateTime(2026, 12, 8)).location);
      await tester.pumpAndSettle();

      expect(client.screens, ['today', 'week', 'import', 'week', 'checkIn']);
      expect(sent('screen_left').map((p) => p['screen']), [
        'today',
        'week',
        'import',
        'week',
      ]);
      expect(
        client.captured.map((e) => e.$1),
        isNot(contains('screen_viewed')),
      );
      for (final (_, properties) in client.captured) {
        expect(properties.values.join(), isNot(contains('2026')));
      }
    });

    testWidgets('going to the background leaves the screen', (tester) async {
      await pumpApp(tester);
      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
        ..handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();

      expect(sent('screen_left'), [
        {'screen': 'today', 'seconds': 0, 'backgrounded': true},
      ]);

      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(client.screens, ['today', 'today']);
    });
  });
}

final class _AppStore implements InstallSourceReader {
  const _AppStore();

  @override
  Future<InstallSource> read() async => InstallSource.appStore;
}

final class _SharingOn implements UsageSharingStore {
  @override
  Future<bool> isOff() async => false;

  @override
  Future<void> setOff({required bool off}) async {}
}

final class _FakePostHogClient implements PostHogClient {
  final captured = <(String, Map<String, Object>)>[];
  final screens = <String>[];

  @override
  Future<void> setup({required bool optOut}) async {}

  @override
  Future<void> capture(String name, Map<String, Object> properties) async =>
      captured.add((name, properties));

  @override
  Future<void> screen(String name) async => screens.add(name);

  @override
  Future<void> optIn() async {}

  @override
  Future<void> optOut() async {}
}
