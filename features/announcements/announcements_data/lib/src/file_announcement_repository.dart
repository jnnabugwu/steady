import 'dart:convert';
import 'dart:io';

import 'package:announcements_domain/announcements_domain.dart';
import 'package:failures/failures.dart';

/// An [AnnouncementRepository] in one small JSON file on this device,
/// `announcements.json`: `{"version": 1, "seen": [id, ...]}`.
///
/// **Device-only** (CLAUDE.md §7), next to `onboarding.json`: never
/// SwiftData or CloudKit.
///
/// - **Missing reads as nothing seen.**
/// - **Unreadable reads as nothing seen too**, and the next write replaces
///   it. The worst case is an announcement shown once more.
/// - **Serialized and atomic**, like `FileOnboardingRepository`.
/// - **File-system errors** are `Err(AnnouncementStorageFailure)`.
class FileAnnouncementRepository implements AnnouncementRepository {
  /// Creates a store backed by [file]. Does no I/O until first use.
  FileAnnouncementRepository(File file) : this.locatedBy(() async => file);

  /// Creates a store whose file is found by [locate] on first use.
  FileAnnouncementRepository.locatedBy(Future<File> Function() locate)
    : _locate = locate;

  final Future<File> Function() _locate;
  File? _file;
  Future<void> _queue = Future<void>.value();

  @override
  ResultFuture<Set<String>> seen() => _run(_read);

  @override
  ResultFuture<Unit> markSeen(String id) => _run((file) async {
    final Set<String> current;
    switch (await _read(file)) {
      case Ok(:final value):
        current = value;
      case Err(:final failure):
        return Err(failure);
    }
    if (current.contains(id)) return const Ok(unit);
    final tmp = File('${file.path}.tmp');
    try {
      await file.parent.create(recursive: true);
      await tmp.writeAsString(
        jsonEncode({
          'version': 1,
          'seen': [...current, id],
        }),
        flush: true,
      );
      await tmp.rename(file.path);
      return const Ok(unit);
    } on FileSystemException catch (e) {
      return Err(
        AnnouncementStorageFailure(
          'Could not write the announcements file ${file.path}',
          cause: e,
        ),
      );
    }
  });

  Future<Result<Set<String>>> _read(File file) async {
    final List<int> bytes;
    try {
      bytes = await file.readAsBytes();
    } on PathNotFoundException {
      return const Ok(<String>{});
    } on FileSystemException catch (e) {
      return Err(
        AnnouncementStorageFailure(
          'Could not read the announcements file ${file.path}',
          cause: e,
        ),
      );
    }
    try {
      if (jsonDecode(utf8.decode(bytes)) case {
        'seen': final List<Object?> ids,
      }) {
        return Ok({...ids.whereType<String>()});
      }
    } on FormatException {
      // Falls through: unreadable reads as nothing seen.
    }
    return const Ok(<String>{});
  }

  Future<Result<T>> _run<T>(Future<Result<T>> Function(File file) op) {
    final next = _queue.then((_) async {
      final File file;
      try {
        file = _file ??= await _locate();
      } on Object catch (e) {
        return Err<T>(
          AnnouncementStorageFailure(
            'Could not find the announcements file',
            cause: e,
          ),
        );
      }
      return await op(file);
    });
    _queue = next.then<void>((_) {}, onError: (Object _) {});
    return next;
  }
}
