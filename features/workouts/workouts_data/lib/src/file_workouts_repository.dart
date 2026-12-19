import 'dart:convert';
import 'dart:io';

import 'package:failures/failures.dart';
import 'package:workouts_domain/workouts_domain.dart';

/// The `workouts.json` schema version written today.
const workoutsSchemaVersion = 2;

/// A [WorkoutsRepository] in one small JSON file on this iPhone,
/// `workouts.json`:
///
/// ```json
/// {"version": 2,
///  "plan": {"items": [
///    {"id": "a", "name": "Lift", "timesPerWeek": 3, "days": [1, 3]}]},
///  "links": {"tennis": "a", "running": null},
///  "answers": [{"date": "2026-12-05", "planItemId": "a",
///    "answeredAt": "2026-12-05T21:00:00.000Z"}],
///  "logged": [{"id": "l1765000000000000", "date": "2026-12-06",
///    "name": "Run", "loggedAt": "2026-12-06T18:00:00.000Z",
///    "planItemId": null, "activityType": "running", "minutes": 30}]}
/// ```
///
/// Version 2 added `logged`, the workouts logged by hand (#340). A version 1
/// file has none and reads with an empty list. There are no calories in it,
/// by decision.
///
/// **Device-only** (CLAUDE.md §7), next to `onboarding.json`: kept out of
/// Steady's CloudKit and synced storage (never SwiftData; App Store
/// 5.1.3(ii)), but part of the person's own iCloud Backup, like
/// cravings. Nothing here is ever written to Apple Health.
///
/// - **Missing or unreadable reads as [WorkoutsData.empty]** (no plan), so a
///   damaged file can only ever mean no plan. "Unreadable" is the whole
///   file: one bad item, link or answer fails all of it, so a half-read plan
///   never shows. The next write replaces it.
/// - **Serialized and atomic**, like `FileReminderSettingsRepository`: one
///   call at a time (each write reads, changes and writes inside the same
///   turn), and a write goes to `<file>.tmp` and is renamed over the file.
/// - **File-system errors** are `Err(WorkoutsStorageFailure)`.
class FileWorkoutsRepository implements WorkoutsRepository {
  /// Creates a store backed by [file]. Does no I/O until first use.
  FileWorkoutsRepository(File file) : this.locatedBy(() async => file);

  /// Creates a store whose file is found by [locate] on first use.
  FileWorkoutsRepository.locatedBy(Future<File> Function() locate)
    : _locate = locate;

  final Future<File> Function() _locate;
  File? _file;
  Future<void> _queue = Future<void>.value();

  @override
  ResultFuture<WorkoutsData> read() => _run(_read);

  @override
  ResultFuture<WorkoutsData> savePlan(WorkoutPlan plan) async {
    if (!plan.isValid) return const Err(WorkoutPlanInvalidFailure());
    return await _change((d) => d.withPlan(plan));
  }

  @override
  ResultFuture<WorkoutsData> linkWorkoutType(
    String activityType,
    String? planItemId,
  ) => _change((d) => d.withLink(activityType, planItemId));

  @override
  ResultFuture<WorkoutsData> saveAnswer(WorkoutAnswer answer) =>
      _change((d) => d.withAnswer(answer));

  @override
  ResultFuture<WorkoutsData> removeAnswer(DateTime date, String planItemId) =>
      _change((d) => d.withoutAnswer(date, planItemId));

  @override
  ResultFuture<WorkoutsData> saveLoggedWorkout(LoggedWorkout workout) async {
    if (!workout.isValid) return const Err(LoggedWorkoutInvalidFailure());
    return await _change((d) => d.withLoggedWorkout(workout));
  }

  @override
  ResultFuture<WorkoutsData> removeLoggedWorkout(String id) =>
      _change((d) => d.withoutLoggedWorkout(id));

  ResultFuture<WorkoutsData> _change(
    WorkoutsData Function(WorkoutsData) change,
  ) => _run((file) async {
    final current = await _read(file);
    if (current case Err(:final failure)) return Err(failure);
    final next = change((current as Ok<WorkoutsData>).value);
    final tmp = File('${file.path}.tmp');
    try {
      await file.parent.create(recursive: true);
      await tmp.writeAsString(encodeWorkoutsFile(next), flush: true);
      await tmp.rename(file.path);
      return Ok(next);
    } on FileSystemException catch (e) {
      return Err(
        WorkoutsStorageFailure(
          'Could not write the workouts file ${file.path}',
          cause: e,
        ),
      );
    }
  });

  Future<Result<WorkoutsData>> _read(File file) async {
    final List<int> bytes;
    try {
      bytes = await file.readAsBytes();
    } on PathNotFoundException {
      return const Ok(WorkoutsData.empty);
    } on FileSystemException catch (e) {
      return Err(
        WorkoutsStorageFailure(
          'Could not read the workouts file ${file.path}',
          cause: e,
        ),
      );
    }
    try {
      return Ok(decodeWorkoutsFile(utf8.decode(bytes)));
    } on FormatException {
      // Not UTF-8: unreadable, so no plan.
      return const Ok(WorkoutsData.empty);
    }
  }

  Future<Result<T>> _run<T>(Future<Result<T>> Function(File file) op) {
    final next = _queue.then((_) async {
      final File file;
      try {
        file = _file ??= await _locate();
      } on Object catch (e) {
        return Err<T>(
          WorkoutsStorageFailure('Could not find the workouts file', cause: e),
        );
      }
      return await op(file);
    });
    _queue = next.then<void>((_) {}, onError: (Object _) {});
    return next;
  }
}

