import 'dart:convert';
import 'dart:io';

import 'package:failures/failures.dart';
import 'package:groups_data/src/groups_week_wire.dart';
import 'package:groups_data/src/groups_wire.dart';
import 'package:groups_domain/groups_domain.dart';

/// [GroupsWeekNotesStore] in one small JSON file on this iPhone,
/// `groups_week.json`:
///
/// ```json
/// {"version": 1, "wavedOn": {"<member>": "2026-12-24"},
///  "wavedWith": {"<member>": "line.thank-you"},
///  "noticed": {"<member>": {"day", "noticedOn", "opened"}}}
/// ```
///
/// `wavedWith` (#470) is absent in a file from before it.
///
/// 1.4.0 also kept `joinedOn`, which is ignored and goes with the next write.
///
/// Random IDs, days and what was picked only: **no name and no stone is ever written.**
/// Device-only like `groups_consent.json` (CLAUDE.md §7), never synced, in
/// the person's own iOS device backup.
///
/// - **Serialized.** Operations run one at a time in call order.
/// - **Missing or unreadable is empty**, and the next write replaces it.
/// - **Atomic writes**, through `<file>.tmp`.
/// - **File-system errors** are `Err(GroupsStorageFailure)`.
class FileGroupsWeekNotesStore implements GroupsWeekNotesStore {
  /// Creates a store whose file is found by [locate] on first use.
  FileGroupsWeekNotesStore.locatedBy(Future<File> Function() locate)
    : _locate = locate;

  final Future<File> Function() _locate;
  Future<void> _queue = Future<void>.value();

  @override
  ResultFuture<GroupsWeekNotes> read() => _run(_read);

  @override
  ResultFuture<GroupsWeekNotes> update(
    GroupsWeekNotes Function(GroupsWeekNotes notes) change,
  ) => _run((file) async {
    final before = await _read(file);
    final after = change(before);
    if (after == before) return after;
    final tmp = File('${file.path}.tmp');
    await file.parent.create(recursive: true);
    await tmp.writeAsString(jsonEncode(_encode(after)), flush: true);
    await tmp.rename(file.path);
    return after;
  });

  @override
  ResultFuture<Unit> clear() => _run((file) async {
    for (final f in [File('${file.path}.tmp'), file]) {
      try {
        await f.delete();
      } on PathNotFoundException {
        // Already absent.
      }
    }
    return unit;
  });

  Future<Result<T>> _run<T>(Future<T> Function(File file) op) {
    final next = _queue.then<Result<T>>((_) async {
      try {
        return Ok(await op(await _locate()));
      } on Object catch (error) {
        return Err(
          GroupsStorageFailure(
            "Couldn't use the groups week file",
            cause: error,
          ),
        );
      }
    });
    _queue = next.then<void>((_) {});
    return next;
  }

  static Future<GroupsWeekNotes> _read(File file) async {
    final List<int> bytes;
    try {
      bytes = await file.readAsBytes();
    } on PathNotFoundException {
      return const GroupsWeekNotes();
    }
    try {
      if (jsonDecode(utf8.decode(bytes))
          case {
                'version': 1,
                'wavedOn': final Map<String, Object?> wavedOn,
                'noticed': final Map<String, Object?> noticed,
              } &&
              final json) {
        return GroupsWeekNotes(
          wavedOn: _days(wavedOn),
          wavedWith: switch (json['wavedWith']) {
            final Map<String, Object?> extras => {
              for (final MapEntry(:key, :value) in extras.entries)
                key: ?WaveExtra.fromId(value),
            },
            _ => const {},
          },
          noticed: {
            for (final MapEntry(:key, :value) in noticed.entries)
              if (value case {
                'day': final day,
                'noticedOn': final noticedOn,
                'opened': final bool opened,
              })
                if ((groupDayFromWire(day), groupDayFromWire(noticedOn)) case (
                  final day?,
                  final noticedOn?,
                ))
                  key: NoticedWave(
                    day: day,
                    noticedOn: noticedOn,
                    opened: opened,
                  ),
          },
        );
      }
    } on FormatException {
      // Not ours: empty.
    }
    return const GroupsWeekNotes();
  }

  static Map<String, DateTime> _days(Map<String, Object?> json) => {
    for (final MapEntry(:key, :value) in json.entries)
      key: ?groupDayFromWire(value),
  };

  static Map<String, Object?> _encode(GroupsWeekNotes notes) => {
    'version': 1,
    'wavedOn': notes.wavedOn.map((k, v) => MapEntry(k, groupsDay(v))),
    'wavedWith': notes.wavedWith.map((k, v) => MapEntry(k, v.id)),
    'noticed': notes.noticed.map(
      (k, v) => MapEntry(k, {
        'day': groupsDay(v.day),
        'noticedOn': groupsDay(v.noticedOn),
        'opened': v.opened,
      }),
    ),
  };
}
