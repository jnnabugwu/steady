import 'package:analytics/analytics.dart';
import 'package:analytics/testing.dart';
import 'package:checkin_presentation/checkin_presentation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:health_sync_data/health_sync_data.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:metrics_presentation/metrics_presentation.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:steady/apple_health_card.dart';
import 'package:steady/cal_ai_health_card.dart';
import 'package:steady/health_nudge.dart';
import 'package:steady/providers.dart';
import 'package:ui_kit/ui_kit.dart';

/// Today's "Nothing from Apple Health this week" card and Settings' "Open
/// Health" (#342).
void main() {
  final today = DateTime(2026, 12, 19);
  DateTime daysAgo(int n) => DateTime(today.year, today.month, today.day - n);

  group('healthLooksOff', () {
    test('nothing read: off', () {
      expect(healthLooksOff({}, today), isTrue);
    });

    test('steps six days ago: on', () {
      expect(
        healthLooksOff({
          daysAgo(6): HealthDayTotals(date: daysAgo(6), steps: 3200),
        }, today),
        isFalse,
      );
    });

    test('active energy alone: on', () {
      expect(
        healthLooksOff({
          today: HealthDayTotals(date: today, caloriesBurnedActive: 120),
        }, today),
        isFalse,
      );
    });

    test('steps only before the week: off', () {
      expect(
        healthLooksOff({
          daysAgo(7): HealthDayTotals(date: daysAgo(7), steps: 3200),
        }, today),
        isTrue,
      );
    });

    test('weight and calories eaten, but no steps or energy: off', () {
      expect(
        healthLooksOff({
          today: HealthDayTotals(
            date: today,
            weightKg: 80,
            caloriesEatenOther: 1900,
          ),
        }, today),
        isTrue,
      );
    });
  });

  group('Today card', () {
    late DateTime clock;
    late InMemoryCalAiCardSnoozeStore snooze;
    late RecordingAnalytics analytics;
    late List<Uri> opened;

    setUp(() {
      clock = DateTime(2026, 12, 19, 9);
      snooze = InMemoryCalAiCardSnoozeStore();
      analytics = RecordingAnalytics();
      opened = [];
    });

    final card = find.byKey(const Key('healthNudgeCard'));

    // Not the app's list: it binds analyticsProvider, which this overrides.
    List<Override> overrides(HealthKitRepository? health) => [
      if (health != null) ...[
        healthKitRepositoryProvider.overrideWithValue(health),
        metricsHealthKitRepositoryProvider.overrideWithValue(health),
      ],
      checkInClockProvider.overrideWithValue(() => clock),
      healthNudgeSnoozeStoreProvider.overrideWithValue(snooze),
      calAiCardSnoozeStoreProvider.overrideWithValue(
        InMemoryCalAiCardSnoozeStore(),
      ),
      analyticsProvider.overrideWithValue(analytics),
      appLinkOpenerProvider.overrideWithValue((uri) async {
        opened.add(uri);
        return true;
      }),
    ];

    Future<ProviderContainer> pump(
      WidgetTester tester, {
      HealthKitRepository? health,
    }) async {
      // A ProviderScope, not a container kept until tearDown: a test that
      // pumps again (a later launch) disposes the last one's timers.
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: overrides(health),
          child: ShadcnApp(
            theme: steadyTheme,
            home: Scaffold(
              child: SingleChildScrollView(child: HealthNudgeCard(date: today)),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final container = ProviderScope.containerOf(
        tester.element(find.byType(HealthNudgeCard)),
      );
      return container;
    }

    InMemoryHealthKitRepository asked({
      List<HealthDayTotals> days = const [],
    }) => InMemoryHealthKitRepository(
      status: HealthAuthorizationStatus.requested,
      days: days,
    );

    testWidgets('nothing on the Mac (no Health)', (tester) async {
      await pump(tester);
      expect(card, findsNothing);
    });

    testWidgets('nothing before the sheet: the pill or the Cal AI card asks', (
      tester,
    ) async {
      final container = await pump(
        tester,
        health: InMemoryHealthKitRepository(),
      );
      expect(card, findsNothing);
      expect(
        container.read(todayHealthPromptProvider(today)),
        isNot(TodayHealthPrompt.reconnectHealth),
      );
    });

    testWidgets(
      'asked, nothing comes back: the card, ahead of the Cal AI card',
      (tester) async {
        final container = await pump(tester, health: asked());
        expect(card, findsOneWidget);
        expect(
          container.read(todayHealthPromptProvider(today)),
          TodayHealthPrompt.reconnectHealth,
        );
      },
    );

    testWidgets('asked, with steps this week: nothing', (tester) async {
      await pump(
        tester,
        health: asked(days: [HealthDayTotals(date: today, steps: 4000)]),
      );
      expect(card, findsNothing);
    });

    testWidgets('never asks again: no sheet from showing or tapping', (
      tester,
    ) async {
      final health = asked();
      await pump(tester, health: health);
      await tester.tap(find.byKey(const Key('healthNudgeCard_openHealth')));
      await tester.pumpAndSettle();
      expect(health.requestAuthorizationCalls, 0);
    });

    testWidgets('"Open Health" opens the Health app and records the tap', (
      tester,
    ) async {
      await pump(tester, health: asked());
      await tester.tap(find.byKey(const Key('healthNudgeCard_openHealth')));
      await tester.pumpAndSettle();

      expect(opened, [Uri.parse('x-apple-health://')]);
      expect(analytics.events, [
        AnalyticsEvent.buttonTapped(AnalyticsButton.healthNudgeOpenHealth),
      ]);
      // Still there: it goes once Health sends something.
      expect(card, findsOneWidget);
    });

    testWidgets('"Not now" hides it for 14 days, remembered in the store', (
      tester,
    ) async {
      await pump(tester, health: asked());
      await tester.tap(find.byKey(const Key('healthNudgeCard_notNow')));
      await tester.pumpAndSettle();

      expect(card, findsNothing);
      expect(await snooze.read(), clock);
      expect(analytics.events, [
        AnalyticsEvent.buttonTapped(AnalyticsButton.healthNudgeNotNow),
      ]);

      clock = DateTime(2027, 1, 1, 9);
      await pump(tester, health: asked());
      expect(card, findsNothing, reason: '13 days on');

      clock = DateTime(2027, 1, 2, 9);
      await pump(tester, health: asked());
      expect(card, findsOneWidget, reason: '14 days on');
    });
  });

  group('Settings → Apple Health', () {
    final openHealth = find.byKey(const Key('appleHealthOpenHealthButton'));

    Future<void> pump(WidgetTester tester, HealthKitRepository health) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...appProviderOverridesFor(isIOS: false),
            healthKitRepositoryProvider.overrideWithValue(health),
          ],
          child: const ShadcnApp(
            theme: steadyTheme,
            home: Scaffold(
              child: SingleChildScrollView(child: AppleHealthCard()),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('"Open Health" when asked and nothing comes back', (
      tester,
    ) async {
      await pump(
        tester,
        InMemoryHealthKitRepository(
          status: HealthAuthorizationStatus.requested,
        ),
      );
      expect(openHealth, findsOneWidget);
      expect(find.text(healthWorkoutsSourceLine), findsOneWidget);
    });

    testWidgets('no "Open Health" with steps this week, or before the sheet', (
      tester,
    ) async {
      final now = DateTime.now();
      await pump(
        tester,
        InMemoryHealthKitRepository(
          status: HealthAuthorizationStatus.requested,
          days: [
            HealthDayTotals(
              date: DateTime(now.year, now.month, now.day),
              steps: 4000,
            ),
          ],
        ),
      );
      expect(openHealth, findsNothing);

      await pump(tester, InMemoryHealthKitRepository());
      expect(openHealth, findsNothing);
    });
  });
}
