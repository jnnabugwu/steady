import 'dart:convert';
import 'dart:io';

import 'package:failures/failures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:groups_data/groups_data.dart';
import 'package:groups_domain/groups_domain.dart';

void main() {
  late Directory dir;
  late File file;
  late FileWaveNotificationSettingsRepository store;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('waves');
    file = File('${dir.path}/support/wave_notifications.json');
    store = FileWaveNotificationSettingsRepository.locatedBy(() async => file);
  });
  tearDown(() => dir.deleteSync(recursive: true));

  Future<WaveNotificationSettings> read() async =>
      (await store.read() as Ok<WaveNotificationSettings>).value;

  test('on, with nothing sent, until told otherwise', () async {
    expect(await read(), const WaveNotificationSettings());
    expect(file.existsSync(), isFalse);
  });

  test('changes at the same time keep each other', () async {
    await Future.wait([store.setSentToken('a1b2c3'), store.setOn(on: false)]);
    expect(
      await read(),
      const WaveNotificationSettings(on: false, sentToken: 'a1b2c3'),
    );
    expect(jsonDecode(file.readAsStringSync()), {
      'version': 1,
      'on': false,
      'sentToken': 'a1b2c3',
    });
    await store.setSentToken(null);
    expect(await read(), const WaveNotificationSettings(on: false));
  });

  test('contents nobody can read are off, never on again', () async {
    file.parent.createSync();
    for (final contents in ['', 'no', '[]', '{"version":2,"on":true}', '{}']) {
      file.writeAsStringSync(contents);
      expect(await read(), const WaveNotificationSettings(on: false));
    }
    await store.setOn(on: true);
    expect(await read(), const WaveNotificationSettings());
  });

  test('a file-system error is a storage failure, without the token', () async {
    final broken = FileWaveNotificationSettingsRepository.locatedBy(
      () async => File('${dir.path}/file/under/a/file.json'),
    );
    File('${dir.path}/file').writeAsStringSync('');
    final failure = (await broken.setSentToken(
      'a1b2c3',
    ) as Err<WaveNotificationSettings>).failure;
    expect(failure, isA<GroupsStorageFailure>());
    expect('$failure ${failure.cause}', isNot(contains('a1b2c3')));
  });
}
