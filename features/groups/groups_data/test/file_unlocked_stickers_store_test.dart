import 'dart:io';

import 'package:failures/failures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:groups_data/groups_data.dart';
import 'package:groups_domain/groups_domain.dart';

Matcher _holds(UnlockedStickers stickers) =>
    isA<Ok<UnlockedStickers>>().having((r) => r.value, 'value', stickers);

void main() {
  late Directory dir;
  late File file;
  FileUnlockedStickersStore open() =>
      FileUnlockedStickersStore.locatedBy(() async => file);

  setUp(() {
    dir = Directory.systemTemp.createTempSync('stickers');
    file = File('${dir.path}/support/stickers.json');
  });
  tearDown(() => dir.deleteSync(recursive: true));

  const some = UnlockedStickers(
    unlocked: [WaveSticker.hiThere, WaveSticker.fullCairn],
    toShow: [WaveSticker.fullCairn],
  );

  test('nothing kept is none; what is kept is there after a relaunch, until '
      "it's cleared", () async {
    expect(await open().read(), _holds(const UnlockedStickers()));
    expect(await open().update((_) => some), _holds(some));
    expect(await open().read(), _holds(some));
    expect(
      file.readAsStringSync(),
      '{"version":1,"unlocked":["sticker.hi-there","sticker.full-cairn"],'
      '"toShow":["sticker.full-cairn"]}',
    );
    expect(await open().clear(), isA<Ok<Unit>>());
    expect(await open().clear(), isA<Ok<Unit>>());
    expect(await open().read(), _holds(const UnlockedStickers()));
  });

  test('anything else in the file is none, and what this version does not '
      'know is left out', () async {
    file.parent.createSync();
    for (final contents in ['', '[]', '{"version":2}', '\u0000']) {
      file.writeAsStringSync(contents);
      expect(await open().read(), _holds(const UnlockedStickers()));
    }
    file.writeAsStringSync(
      '{"version":1,"unlocked":["sticker.from-later","sticker.hi-there",3],'
      '"toShow":["line.thank-you"]}',
    );
    expect(
      await open().read(),
      _holds(const UnlockedStickers(unlocked: [WaveSticker.hiThere])),
    );
  });

  test('a file that cannot be used is a storage failure', () async {
    file.parent.createSync();
    Directory(file.path).createSync();
    final failure = isA<Err<UnlockedStickers>>().having(
      (e) => e.failure,
      'failure',
      isA<GroupsStorageFailure>(),
    );
    expect(await open().read(), failure);
    expect(await open().update((_) => some), failure);
  });

  test('the day they first used Groups, or none when it is not said', () {
    MyGroups? read(Object? since) => myGroupsFromJson({
      'groupLimit': 3,
      'groups': <Object?>[],
      'memberSince': ?since,
    }, memberId: 'me');
    expect(read('2026-12-24')!.memberSince, DateTime(2026, 12, 24));
    expect(read(null)!.memberSince, isNull);
    expect(read('soon')!.memberSince, isNull);
  });
}
