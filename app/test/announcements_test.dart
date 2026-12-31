import 'dart:convert';
import 'dart:io';

import 'package:announcements_data/announcements_data.dart';
import 'package:announcements_presentation/announcements_presentation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:groups_data/groups_data.dart';
import 'package:groups_domain/groups_domain.dart' show GroupsConsent;
import 'package:health_sync_data/health_sync_data.dart';
import 'package:metrics_domain/metrics_domain.dart' show weekStartFor;
import 'package:onboarding_presentation/onboarding_presentation.dart';
import 'package:steady/announcements.dart';
import 'package:steady/providers.dart';

/// Who sees which announcement, through the real iOS bindings and files
/// (`onboarding.json`, `announcements.json`) in a temp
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

  /// The Keychain's `member` item: someone in Groups already, unless a test
  /// says otherwise, so the Groups announcement (#415) stays out of the way.
  const keychain = MethodChannel(KeychainGroupsCredentialsStore.channelName);
  String? member;
  var keychainFails = false;

  setUp(() {
    member = jsonEncode({
      'memberId': '11111111-2222-3333-4444-555555555555',
      'secret': 's' * 43,
    });
    keychainFails = false;
    messenger.setMockMethodCallHandler(keychain, (call) async {
      if (keychainFails) throw PlatformException(code: 'locked');
      return (call.arguments as Map)['account'] == 'member' ? member : null;
    });
  });

  tearDown(() => messenger.setMockMethodCallHandler(keychain, null));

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

  test('someone never in a group hears about Groups first', () async {
    member = null;
    final container = await ios();
    expect(await container.read(announcementCandidatesProvider.future), [
      groupsAnnouncement,
      foodLogAnnouncement,
    ]);
    // What starting or joining one refreshes (`_enteredAGroup`).
    member = jsonEncode({
      'memberId': '11111111-2222-3333-4444-555555555555',
      'secret': 's' * 43,
    });
    container.invalidate(announcementCandidatesProvider);
    expect(
      await container.read(announcementCandidatesProvider.future),
      isNot(contains(groupsAnnouncement)),
    );
  });

  test('someone in Groups who agreed to an earlier version is told first '
      'what changed, until they agree again', () async {
    final container = await ios();
    final consent = File('${support.path}/groups_consent.json')
      ..writeAsStringSync(
        jsonEncode({'version': GroupsConsent.currentVersion - 1}),
      );
    expect(await container.read(announcementCandidatesProvider.future), [
      groupsChangedAnnouncement,
      foodLogAnnouncement,
    ]);
    consent.writeAsStringSync(
      jsonEncode({'version': GroupsConsent.currentVersion}),
    );
    container.invalidate(announcementCandidatesProvider);
    expect(await container.read(announcementCandidatesProvider.future), [
      foodLogAnnouncement,
    ]);
  });

  test('an earlier agreement with no member left says nothing about '
      'it', () async {
    member = null;
    final container = await ios();
    File('${support.path}/groups_consent.json').writeAsStringSync(
      jsonEncode({'version': GroupsConsent.currentVersion - 1}),
    );
    expect(
      await container.read(announcementCandidatesProvider.future),
      isNot(contains(groupsChangedAnnouncement)),
    );
  });

  test("what changed opens the consent, and the id is this version's", () {
    expect(
      openAnnouncement(groupsChangedAnnouncement),
      AnnouncementDestination.groupsConsent,
    );
    // Changing the version means a new id and new words, here and in
    // GroupsConsent.changed.
    expect(
      (GroupsConsent.currentVersion, groupsChangedAnnouncement.id),
      (3, '2026-12-groups-shared'),
    );
  });

  test('Groups is left out when the Keychain cannot be read', () async {
    keychainFails = true;
    final container = await ios();
    expect(await container.read(announcementCandidatesProvider.future), [
      foodLogAnnouncement,
    ]);
  });

  test("Groups' button opens the Groups tab", () {
    expect(
      openAnnouncement(groupsAnnouncement),
      AnnouncementDestination.groups,
    );
  });

  test('iOS binds the device-only announcements.json', () async {
    final container = await ios();
    expect(
      container.read(announcementRepositoryProvider),
      isA<FileAnnouncementRepository>(),
    );
  });

  test('after onboarding, with no food logged: food logging', () async {
    final container = await ios();
    expect(await container.read(announcementCandidatesProvider.future), [
      foodLogAnnouncement,
    ]);
    expect(
      await container.read(currentAnnouncementProvider.future),
      foodLogAnnouncement,
    );
  });

  test('never to someone who already logged food in Steady', () async {
    final container = await ios(foodLogged: true);
    expect(
      await container.read(announcementCandidatesProvider.future),
      isEmpty,
    );
  });

  test('logging food takes it away in the same session', () async {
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
    healthFails = true;
    final container = await ios();
    expect(
      await container.read(announcementCandidatesProvider.future),
      isEmpty,
    );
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

  test("the promise's comes from Charles, with no button on Today", () {
    expect(promiseAnnouncement.signedBy, 'Charles');
    expect(promiseAnnouncement.actionLabel, isNull);
    expect(
      openAnnouncement(promiseAnnouncement),
      AnnouncementDestination.today,
    );
  });

  test('read again, every announcement has a way to what it is about', () {
    for (final announcement in [
      foodLogAnnouncement,
      groupsAnnouncement,
      groupsChangedAnnouncement,
      cozyPackAnnouncement,
      promiseAnnouncement,
    ]) {
      expect(announcementSheetAction(announcement), isNotNull);
      expect(openAnnouncement(announcement), isNotNull);
    }
  });
}
