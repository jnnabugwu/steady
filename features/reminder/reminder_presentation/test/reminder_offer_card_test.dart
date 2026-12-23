import 'package:analytics/analytics.dart';
import 'package:analytics/testing.dart';
import 'package:checkin_domain/checkin_domain.dart';
import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reminder_domain/reminder_domain.dart';
import 'package:reminder_domain/testing.dart';
import 'package:reminder_presentation/reminder_presentation.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

class _NoCheckIns implements CheckInRepository {
  @override
  ResultFuture<CheckInStatus?> getStatus(DateTime date) async => const Ok(null);

  @override
  ResultFuture<Unit> logCheckIn(DateTime date, CheckInStatus status) async =>
      const Ok(unit);
}

/// Today's one offer of the reminder (#396): no file, off, on, refused.
void main() {
  late FakeReminderScheduler scheduler;
  late InMemoryReminderSettingsRepository settings;
  late RecordingAnalytics analytics;

  setUp(() {
    scheduler = FakeReminderScheduler();
    settings = InMemoryReminderSettingsRepository();
    analytics = RecordingAnalytics();
  });

  Future<void> pump(
    WidgetTester tester, {
    bool supported = true,
    bool use24Hour = false,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        // A new scope each time: a relaunch.
        key: UniqueKey(),
        overrides: [
          reminderSupportAvailableProvider.overrideWithValue(supported),
          reminderSchedulerProvider.overrideWithValue(scheduler),
          reminderSettingsRepositoryProvider.overrideWithValue(settings),
          reminderCheckInRepositoryProvider.overrideWithValue(_NoCheckIns()),
          reminderClockProvider.overrideWithValue(
            () => DateTime(2026, 12, 23, 9),
          ),
          analyticsProvider.overrideWithValue(analytics),
        ],
        child: ShadcnApp(
          theme: steadyTheme,
          home: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(alwaysUse24HourFormat: use24Hour),
              child: const Scaffold(
                child: SingleChildScrollView(child: ReminderOfferCard()),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  final card = find.byKey(const Key('reminderOfferCard'));

  Future<void> tap(WidgetTester tester, String key) async {
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
  }

  AnalyticsEvent answered({required bool on}) =>
      AnalyticsEvent.checkInReminderAnswered(
        on: on,
        from: ReminderAnsweredFrom.today,
      );

  testWidgets('never asked: offered with its time, and iOS is not asked', (
    tester,
  ) async {
    await pump(tester);
    expect(card, findsOneWidget);
    expect(find.textContaining('at 8:30 PM'), findsOneWidget);
    expect(scheduler.permissionRequests, 0);
    expect(analytics.events, isEmpty);
  });

  testWidgets('the time follows a 24-hour phone', (tester) async {
    await pump(tester, use24Hour: true);
    expect(find.textContaining('at 20:30'), findsOneWidget);
  });

  testWidgets('Turn on: iOS is asked, the week is scheduled, and it goes', (
    tester,
  ) async {
    await pump(tester);
    await tap(tester, 'reminderOfferTurnOn');
    expect(scheduler.permissionRequests, 1);
    expect(settings.settings.enabled, isTrue);
    expect(scheduler.scheduled, hasLength(7));
    expect(card, findsNothing);
    expect(analytics.events, [answered(on: true)]);
  });

  testWidgets('No thanks: iOS is never asked, and a relaunch keeps it away', (
    tester,
  ) async {
    await pump(tester);
    await tap(tester, 'reminderOfferNoThanks');
    expect(card, findsNothing);
    expect(scheduler.permissionRequests, 0);
    expect(settings.settings.enabled, isFalse);
    expect(analytics.events, [answered(on: false)]);

    await pump(tester);
    expect(card, findsNothing);
  });

  testWidgets("iOS's no: says so until OK, and a relaunch keeps it away", (
    tester,
  ) async {
    scheduler.answerOnRequest = ReminderPermission.denied;
    await pump(tester);
    await tap(tester, 'reminderOfferTurnOn');
    expect(find.byKey(const Key('reminderOfferRefused')), findsOneWidget);
    expect(find.byKey(const Key('reminderOfferTurnOn')), findsNothing);
    expect(settings.settings.enabled, isFalse);
    expect(scheduler.scheduled, isEmpty);
    expect(analytics.events, [answered(on: false)]);

    await tap(tester, 'reminderOfferClose');
    expect(card, findsNothing);
    await pump(tester);
    expect(card, findsNothing);
  });

  for (final enabled in [true, false]) {
    testWidgets('already answered (${enabled ? 'on' : 'off'}): nothing', (
      tester,
    ) async {
      settings = InMemoryReminderSettingsRepository(
        ReminderSettings(enabled: enabled, hour: 20, minute: 30),
      );
      await pump(tester);
      expect(card, findsNothing);
    });
  }

  testWidgets('a failed save says so, and the offer stays', (tester) async {
    await pump(tester);
    settings.failWith = const ReminderStorageFailure('disk full');
    await tap(tester, 'reminderOfferNoThanks');
    expect(find.byKey(const Key('reminderOfferError')), findsOneWidget);
    expect(find.byKey(const Key('reminderOfferTurnOn')), findsOneWidget);
    expect(analytics.events, isEmpty);
  });

  testWidgets('nothing where there is no reminder (the Mac)', (tester) async {
    await pump(tester, supported: false);
    expect(card, findsNothing);
  });
}
