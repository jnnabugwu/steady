import 'dart:convert';
import 'dart:io';

import 'package:checkin_domain/checkin_domain.dart';
import 'package:checkin_presentation/checkin_presentation.dart';
import 'package:failures/failures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderException;
import 'package:flutter_test/flutter_test.dart';
import 'package:reminder_data/reminder_data.dart';
import 'package:reminder_presentation/reminder_presentation.dart';
import 'package:steady/check_in_reminders.dart';
import 'package:steady/providers.dart';

/// The check-in reminder's wiring (#211), built from the real iOS override
/// list: the real channel scheduler and the real `reminder.json` store, in
/// a temp directory.
///
/// The native side here is a fake of `CheckInReminderChannel.swift`: it
/// encodes our reading of it, not iOS. A lock-screen answer from a
/// background launch still needs a check on a physical iPhone.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const pathProvider = MethodChannel('plugins.flutter.io/path_provider');
  const reminderChannel = MethodChannel(checkInReminderChannelName);

  // Wednesday 2026-12-02, 9 AM.
  final now = DateTime(2026, 12, 2, 9);
  final today = DateTime(2026, 12, 2);

  late Directory support;
  late List<Map<Object?, Object?>> scheduled;
  late int scheduleCalls;
  late List<Map<String, Object?>> pending;

  setUp(() {
    support = Directory.systemTemp.createTempSync('steady_support');
    File('${support.path}/reminder.json').writeAsStringSync(
      jsonEncode({'version': 1, 'enabled': true, 'hour': 20, 'minute': 30}),
    );
    scheduled = [];
    scheduleCalls = 0;
    pending = [];
    messenger
      ..setMockMethodCallHandler(
        pathProvider,
        (call) async => call.method == 'getApplicationSupportDirectory'
            ? support.path
            : null,
      )
      ..setMockMethodCallHandler(reminderChannel, (call) async {
        final arguments = call.arguments as Map<Object?, Object?>?;
        switch (call.method) {
          case 'permission':
          case 'requestPermission':
            return 'allowed';
          case 'schedule':
            scheduleCalls++;
            scheduled = [
              for (final r in arguments!['reminders']! as List<Object?>)
                r! as Map<Object?, Object?>,
            ];
            return null;
          case 'pendingAnswers':
            return pending;
          case 'clearAnswers':
            final cleared = {
              for (final a in arguments!['answers']! as List<Object?>)
                if (a case {'date': final d, 'answeredAt': final t}) '$d@$t',
            };
            pending.removeWhere(
              (p) => cleared.contains('${p['date']}@${p['answeredAt']}'),
            );
            return null;
        }
        return null;
      });
  });

  tearDown(() {
    messenger
      ..setMockMethodCallHandler(pathProvider, null)
      ..setMockMethodCallHandler(reminderChannel, null);
    support.deleteSync(recursive: true);
  });

  ProviderContainer ios() => ProviderContainer.test(
    overrides: [
      ...appProviderOverridesFor(isIOS: true),
      reminderClockProvider.overrideWithValue(() => now),
    ],
  );

  /// Waits (real time, up to 5 s) for a sync started without waiting to
  /// reach [done]. The sync reads real files, so microtasks aren't enough.
  Future<void> until(bool Function() done) async {
    for (var i = 0; i < 500 && !done(); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
  }

  test('iOS binds the channel and the device-only reminder.json', () {
    final container = ios();
    expect(container.read(reminderSupportAvailableProvider), isTrue);
    expect(
      container.read(reminderSchedulerProvider),
      isA<MethodChannelReminderScheduler>(),
    );
    expect(
      container.read(reminderSettingsRepositoryProvider),
      isA<FileReminderSettingsRepository>(),
    );
    expect(
      container.read(checkInRepositoryProvider),
      isA<RemindingCheckInRepository>(),
    );
  });

  test('the Mac (and the default list here) binds no reminder', () {
    for (final list in [
      appProviderOverridesFor(isIOS: false),
      appProviderOverrides,
    ]) {
      final mac = ProviderContainer.test(overrides: list);
      expect(mac.read(reminderSupportAvailableProvider), isFalse);
      expect(
        () => mac.read(reminderSchedulerProvider),
        throwsA(isA<ProviderException>()),
      );
      expect(
        mac.read(checkInRepositoryProvider),
        isNot(isA<RemindingCheckInRepository>()),
      );
    }
  });

  test("a check-in made in the app cancels tonight's reminder", () async {
    final container = ios();
    await container
        .read(checkInRepositoryProvider)
        .logCheckIn(today, CheckInStatus.partial);
    await until(() => scheduleCalls > 0);
    expect(scheduleCalls, 1);
    expect(scheduled.map((r) => r['date']), isNot(contains('2026-12-02')));
    expect(scheduled, hasLength(6));
  });

  test('answers given on the notification over several days land in the '
      'shared store, so the check-in screens see them', () async {
    final container = ios();
    pending.addAll([
      {'date': '2026-11-29', 'status': 'logged', 'answeredAt': 1000},
      {'date': '2026-11-30', 'status': 'skipped', 'answeredAt': 2000},
    ]);
    final result = await container
        .read(reminderSyncProvider.notifier)
        .syncCheckInReminders();
    expect(result.savedDays, hasLength(2));
    expect(pending, isEmpty);

    final checkIns = container.read(checkInRepositoryProvider);
    Future<CheckInStatus?> statusOn(DateTime day) async =>
        (await checkIns.getStatus(day) as Ok<CheckInStatus?>).value;
    expect(await statusOn(DateTime(2026, 11, 29)), CheckInStatus.logged);
    expect(await statusOn(DateTime(2026, 11, 30)), CheckInStatus.skipped);

    // Saving them didn't start a second sync through the app's repository.
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(scheduleCalls, 1);
  });
}
