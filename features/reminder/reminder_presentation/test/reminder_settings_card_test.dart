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

void main() {
  late FakeReminderScheduler scheduler;
  late InMemoryReminderSettingsRepository settings;
  late RecordingAnalytics analytics;

  setUp(() {
    scheduler = FakeReminderScheduler();
    settings = InMemoryReminderSettingsRepository();
    analytics = RecordingAnalytics();
  });

  Future<void> pump(WidgetTester tester, {bool supported = true}) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          reminderSupportAvailableProvider.overrideWithValue(supported),
          reminderSchedulerProvider.overrideWithValue(scheduler),
          reminderSettingsRepositoryProvider.overrideWithValue(settings),
          reminderCheckInRepositoryProvider.overrideWithValue(_NoCheckIns()),
          reminderClockProvider.overrideWithValue(
            () => DateTime(2026, 12, 2, 9),
          ),
          analyticsProvider.overrideWithValue(analytics),
        ],
        child: const ShadcnApp(
          theme: steadyTheme,
          home: Scaffold(
            child: SingleChildScrollView(child: CheckInReminderSettingsCard()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> toggle(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('checkInReminderSwitch')));
    await tester.pumpAndSettle();
  }

  testWidgets('renders nothing where the reminder is not available', (
    tester,
  ) async {
    await pump(tester, supported: false);
    expect(find.byKey(const Key('checkInReminderCard')), findsNothing);
  });

  testWidgets('starts off, says what it is, and asks for nothing', (
    tester,
  ) async {
    await pump(tester);
    expect(find.text('Check-in reminder'), findsOneWidget);
    expect(find.byKey(const Key('checkInReminderDescription')), findsOne);
    expect(find.byKey(const Key('checkInReminderTime')), findsNothing);
    expect(scheduler.permissionRequests, 0);
  });

  testWidgets('turning it on asks iOS, then schedules the week', (
    tester,
  ) async {
    await pump(tester);
    await toggle(tester);
    expect(scheduler.permissionRequests, 1);
    expect(settings.settings.enabled, isTrue);
    expect(scheduler.scheduled, hasLength(7));
    expect(find.byKey(const Key('checkInReminderTime')), findsOneWidget);
    expect(analytics.events, [
      AnalyticsEvent.checkInReminderAnswered(
        on: true,
        from: ReminderAnsweredFrom.settings,
      ),
    ]);
  });

  testWidgets('a no from iOS leaves it off and points to Settings', (
    tester,
  ) async {
    scheduler.answerOnRequest = ReminderPermission.denied;
    await pump(tester);
    await toggle(tester);
    expect(settings.settings.enabled, isFalse);
    expect(scheduler.scheduled, isEmpty);
    expect(analytics.events, [
      AnalyticsEvent.checkInReminderAnswered(
        on: false,
        from: ReminderAnsweredFrom.settings,
      ),
    ]);
    expect(find.byKey(const Key('checkInReminderDenied')), findsOneWidget);

    await tester.tap(find.byKey(const Key('checkInReminderOpenSettings')));
    await tester.pumpAndSettle();
    expect(scheduler.settingsOpened, 1);
  });

  testWidgets('turning it off cancels every reminder', (tester) async {
    settings.settings = const ReminderSettings(
      enabled: true,
      hour: 20,
      minute: 30,
    );
    scheduler
      ..permissionNow = ReminderPermission.allowed
      ..scheduled = [DateTime(2026, 12, 2, 20, 30)];
    await pump(tester);
    await toggle(tester);
    expect(settings.settings.enabled, isFalse);
    expect(scheduler.scheduled, isEmpty);
  });

  testWidgets('a failed save says so', (tester) async {
    scheduler.permissionNow = ReminderPermission.allowed;
    await pump(tester);
    settings.failWith = const ReminderStorageFailure('disk full');
    await toggle(tester);
    expect(find.byKey(const Key('checkInReminderError')), findsOneWidget);
  });
  group('the time', () {
    setUp(() {
      settings.settings = const ReminderSettings(
        enabled: true,
        hour: 20,
        minute: 30,
      );
      scheduler.permissionNow = ReminderPermission.allowed;
    });

    Future<void> openPicker(WidgetTester tester) async {
      await tester.tap(find.byKey(const Key('checkInReminderTime')));
      await tester.pumpAndSettle();
    }

    Finder hourField() => find
        .descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(EditableText),
        )
        .first;

    testWidgets('opens as a dialog, with AM/PM on a 12-hour phone', (
      tester,
    ) async {
      await pump(tester);
      await openPicker(tester);
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('Reminder time'), findsOneWidget);
      expect(find.text('PM'), findsOneWidget);
    });

    testWidgets('saves only on Save', (tester) async {
      await pump(tester);
      await openPicker(tester);
      await tester.enterText(hourField(), '9');
      await tester.pumpAndSettle();
      expect(settings.settings.hour, 20);

      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(settings.settings.hour, 21);
      expect(settings.settings.minute, 30);
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('Cancel keeps the time it had', (tester) async {
      await pump(tester);
      await openPicker(tester);
      await tester.enterText(hourField(), '9');
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(settings.settings.hour, 20);
      expect(find.byType(AlertDialog), findsNothing);
    });
  });
}
