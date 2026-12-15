import 'dart:convert';
import 'dart:io';

import 'package:failures/failures.dart';
import 'package:workout_reminder_domain/workout_reminder_domain.dart';

/// The `workout_reminders.json` schema version written today.
const workoutReminderSchemaVersion = 1;

/// A [WorkoutReminderSettingsRepository] in one small JSON file on this
/// iPhone, `workout_reminders.json`: `{"version": 1, "morning": {"enabled":
/// bool, "hour": int, "minute": int}, "evening": {...}}`.
///
/// **Device-only** (CLAUDE.md §7), next to `reminder.json`: never SwiftData
/// or CloudKit. A reminder belongs to one phone.
///
/// - **Missing or unreadable reads as [WorkoutReminderSettings.initial]**
///   (both off), so a damaged file can only ever mean no reminder. The next
///   save replaces it.
/// - **Serialized and atomic**, like `FileReminderSettingsRepository`: one
///   call at a time, and a write goes to `<file>.tmp` and is renamed over
///   the file.
/// - **File-system errors** are `Err(WorkoutReminderStorageFailure)`.
class FileWorkoutReminderSettingsRepository
    implements WorkoutReminderSettingsRepository {
  /// Creates a store backed by [file]. Does no I/O until first use.
  FileWorkoutReminderSettingsRepository(File file)
    : this.locatedBy(() async => file);

  /// Creates a store whose file is found by [locate] on first use.
  FileWorkoutReminderSettingsRepository.locatedBy(
    Future<File> Function() locate,
  ) : _locate = locate;

  final Future<File> Function() _locate;
  File? _file;
  Future<void> _queue = Future<void>.value();

  @override
  ResultFuture<WorkoutReminderSettings> read() => _run(_read);

  @override
  ResultFuture<WorkoutReminderSettings> save(
    WorkoutReminderSettings settings,
  ) => _run((file) async {
    final tmp = File('${file.path}.tmp');
    try {
      await file.parent.create(recursive: true);
      await tmp.writeAsString(
        jsonEncode({
          'version': workoutReminderSchemaVersion,
          'morning': {
            'enabled': settings.morningEnabled,
            'hour': settings.morningHour,
            'minute': settings.morningMinute,
          },
          'evening': {
            'enabled': settings.eveningEnabled,
            'hour': settings.eveningHour,
            'minute': settings.eveningMinute,
          },
        }),
        flush: true,
      );
      await tmp.rename(file.path);
      return Ok(settings);
    } on FileSystemException catch (e) {
      return Err(
        WorkoutReminderStorageFailure(
          'Could not write the workout reminders file ${file.path}',
          cause: e,
        ),
      );
    }
  });

  Future<Result<WorkoutReminderSettings>> _read(File file) async {
    final List<int> bytes;
    try {
      bytes = await file.readAsBytes();
    } on PathNotFoundException {
      return const Ok(WorkoutReminderSettings.initial);
    } on FileSystemException catch (e) {
      return Err(
        WorkoutReminderStorageFailure(
          'Could not read the workout reminders file ${file.path}',
          cause: e,
        ),
      );
    }
    try {
      return Ok(decodeWorkoutReminderFile(utf8.decode(bytes)));
    } on FormatException {
      // Not UTF-8: unreadable, so off.
      return const Ok(WorkoutReminderSettings.initial);
    }
  }

  Future<Result<T>> _run<T>(Future<Result<T>> Function(File file) op) {
    final next = _queue.then((_) async {
      final File file;
      try {
        file = _file ??= await _locate();
      } on Object catch (e) {
        return Err<T>(
          WorkoutReminderStorageFailure(
            'Could not find the workout reminders file',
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

/// `workout_reminders.json`'s text as settings. Anything that isn't the shape
/// Steady writes (bad JSON, no `version` of at least 1, a field missing or
/// out of range) is [WorkoutReminderSettings.initial]: both off. A newer
/// version with the same fields still reads.
WorkoutReminderSettings decodeWorkoutReminderFile(String text) {
  try {
    if (jsonDecode(text)
        case {
          'version': final int version,
          'morning': final Map<String, Object?> morning,
          'evening': final Map<String, Object?> evening,
        }
        when version >= 1) {
      final m = _time(morning);
      final e = _time(evening);
      if (m != null && e != null) {
        return WorkoutReminderSettings(
          morningEnabled: m.enabled,
          morningHour: m.hour,
          morningMinute: m.minute,
          eveningEnabled: e.enabled,
          eveningHour: e.hour,
          eveningMinute: e.minute,
        );
      }
    }
  } on FormatException {
    // Falls through to off.
  }
  return WorkoutReminderSettings.initial;
}

({bool enabled, int hour, int minute})? _time(Map<String, Object?> map) {
  if (map
      case {
        'enabled': final bool enabled,
        'hour': final int hour,
        'minute': final int minute,
      }
      when hour >= 0 && hour < 24 && minute >= 0 && minute < 60) {
    return (enabled: enabled, hour: hour, minute: minute);
  }
  return null;
}
