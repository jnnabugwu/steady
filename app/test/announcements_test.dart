import 'dart:convert';
import 'dart:io';

import 'package:announcements_data/announcements_data.dart';
import 'package:announcements_presentation/announcements_presentation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:health_sync_data/health_sync_data.dart';
import 'package:metrics_domain/metrics_domain.dart' show weekStartFor;
import 'package:onboarding_presentation/onboarding_presentation.dart';
import 'package:reminder_presentation/reminder_presentation.dart'
    show reminderSettingsChangedProvider;
import 'package:steady/announcements.dart';
import 'package:steady/providers.dart';

/// Who sees which announcement, through the real iOS bindings and files
/// (`onboarding.json`, `reminder.json`, `announcements.json`) in a temp
/// directory, and the real food log (`HealthFoodLogRepository` over the
/// `steady/healthkit` channel, its native side mocked).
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

  /// What Apple Health answers: whether Steady has saved any food there
  /// (`hasSteadyFoodEntries` on the real `steady/healthkit` channel), or
  /// that it couldn't be read.
  late bool foodInHealth;
  late bool healthFails;

  setUp(() {
    foodInHealth = false;
    healthFails = false;
    messenger.setMockMethodCallHandler(
      const MethodChannel(HealthKitChannel.name),
      (call) async => switch (call.method) {
        HealthKitChannel.hasSteadyFoodEntriesMethod when healthFails =>
          throw PlatformException(code: 'queryFailed'),
        HealthKitChannel.hasSteadyFoodEntriesMethod => foodInHealth,
        _ => null,
      },
    );
  });

  tearDown(
    () => messenger.setMockMethodCallHandler(
      const MethodChannel(HealthKitChannel.name),
      null,
    ),
  );

  /// A promise for this week, so the promise announcement (#400) stays out
  /// of the way of the others' tests.
  void promiseThisWeek() {
    final week = weekStartFor(DateTime.now());
    String two(int n) => n.toString().padLeft(2, '0');
    File('${support.path}/promises.json').writeAsStringSync(
      jsonEncode({
        'version': 1,
        'promises': [
          {
            'week': '${week.year}-${two(week.month)}-${two(week.day)}',
            'text': 'Walk',
          },
        ],
      }),
    );
  }

  setUp(promiseThisWeek);

  List<Override> iosOverrides() => appProviderOverridesFor(isIOS: true);

  Future<ProviderContainer> ios({
    bool onboarded = true,
    bool foodLogged = false,
  }) async {
    final container = ProviderContainer.test(overrides: iosOverrides());
    if (onboarded) {
      await container.read(onboardingRepositoryProvider).markCompleted();
    }
    foodInHealth = foodLogged;
    return container;
  }

  test('with no promise this week, the promise comes first', () async {
    File('${support.path}/promises.json').deleteSync();
    final container = await ios();
    expect(
      await container.read(currentAnnouncementProvider.future),
      promiseAnnouncement,
    );
  });

  test('iOS binds the device-only announcements.json', () async {
    final container = await ios();
    expect(
      container.read(announcementRepositoryProvider),
      isA<FileAnnouncementRepository>(),
    );
  });

  test('after onboarding, with no food logged and the reminder off: food '
      'logging first (newest), then the reminder', () async {
    final container = await ios();
    expect(await container.read(announcementCandidatesProvider.future), [
      foodLogAnnouncement,
      checkInReminderAnnouncement,
    ]);
    expect(
      await container.read(currentAnnouncementProvider.future),
      foodLogAnnouncement,
    );
  });

  test('never to someone who already logged food in Steady', () async {
    reminder(enabled: true);
    final container = await ios(foodLogged: true);
    expect(
      await container.read(announcementCandidatesProvider.future),
      isEmpty,
    );
  });

  test('logging food takes it away in the same session', () async {
    reminder(enabled: true);
    final container = await ios();
    expect(
      await container.read(currentAnnouncementProvider.future),
      foodLogAnnouncement,
    );
    foodInHealth = true;
    // What a save in Log food refreshes (`_refreshFoodReaders`).
    container.invalidate(announcementCandidatesProvider);
    expect(await container.read(currentAnnouncementProvider.future), isNull);
  });

  test('food logging is left out when Health cannot be read', () async {
    reminder(enabled: true);
    healthFails = true;
    final container = await ios();
    expect(
      await container.read(announcementCandidatesProvider.future),
      isEmpty,
    );
  });

  test('the check-in reminder is announced while it is off', () async {
    final container = await ios(foodLogged: true);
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
    final container = await ios(foodLogged: true);
    expect(
      await container.read(announcementCandidatesProvider.future),
      isEmpty,
    );
  });

  test('turning the reminder on takes it away in the same session', () async {
    final container = await ios(foodLogged: true);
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
    reminder(enabled: true);
    final container = await ios();
    expect(
      await container.read(currentAnnouncementProvider.future),
      foodLogAnnouncement,
    );
    await container
        .read(currentAnnouncementProvider.notifier)
        .dismissAnnouncement();
    final relaunch = ProviderContainer.test(overrides: iosOverrides());
    expect(await relaunch.read(currentAnnouncementProvider.future), isNull);
  });

  test('one at a time: seeing food logging brings the reminder next', () async {
    final container = await ios();
    await container.read(currentAnnouncementProvider.future);
    final opened = await container
        .read(currentAnnouncementProvider.notifier)
        .openAnnouncement();
    expect(opened, foodLogAnnouncement);
    final relaunch = ProviderContainer.test(overrides: iosOverrides());
    expect(
      await relaunch.read(currentAnnouncementProvider.future),
      checkInReminderAnnouncement,
    );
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

  test("food logging's button opens the + sheet", () {
    expect(
      openAnnouncement(foodLogAnnouncement),
      AnnouncementDestination.addSheet,
    );
  });

  test("the reminder's button goes to Settings", () {
    expect(
      openAnnouncement(checkInReminderAnnouncement),
      AnnouncementDestination.settings,
    );
  });
}
