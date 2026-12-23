import 'dart:io';

import 'package:checkin_data/checkin_data.dart';
import 'package:checkin_domain/checkin_domain.dart';
import 'package:failures/failures.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory dir;
  late File file;
  final week = DateTime(2026, 12, 18);

  setUp(() {
    dir = Directory.systemTemp.createTempSync('promises');
    file = File('${dir.path}/promises.json');
  });
  tearDown(() => dir.deleteSync(recursive: true));

  Future<WeekPromise?> read(DateTime weekStart) async =>
      switch (await FilePromiseRepository(file).promiseFor(weekStart)) {
        Ok(:final value) => value,
        Err(:final failure) => throw failure,
      };

  test('no file reads as no promise', () async {
    expect(await read(week), isNull);
  });

  test('saves a promise, edits it and keeps other weeks', () async {
    final store = FilePromiseRepository(file);
    final last = DateTime(2026, 12, 11);
    await store.save(WeekPromise(weekStart: last, text: 'Water first'));
    await store.save(WeekPromise(weekStart: week, text: 'Walk'));
    await store.save(WeekPromise(weekStart: week, text: 'Walk after dinner'));
    expect((await read(week))?.text, 'Walk after dinner');
    expect((await read(last))?.text, 'Water first');
  });

  test('lists every promise, oldest first', () async {
    final store = FilePromiseRepository(file);
    final last = DateTime(2026, 12, 11);
    await store.save(WeekPromise(weekStart: week, text: 'Walk'));
    await store.save(WeekPromise(weekStart: last, text: 'Water first'));
    final all = await store.promises();
    expect((all as Ok<List<WeekPromise>>).value, [
      WeekPromise(weekStart: last, text: 'Water first'),
      WeekPromise(weekStart: week, text: 'Walk'),
    ]);
  });

  test('an unreadable file reads as none and is replaced', () async {
    file.writeAsStringSync('not json');
    expect(await read(week), isNull);
    await FilePromiseRepository(
      file,
    ).save(WeekPromise(weekStart: week, text: 'Walk'));
    expect((await read(week))?.text, 'Walk');
  });
}