/// [data] as `workouts.json`'s text.
String encodeWorkoutsFile(WorkoutsData data) => jsonEncode({
  'version': workoutsSchemaVersion,
  'plan': {
    'items': [
      for (final i in data.plan.items)
        {
          'id': i.id,
          'name': i.name,
          'timesPerWeek': i.timesPerWeek,
          'days': i.days,
        },
    ],
  },
  'links': data.links,
  'answers': [
    for (final a in data.answers)
      {
        'date': _dateText(a.date),
        'planItemId': a.planItemId,
        'answeredAt': a.answeredAt.toUtc().toIso8601String(),
      },
  ],
  'logged': [
    for (final w in data.logged)
      {
        'id': w.id,
        'date': _dateText(w.date),
        'name': w.name,
        'loggedAt': w.loggedAt.toUtc().toIso8601String(),
        'planItemId': w.planItemId,
        'activityType': w.activityType,
        'minutes': w.minutes,
      },
  ],
});

/// `workouts.json`'s text as data. Anything that isn't the shape Steady
/// writes (bad JSON, no `version` of at least 1, an invalid plan, a link,
/// answer or logged workout of the wrong shape) is [WorkoutsData.empty]: no
/// plan. `logged` may be missing (version 1): none. A newer version with
/// the same fields still reads. Links and answers that point at
/// an item not in the plan are dropped, the same rule the plan's own edits
/// follow.
WorkoutsData decodeWorkoutsFile(String text) {
  try {
    final json = jsonDecode(text);
    if (json
        case {
          'version': final int version,
          'plan': {'items': final List<Object?> rawItems},
          'links': final Map<String, Object?> rawLinks,
          'answers': final List<Object?> rawAnswers,
        }
        when version >= 1) {
      final rawLogged = switch (json) {
        {'logged': final List<Object?> list} => list,
        {'logged': _} => throw const _Unreadable(),
        _ => const <Object?>[],
      };
      final items = [for (final r in rawItems) _item(r)];
      final plan = WorkoutPlan(items: items);
      if (!plan.isValid) return WorkoutsData.empty;
      final links = <String, String?>{
        for (final e in rawLinks.entries) e.key: _link(e.value),
      };
      final answers = [for (final r in rawAnswers) _answer(r)];
      final logged = [for (final r in rawLogged) _logged(r)];
      return WorkoutsData(
        plan: plan,
        links: links,
        answers: answers,
        logged: logged,
      ).withPlan(plan);
    }
  } on FormatException {
    // Falls through to no plan.
  } on _Unreadable {
    // Falls through to no plan.
  }
  return WorkoutsData.empty;
}

class _Unreadable implements Exception {
  const _Unreadable();
}

PlanItem _item(Object? raw) {
  if (raw case {
    'id': final String id,
    'name': final String name,
    'timesPerWeek': final int times,
    'days': final List<Object?> days,
  }) {
    // Checked here, not left to PlanItem's assert, which release builds drop.
    if (times < 1 || times > 7 || days.any((d) => d is! int)) {
      throw const _Unreadable();
    }
    return PlanItem(
      id: id,
      name: name,
      timesPerWeek: times,
      days: days.cast<int>(),
    );
  }
  throw const _Unreadable();
}

String? _link(Object? raw) {
  if (raw == null) return null;
  if (raw is String) return raw;
  throw const _Unreadable();
}

WorkoutAnswer _answer(Object? raw) {
  if (raw case {
    'date': final String date,
    'planItemId': final String planItemId,
    'answeredAt': final String answeredAt,
  }) {
    return WorkoutAnswer(
      date: _parseDay(date),
      planItemId: planItemId,
      answeredAt: _parseInstant(answeredAt),
    );
  }
  throw const _Unreadable();
}

LoggedWorkout _logged(Object? raw) {
  if (raw case {
    'id': final String id,
    'date': final String date,
    'name': final String name,
    'loggedAt': final String loggedAt,
    'planItemId': final String? planItemId,
    'activityType': final String? activityType,
    'minutes': final int? minutes,
  }) {
    final workout = LoggedWorkout(
      id: id,
      date: _parseDay(date),
      name: name,
      loggedAt: _parseInstant(loggedAt),
      planItemId: planItemId,
      activityType: activityType,
      minutes: minutes,
    );
    if (!workout.isValid) throw const _Unreadable();
    return workout;
  }
  throw const _Unreadable();
}

/// A `yyyy-MM-dd` day at local midnight.
DateTime _parseDay(String date) {
  final day = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(date);
  if (day == null) throw const _Unreadable();
  final y = int.parse(day[1]!);
  final m = int.parse(day[2]!);
  final d = int.parse(day[3]!);
  final parsed = DateTime(y, m, d);
  // Reject 2026-02-30 and the like: the constructor would roll it over.
  if (parsed.year != y || parsed.month != m || parsed.day != d) {
    throw const _Unreadable();
  }
  return parsed;
}

/// A canonical UTC instant, as local time. DateTime.parse rolls 2026-02-30
/// over to March 2, so only what this store writes is accepted.
DateTime _parseInstant(String text) {
  final instant = DateTime.tryParse(text);
  if (instant == null || !instant.isUtc || instant.toIso8601String() != text) {
    throw const _Unreadable();
  }
  return instant.toLocal();
}

String _dateText(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';
