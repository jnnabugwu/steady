import 'dart:convert';
import 'dart:io';

import 'package:failures/failures.dart';
import 'package:groups_domain/groups_domain.dart';

/// [UnlockedStickersStore] in one small JSON file on this iPhone,
/// `stickers.json`:
///
/// ```json
/// {"version": 1, "unlocked": ["sticker.hi-there"], "toShow": []}
/// ```
///
/// Device-only like `groups_week.json` (CLAUDE.md §7), never synced, in the
/// person's own iOS device backup. Apart from it because these outlast
/// leaving a group.
///
/// - **Serialized.** Operations run one at a time in call order.
/// - **Missing or unreadable is none**, and the next write replaces it.
/// - **Atomic writes**, through `<file>.tmp`.
/// - **File-system errors** are `Err(GroupsStorageFailure)`.
class FileUnlockedStickersStore implements UnlockedStickersStore {
  /// Creates a store whose file is found by [locate] on first use.
  FileUnlockedStickersStore.locatedBy(Future<File> Function() locate)
    : _locate = locate;

  final Future<File> Function() _locate;
  Future<void> _queue = Future<void>.value();

  @override
  ResultFuture<UnlockedStickers> read() => _run(_read);

  @override
  ResultFuture<UnlockedStickers> update(
    UnlockedStickers Function(UnlockedStickers kept) change,
  ) => _run((file) async {
    final before = await _read(file);
    final after = change(before);
    if (after == before) return after;
    final tmp = File('${file.path}.tmp');
    await file.parent.create(recursive: true);
    await tmp.writeAsString(
      jsonEncode({
        'version': 1,
        'unlocked': [for (final sticker in after.unlocked) sticker.id],
        'toShow': [for (final sticker in after.toShow) sticker.id],
      }),
      flush: true,
    );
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
          GroupsStorageFailure("Couldn't use the stickers file", cause: error),
        );
      }
    });
    _queue = next.then<void>((_) {});
    return next;
  }

  static Future<UnlockedStickers> _read(File file) async {
    final List<int> bytes;
    try {
      bytes = await file.readAsBytes();
    } on PathNotFoundException {
      return const UnlockedStickers();
    }
    try {
      if (jsonDecode(utf8.decode(bytes)) case {
        'version': 1,
        'unlocked': final List<Object?> unlocked,
        'toShow': final List<Object?> toShow,
      }) {
        return UnlockedStickers(
          unlocked: _stickers(unlocked),
          toShow: _stickers(toShow),
        );
      }
    } on FormatException {
      // Not ours: none.
    }
    return const UnlockedStickers();
  }

  static List<WaveSticker> _stickers(List<Object?> ids) =>
      ids.map(WaveExtra.fromId).whereType<WaveSticker>().toList();
}
