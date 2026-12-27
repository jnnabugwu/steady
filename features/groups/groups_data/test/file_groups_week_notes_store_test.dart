import 'dart:io';

import 'package:failures/failures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:groups_data/groups_data.dart';
import 'package:groups_domain/groups_domain.dart';

Matcher _holds(GroupsWeekNotes notes) =>
    isA<Ok<GroupsWeekNotes>>().having((r) => r.value, 'value', notes);

void main() {
  late Directory dir;
  late File file;
  FileGroupsWeekNotesStore open() =>
      FileGroupsWeekNotesStore.locatedBy(() async => file);

  setUp(() {
    dir = Directory.systemTemp.createTempSync('groups_week');
    file = File('${dir.path}/support/groups_week.json');
  });
  tearDown(() => dir.deleteSync(recursive: true));

  final day = DateTime(2026, 12, 24);
  final notes = GroupsWeekNotes(
    wavedOn: {'sam': day},
    wavedWith: {'sam': WaveLine.thankYou},
    noticed: {
      'alex': NoticedWave(
        day: DateTime(2026, 12, 23),
        noticedOn: day,
        opened: true,
      ),
    },
  );

  test('nothing kept is empty; what is kept is there after a '
      'relaunch', () async {
    expect(await open().read(), _holds(const GroupsWeekNotes()));
    expect(await open().update((_) => notes), _holds(notes));
    expect(await open().read(), _holds(notes));
    expect(File('${file.path}.tmp').existsSync(), isFalse);
    expect(await open().clear(), isA<Ok<Unit>>());
    expect(await open().clear(), isA<Ok<Unit>>());
    expect(await open().read(), _holds(const GroupsWeekNotes()));
  });

  test("what 1.4.0 kept is read, and the day they joined isn't kept any "
      'more', () async {
    file.parent.createSync();
    file.writeAsStringSync(
      '{"version":1,"joinedOn":{"crew":"2026-12-20"},'
      '"wavedOn":{"sam":"2026-12-24"},"noticed":{}}',
    );
    expect(await open().read(), _holds(GroupsWeekNotes(wavedOn: {'sam': day})));
    await open().update(
      (n) => n.copyWith(wavedOn: {...n.wavedOn, 'alex': day}),
    );
    expect(file.readAsStringSync(), isNot(contains('joinedOn')));
  });

  test("something picked that this version doesn't know is a plain "
      'wave', () async {
    file.parent.createSync();
    file.writeAsStringSync(
      '{"version":1,"wavedOn":{"sam":"2026-12-24"},'
      '"wavedWith":{"sam":"sticker.from-later"},"noticed":{}}',
    );
    expect(await open().read(), _holds(GroupsWeekNotes(wavedOn: {'sam': day})));
  });

  test('changes made at once both land', () async {
    final store = open();
    await Future.wait([
      for (final id in ['a', 'b', 'c'])
        store.update((n) => n.copyWith(wavedOn: {...n.wavedOn, id: day})),
    ]);
    expect((await store.read() as Ok<GroupsWeekNotes>).value.wavedOn.keys, [
      'a',
      'b',
      'c',
    ]);
  });

  test('anything else in the file is empty, and replaced', () async {
    file.parent.createSync();
    for (final contents in [
      '',
      '[]',
      '{"version":2}',
      '{"version":1}',
      '\u0000',
    ]) {
      file.writeAsStringSync(contents);
      expect(
        await open().read(),
        _holds(const GroupsWeekNotes()),
        reason: contents,
      );
    }
    await open().update((_) => notes);
    expect(await open().read(), _holds(notes));
  });

  test('a file that cannot be used is a storage failure', () async {
    file.parent.createSync();
    Directory(file.path).createSync();
    final failure = isA<Err<GroupsWeekNotes>>().having(
      (e) => e.failure,
      'failure',
      isA<GroupsStorageFailure>(),
    );
    expect(await open().read(), failure);
    expect(await open().update((_) => notes), failure);
  });
}
