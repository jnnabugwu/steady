import 'dart:io';

import 'package:announcements_data/announcements_data.dart';
import 'package:announcements_domain/announcements_domain.dart';
import 'package:failures/failures.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory dir;
  late File file;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('announcements_test');
    file = File('${dir.path}/nested/announcements.json');
  });

  tearDown(() => dir.delete(recursive: true));

  Future<Set<String>> seenIn(FileAnnouncementRepository repo) async =>
      (await repo.seen() as Ok<Set<String>>).value;

  test('nothing seen before the first, and nothing written', () async {
    expect(await seenIn(FileAnnouncementRepository(file)), isEmpty);
    expect(file.existsSync(), isFalse);
  });

  test('remembers what was seen, across instances', () async {
    final repo = FileAnnouncementRepository(file);
    await repo.markSeen('a');
    await repo.markSeen('b');
    await repo.markSeen('a');
    expect(await seenIn(FileAnnouncementRepository(file)), {'a', 'b'});
    expect(File('${file.path}.tmp').existsSync(), isFalse);
  });

  test(
    'an unreadable file reads as nothing seen, and a write replaces it',
    () async {
      await file.parent.create(recursive: true);
      await file.writeAsString('nope');
      final repo = FileAnnouncementRepository(file);
      expect(await seenIn(repo), isEmpty);
      await repo.markSeen('a');
      expect(await seenIn(repo), {'a'});
    },
  );

  test('a locate that throws is a storage failure', () async {
    final repo = FileAnnouncementRepository.locatedBy(
      () async => throw StateError('no directory'),
    );
    expect(
      await repo.seen(),
      isA<Err<Set<String>>>().having(
        (e) => e.failure,
        'failure',
        isA<AnnouncementStorageFailure>(),
      ),
    );
  });
}
