import 'dart:convert';
import 'dart:io';

import 'package:announcements_data/announcements_data.dart';
import 'package:announcements_presentation/announcements_presentation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onboarding_presentation/onboarding_presentation.dart';
import 'package:reminder_presentation/reminder_presentation.dart'
    show reminderSettingsChangedProvider;
import 'package:steady/announcements.dart';
import 'package:steady/providers.dart';

/// Who sees which announcement, through the real iOS bindings and files
/// (`onboarding.json`, `reminder.json`, `announcements.json`) in a temp
/// directory.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const pathProvider = MethodChannel('plugins.flutter.io/path_provider');

  late Directory support;

  setUp(() {
    support = Directory.systemTemp.createTempSync('steady_support');
    messenger.setMockMethodCallHandler(
      pathProvider,
      (call) async =>
          call.method == 'getApplicationSupportDirectory' ? support.path : null,
    );
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(pathProvider, null);
    support.deleteSync(recursive: true);
  });

  void reminder({required bool enabled}) =>
      File('${support.path}/reminder.json').writeAsStringSync(
        jsonEncode({
          'version': 1,
          'enabled': enabled,
          'hour': 20,
          'minute': 30,
        }),
      );

  Future<ProviderContainer> ios({bool onboarded = true}) async {
    final container = ProviderContainer.test(
      overrides: appProviderOverridesFor(isIOS: true),
    );
    if (onboarded) {
      await container.read(onboardingRepositoryProvider).markCompleted();
    }
    return container;
  }

  test('iOS binds the device-only announcements.json', () async {
    final container = await ios();
    expect(
      container.read(announcementRepositoryProvider),
      isA<FileAnnouncementRepository>(),
    );
  });

  test('the check-in reminder is announced while it is off', () async {
    final container = await ios();
    expect(await container.read(announcementCandidatesProvider.future), [
      checkInReminderAnnouncement,
    ]);
    expect(
      await container.read(currentAnnouncementProvider.future),
      checkInReminderAnnouncement,
    );
  });

  test('never to someone who already turned the reminder on', () async {
    reminder(enabled: true);
    final container = await ios();
    expect(
      await container.read(announcementCandidatesProvider.future),
      isEmpty,
    );
  });

  test('turning the reminder on takes it away in the same session', () async {
    final container = await ios();
    expect(
      await container.read(currentAnnouncementProvider.future),
      checkInReminderAnnouncement,
    );
    reminder(enabled: true);
    // What the Settings card's controller calls after a change.
    container.read(reminderSettingsChangedProvider)();
    expect(await container.read(currentAnnouncementProvider.future), isNull);
  });

  test('not before onboarding is done', () async {
    final container = await ios(onboarded: false);
    expect(
      await container.read(announcementCandidatesProvider.future),
      isEmpty,
    );
  });

  test('once seen, not again, even after a relaunch', () async {
    final container = await ios();
    await container.read(currentAnnouncementProvider.future);
    await container
        .read(currentAnnouncementProvider.notifier)
        .dismissAnnouncement();
    final relaunch = ProviderContainer.test(
      overrides: appProviderOverridesFor(isIOS: true),
    );
    expect(await relaunch.read(currentAnnouncementProvider.future), isNull);
  });

  test('the Mac (and the default list here) announces nothing', () async {
    for (final list in [
      appProviderOverridesFor(isIOS: false),
      appProviderOverrides,
    ]) {
      final mac = ProviderContainer.test(overrides: list);
      expect(await mac.read(currentAnnouncementProvider.future), isNull);
    }
  });

  test("the reminder's button goes to Settings", () {
    expect(
      openAnnouncement(checkInReminderAnnouncement),
      AnnouncementDestination.settings,
    );
  });
}
