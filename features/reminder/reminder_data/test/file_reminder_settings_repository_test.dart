import 'dart:convert';
import 'dart:io';

import 'package:failures/failures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reminder_data/reminder_data.dart';
import 'package:reminder_domain/reminder_domain.dart';

void main() {
  late Directory dir;
  late File file;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('reminder_test');
    file = File('${dir.path}/nested/reminder.json');
  });

  tearDown(() => dir.delete(recursive: true));

  test('a missing file reads as off, and nothing is written', () async {
    final repo = FileReminderSettingsRepository(file);
    expect(await repo.read(), isOkWith(ReminderSettings.initial));
    expect(file.existsSync(), isFalse);
  });

  test('saves, and reads back what it saved', () async {
    final repo = FileReminderSettingsRepository(file);
    const on = ReminderSettings(enabled: true, hour: 21, minute: 15);
    expect(await repo.save(on), isOkWith(on));
    expect(await FileReminderSettingsRepository(file).read(), isOkWith(on));
    expect(File('${file.path}.tmp').existsSync(), isFalse);
  });

  test('the day to ask about again is kept, by its date', () async {
    final asked = ReminderSettings(
      enabled: true,
      hour: 20,
      minute: 30,
      askAgainOn: DateTime(2026, 12, 2),
    );
    await FileReminderSettingsRepository(file).save(asked);
    expect(
      jsonDecode(await file.readAsString()),
      containsPair('askAgainOn', '2026-12-02'),
    );
    expect(await FileReminderSettingsRepository(file).read(), isOkWith(asked));
  });

  for (final day in ['"soon"', '"2026-02-30"', '7', 'null']) {
    test('a day to ask about again of $day reads as none', () async {
      await file.parent.create(recursive: true);
      await file.writeAsString(
        '{"version":1,"enabled":true,"hour":21,"minute":15,"askAgainOn":$day}',
      );
      expect(
        await FileReminderSettingsRepository(file).read(),
        isOkWith(const ReminderSettings(enabled: true, hour: 21, minute: 15)),
      );
    });
  }

  for (final (name, bytes) in [
    ('not JSON', 'nope'.codeUnits),
    ('not UTF-8', [0xff, 0xfe, 0x00]),
    ('a field missing', '{"version":1,"enabled":true,"hour":20}'.codeUnits),
    ('no version', '{"enabled":true,"hour":20,"minute":30}'.codeUnits),
    (
      'a version below 1',
      '{"version":0,"enabled":true,"hour":20,"minute":30}'.codeUnits,
    ),
    (
      'an hour out of range',
      '{"version":1,"enabled":true,"hour":24,"minute":0}'.codeUnits,
    ),
  ]) {
    test('$name reads as off', () async {
      await file.parent.create(recursive: true);
      await file.writeAsBytes(bytes);
      expect(
        await FileReminderSettingsRepository(file).read(),
        isOkWith(ReminderSettings.initial),
      );
    });
  }

  test('answered: no with no file, yes once anything is stored', () async {
    final repo = FileReminderSettingsRepository(file);
    expect(await repo.answered(), isOkWith(false));
    await repo.save(ReminderSettings.initial);
    expect(await repo.answered(), isOkWith(true));
  });

  test('a damaged file still counts as answered', () async {
    await file.parent.create(recursive: true);
    await file.writeAsString('nope');
    expect(
      await FileReminderSettingsRepository(file).answered(),
      isOkWith(true),
    );
  });

  test('a save replaces an unreadable file', () async {
    await file.parent.create(recursive: true);
    await file.writeAsString('nope');
    final repo = FileReminderSettingsRepository(file);
    const on = ReminderSettings(enabled: true, hour: 20, minute: 30);
    await repo.save(on);
    expect(await repo.read(), isOkWith(on));
  });

  test('a locate that throws is a storage failure', () async {
    final repo = FileReminderSettingsRepository.locatedBy(
      () async => throw StateError('no directory'),
    );
    expect(
      await repo.read(),
      isA<Err<ReminderSettings>>().having(
        (e) => e.failure,
        'failure',
        isA<ReminderStorageFailure>(),
      ),
    );
  });
}

Matcher isOkWith(Object? value) =>
    isA<Ok<Object?>>().having((ok) => ok.value, 'value', value);
