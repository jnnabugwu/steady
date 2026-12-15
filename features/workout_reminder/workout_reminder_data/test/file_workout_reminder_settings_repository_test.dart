import 'dart:io';

import 'package:failures/failures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workout_reminder_data/workout_reminder_data.dart';
import 'package:workout_reminder_domain/workout_reminder_domain.dart';

void main() {
  late Directory dir;
  late File file;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('workout_reminder_test');
    file = File('${dir.path}/nested/workout_reminders.json');
  });

  tearDown(() => dir.delete(recursive: true));

  test('a missing file reads as both off, and nothing is written', () async {
    final repo = FileWorkoutReminderSettingsRepository(file);
    expect(await repo.read(), isOkWith(WorkoutReminderSettings.initial));
    expect(file.existsSync(), isFalse);
  });

  test('saves, and reads back what it saved', () async {
    final repo = FileWorkoutReminderSettingsRepository(file);
    const on = WorkoutReminderSettings(
      morningEnabled: true,
      morningHour: 7,
      morningMinute: 15,
      eveningEnabled: false,
      eveningHour: 20,
      eveningMinute: 0,
    );
    expect(await repo.save(on), isOkWith(on));
    expect(
      await FileWorkoutReminderSettingsRepository(file).read(),
      isOkWith(on),
    );
    expect(File('${file.path}.tmp').existsSync(), isFalse);
  });

  const good = '{"enabled":true,"hour":8,"minute":0}';
  for (final (name, bytes) in [
    ('not JSON', 'nope'.codeUnits),
    ('not UTF-8', [0xff, 0xfe, 0x00]),
    ('no evening', '{"version":1,"morning":$good}'.codeUnits),
    ('no version', '{"morning":$good,"evening":$good}'.codeUnits),
    (
      'a version below 1',
      '{"version":0,"morning":$good,"evening":$good}'.codeUnits,
    ),
    (
      'an hour out of range',
      '{"version":1,"morning":$good,'
              '"evening":{"enabled":true,"hour":24,"minute":0}}'
          .codeUnits,
    ),
    (
      'a field missing',
      '{"version":1,"morning":{"enabled":true,"hour":8},"evening":$good}'
          .codeUnits,
    ),
  ]) {
    test('$name reads as off', () async {
      await file.parent.create(recursive: true);
      await file.writeAsBytes(bytes);
      expect(
        await FileWorkoutReminderSettingsRepository(file).read(),
        isOkWith(WorkoutReminderSettings.initial),
      );
    });
  }

  test('a newer version with the same fields still reads', () async {
    await file.parent.create(recursive: true);
    await file.writeAsString(
      '{"version":2,"morning":$good,"evening":$good,"extra":1}',
    );
    final read = await FileWorkoutReminderSettingsRepository(file).read();
    expect((read as Ok<WorkoutReminderSettings>).value.morningEnabled, isTrue);
  });

  test('a file that cannot be written is a storage failure', () async {
    await file.parent.create(recursive: true);
    // A directory where the file should be.
    await Directory(file.path).create();
    final result = await FileWorkoutReminderSettingsRepository(file)
        .save(WorkoutReminderSettings.initial);
    expect(result, isA<Err<WorkoutReminderSettings>>());
    expect(
      (result as Err<WorkoutReminderSettings>).failure,
      isA<WorkoutReminderStorageFailure>(),
    );
  });

  test('writes are serialized: the last one wins', () async {
    final repo = FileWorkoutReminderSettingsRepository(file);
    const a = WorkoutReminderSettings.initial;
    final b = a.copyWith(morningEnabled: true);
    final c = a.copyWith(eveningEnabled: true);
    await Future.wait([repo.save(b), repo.save(c)]);
    expect(await repo.read(), isOkWith(c));
  });
}

Matcher isOkWith(Object? value) =>
    isA<Ok<Object?>>().having((ok) => ok.value, 'value', value);
