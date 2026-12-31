import 'dart:convert';
import 'dart:io';

import 'package:failures/failures.dart';
import 'package:reminder_domain/reminder_domain.dart';

/// The `reminder.json` schema version written today.
const reminderSchemaVersion = 1;

/// A [ReminderSettingsRepository] in one small JSON file on this iPhone,
/// `reminder.json`: `{"version": 1, "enabled": bool, "hour": int,
/// "minute": int, "askAgainOn"?: "yyyy-MM-dd"}`.
///
/// **Device-only** (CLAUDE.md §7), next to `onboarding.json`: never
/// SwiftData or CloudKit. A reminder belongs to one phone.
///
/// - **Missing or unreadable reads as [ReminderSettings.initial]** (off), so
///   a damaged file can only ever mean no reminder. The next save replaces
///   it.
/// - **Serialized and atomic**, like `FileOnboardingRepository`: one call at
///   a time, and a write goes to `<file>.tmp` and is renamed over the file.
/// - **File-system errors** are `Err(ReminderStorageFailure)`.
class FileReminderSettingsRepository implements ReminderSettingsRepository {
  /// Creates a store backed by [file]. Does no I/O until first use.
  FileReminderSettingsRepository(File file) : this.locatedBy(() async => file);

  /// Creates a store whose file is found by [locate] on first use.
  FileReminderSettingsRepository.locatedBy(Future<File> Function() locate)
    : _locate = locate;

  final Future<File> Function() _locate;
  File? _file;
  Future<void> _queue = Future<void>.value();

  @override
  ResultFuture<ReminderSettings> read() => _run(_read);

  @override
  ResultFuture<bool> answered() => _run((file) async {
    try {
      return Ok(file.existsSync());
    } on FileSystemException catch (e) {
      return Err(
        ReminderStorageFailure(
          'Could not look for the reminder file ${file.path}',
          cause: e,
        ),
      );
    }
  });

  @override
  ResultFuture<ReminderSettings> save(ReminderSettings settings) => _run((
    file,
  ) async {
    final tmp = File('${file.path}.tmp');
    try {
      await file.parent.create(recursive: true);
      await tmp.writeAsString(
        jsonEncode({
          'version': reminderSchemaVersion,
          'enabled': settings.enabled,
          'hour': settings.hour,
          'minute': settings.minute,
          if (settings.askAgainOn case final day?) 'askAgainOn': _dayText(day),
        }),
        flush: true,
      );
      await tmp.rename(file.path);
      return Ok(settings);
    } on FileSystemException catch (e) {
      return Err(
        ReminderStorageFailure(
          'Could not write the reminder file ${file.path}',
          cause: e,
        ),
      );
    }
  });

  Future<Result<ReminderSettings>> _read(File file) async {
    final List<int> bytes;
    try {
      bytes = await file.readAsBytes();
    } on PathNotFoundException {
      return const Ok(ReminderSettings.initial);
    } on FileSystemException catch (e) {
      return Err(
        ReminderStorageFailure(
          'Could not read the reminder file ${file.path}',
          cause: e,
        ),
      );
    }
    try {
      return Ok(decodeReminderFile(utf8.decode(bytes)));
    } on FormatException {
      // Not UTF-8: unreadable, so off.
      return const Ok(ReminderSettings.initial);
    }
  }

  Future<Result<T>> _run<T>(Future<Result<T>> Function(File file) op) {
    final next = _queue.then((_) async {
      final File file;
      try {
        file = _file ??= await _locate();
      } on Object catch (e) {
        return Err<T>(
          ReminderStorageFailure('Could not find the reminder file', cause: e),
        );
      }
      return await op(file);
    });
    _queue = next.then<void>((_) {}, onError: (Object _) {});
    return next;
  }
}

String _dayText(DateTime day) =>
    '${day.year.toString().padLeft(4, '0')}-'
    '${day.month.toString().padLeft(2, '0')}-'
    '${day.day.toString().padLeft(2, '0')}';

/// A stored day at local midnight, or `null` for none or one that isn't a
/// real date: the reminder still reads without it.
DateTime? _day(Object? text) {
  if (text is! String) return null;
  final parsed = DateTime.tryParse(text);
  if (parsed == null) return null;
  final day = DateTime(parsed.year, parsed.month, parsed.day);
  return _dayText(day) == text ? day : null;
}

/// `reminder.json`'s text as a setting. Anything that isn't the shape
/// Steady writes (bad JSON, no `version` of at least 1, a field missing or
/// out of range) is [ReminderSettings.initial]: off. A newer version with
/// the same fields still reads.
ReminderSettings decodeReminderFile(String text) {
  try {
    final json = jsonDecode(text);
    if (json
        case {
          'version': final int version,
          'enabled': final bool enabled,
          'hour': final int hour,
          'minute': final int minute,
        }
        when version >= 1 &&
            hour >= 0 &&
            hour < 24 &&
            minute >= 0 &&
            minute < 60) {
      return ReminderSettings(
        enabled: enabled,
        hour: hour,
        minute: minute,
        askAgainOn: _day(json['askAgainOn']),
      );
    }
  } on FormatException {
    // Falls through to off.
  }
  return ReminderSettings.initial;
}
