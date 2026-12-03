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
import 'package:steady/main.dart';
import 'package:steady/providers.dart';

/// Settings → Check-in reminder with its time picker open, in the real app,
/// for a screenshot of where the picker opens relative to the tab bar.
/// Onboarding is marked done and the reminder turned on (17:30) first, in
/// this install's own files.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const holdFor = Duration(seconds: 4);

  Future<void> shot(WidgetTester tester, String name) async {
    print('SHOT:$name');
    await tester.pump(holdFor);
  }

  testWidgets('the reminder time picker, open', (tester) async {
    await FileOnboardingRepository.locatedBy(onboardingFile).markCompleted();
    await FileReminderSettingsRepository.locatedBy(reminderFile)
        .save(const ReminderSettings(enabled: true, hour: 17, minute: 30));

    await tester.pumpWidget(
      ProviderScope(overrides: appProviderOverrides, child: const SteadyApp()),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Settings').last);
    await tester.pumpAndSettle();
    final time = find.byKey(const Key('checkInReminderTime'));
    expect(time, findsOneWidget);
    await shot(tester, 'settings');

    await tester.tap(time);
    await tester.pumpAndSettle();
    await shot(tester, 'picker');
  }, skip: !Platform.isIOS);
}
