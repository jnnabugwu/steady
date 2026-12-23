import 'dart:convert';
import 'dart:io';

import 'package:checkin_domain/checkin_domain.dart';
import 'package:failures/failures.dart';

/// The `promises.json` schema version written today.
const promisesSchemaVersion = 1;

/// A [PromiseRepository] in one small JSON file on this iPhone:
/// `{"version": 1, "promises": [{"week": "yyyy-MM-dd", "text": "..."}]}`.
///
/// **Device-only** (CLAUDE.md §7): a promise can read as health information,
/// so it's never SwiftData or CloudKit (App Store 5.1.3(ii)). It is in the
/// person's own iCloud Backup.
///
/// Missing or unreadable reads as no promises, and the next save replaces
/// the file. Calls run one at a time, and a write goes to `<file>.tmp` and
/// is renamed over the file.
class FilePromiseRepository implements PromiseRepository {
  /// Creates a store backed by [file]. Does no I/O until first use.
  FilePromiseRepository(File file) : this.locatedBy(() async => file);

  /// Creates a store whose file is found by [locate] on first use.
  FilePromiseRepository.locatedBy(Future<File> Function() locate)
    : _locate = locate;

  final Future<File> Function() _locate;
  File? _file;
  Future<void> _queue = Future<void>.value();

  @override
  ResultFuture<WeekPromise?> promiseFor(DateTime weekStart) =>
      _run((file) async {
        final text = (await _read(file))[_key(weekStart)];
        return Ok(
          text == null ? null : WeekPromise(weekStart: weekStart, text: text),
        );
      });

  @override
  ResultFuture<List<WeekPromise>> promises() => _run((file) async {
    final all = await _read(file);
    return Ok([
      // yyyy-MM-dd keys sort by date. One that isn't a date is left out.
      for (final key in all.keys.toList()..sort())
        if (DateTime.tryParse(key) case final week?)
          WeekPromise(
            weekStart: DateTime(week.year, week.month, week.day),
            text: all[key]!,
          ),
    ]);
  });

  @override
  ResultFuture<Unit> save(WeekPromise promise) => _run((file) async {
    final all = await _read(file);
    all[_key(promise.weekStart)] = promise.text;
    final tmp = File('${file.path}.tmp');
    await file.parent.create(recursive: true);
    await tmp.writeAsString(
      jsonEncode({
        'version': promisesSchemaVersion,
        'promises': [
          for (final MapEntry(:key, :value) in all.entries)
            {'week': key, 'text': value},
        ],
      }),
      flush: true,
    );
    await tmp.rename(file.path);
    return const Ok(unit);
  });

  Future<Map<String, String>> _read(File file) async {
    final List<int> bytes;
    try {
      bytes = await file.readAsBytes();
    } on PathNotFoundException {
      return {};
    }
    try {
      if (jsonDecode(utf8.decode(bytes)) case {
        'version': final int _,
        'promises': final List<Object?> list,
      }) {
        return {
          for (final entry in list)
            if (entry case {
              'week': final String week,
              'text': final String text,
            })
              week: text,
        };
      }
    } on FormatException {
      // Unreadable: no promises.
    }
    return {};
  }

  String _key(DateTime day) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${day.year}-${two(day.month)}-${two(day.day)}';
  }

  Future<Result<T>> _run<T>(Future<Result<T>> Function(File file) op) {
    final next = _queue.then((_) async {
      try {
        return await op(_file ??= await _locate());
      } on Object catch (e) {
        return Err<T>(
          PromiseStorageFailure('Could not use the promise file', cause: e),
        );
      }
    });
    _queue = next.then<void>((_) {}, onError: (Object _) {});
    return next;
  }
}
