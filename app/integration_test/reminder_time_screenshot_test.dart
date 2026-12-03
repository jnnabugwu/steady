// WARNING, on a physical iPhone: pass `--no-uninstall`. `flutter test`
// uninstalls the app after the run by default, which deletes everything
// Steady keeps only on the phone (craving check-ins, coach history,
// onboarding answers, the coach consent, the reminder setting). A simulator
// is safe either way.

// A device check, not a unit test: run on a simulator with
// `flutter test integration_test/reminder_time_screenshot_test.dart -d <id>`
// and take a screenshot (`xcrun simctl io <id> screenshot`) at each
// `SHOT:` line. Each state is held for `holdFor`.
// ignore_for_file: avoid_print

import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:onboarding_data/onboarding_data.dart';
import 'package:reminder_data/reminder_data.dart';
import 'package:reminder_domain/reminder_domain.dart';
import 'package:reminder_presentation/reminder_presentation.dart';
import 'package:steady/main.dart';
import 'package:steady/providers.dart';

/// Settings → Check-in reminder with its time picker open, in the real app,
/// for a screenshot of where the picker opens relative to the tab bar.
/// Onboarding is marked done and the reminder turned on (17:30) first, in
/// this install's own files. Both files are put back as they were afterwards,
/// and the week's notifications rescheduled from them, so running this on a
/// phone that has Steady leaves its onboarding, reminder and schedule as
/// they were.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const holdFor = Duration(seconds: 4);

  Future<void> shot(WidgetTester tester, String name) async {
    print('SHOT:$name');
    await tester.pump(holdFor);
  }

  testWidgets('the reminder time picker, open', (tester) async {
    final restoreOnboarding = await _snapshot(await onboardingFile());
    final restoreReminder = await _snapshot(await reminderFile());
    ProviderContainer? container;
    try {
      await FileOnboardingRepository.locatedBy(onboardingFile).markCompleted();
      await FileReminderSettingsRepository.locatedBy(reminderFile)
          .save(const ReminderSettings(enabled: true, hour: 17, minute: 30));

      await tester.pumpWidget(
        ProviderScope(
          overrides: appProviderOverrides,
          child: const SteadyApp(),
        ),
      );
      await tester.pumpAndSettle();
      container = ProviderScope.containerOf(
        tester.element(find.byType(SteadyApp)),
      );

      await tester.tap(find.text('Settings').last);
      await tester.pumpAndSettle();
      final time = find.byKey(const Key('checkInReminderTime'));
      expect(time, findsOneWidget);
      await shot(tester, 'settings');

      await tester.tap(time);
      await tester.pumpAndSettle();
      await shot(tester, 'picker');
    } finally {
      await restoreOnboarding();
      await restoreReminder();
      // Launch scheduled a week of 17:30 reminders; reschedule from the
      // restored settings (none, if the reminder was off or never set).
      await container
          ?.read(reminderSyncProvider.notifier)
          .syncCheckInReminders();
    }
  }, skip: !Platform.isIOS);
}

/// Reads [file] now and returns what puts it back: the same bytes, or no
/// file if there was none.
Future<Future<void> Function()> _snapshot(File file) async {
  final before = file.existsSync() ? await file.readAsBytes() : null;
  return () async {
    if (before != null) {
      await file.writeAsBytes(before, flush: true);
    } else if (file.existsSync()) {
      await file.delete();
    }
  };
}
