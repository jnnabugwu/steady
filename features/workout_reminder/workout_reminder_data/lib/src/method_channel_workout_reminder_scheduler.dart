import 'dart:async';

import 'package:failures/failures.dart';
import 'package:flutter/services.dart';
import 'package:workout_reminder_domain/workout_reminder_domain.dart';

/// The workout reminders' channel name. The iOS side is
/// `SteadyWorkoutReminder` in `app/ios/Runner/WorkoutReminderChannel.swift`;
/// change both together.
const workoutReminderChannelName = 'steady/workout_reminder';

/// A [WorkoutReminderScheduler] over the `steady/workout_reminder` channel
/// (#295), iOS only. Thin: it marshals; every rule is the caller's.
///
/// Wire format (Dart → iOS):
/// - `permission` and `requestPermission` return `notDetermined`, `denied`
///   or `allowed`. iOS's `provisional` and `ephemeral` are `allowed`.
/// - `schedule` with `{"notices": [{"id": "yyyy-MM-dd.morning" |
///   "yyyy-MM-dd.evening", "kind": "morning" | "evening", "date":
///   "yyyy-MM-dd", "hour": int, "minute": int, "title": String, "body":
///   String, "itemIds": [String]}]}` replaces every pending workout
///   notification; `[]` cancels them. The evening's category has the two
///   lock-screen actions; the morning's has none.
/// - `pendingAnswers` returns `[{"date": "yyyy-MM-dd", "status": "yes",
///   "itemIds": [String], "answeredAt": int (ms since epoch)}]`. "Not today"
///   is never kept.
/// - `clearAnswers` with `{"answers": [{"date", "answeredAt"}]}` removes
///   each entry that still has that `answeredAt`.
/// - `openSettings` opens Steady's notification settings.
///
/// iOS → Dart: `answersArrived` (no arguments) when an answer lands while
/// the engine is running.
///
/// Errors are `PlatformChannelFailure`s. An answer with an unknown status,
/// date or no items is skipped, never an error: a newer native side can't
/// break an older Dart one.
class MethodChannelWorkoutReminderScheduler
    implements WorkoutReminderScheduler {
  /// Creates the scheduler on [channel] (the real one by default) and starts
  /// listening for `answersArrived`.
  MethodChannelWorkoutReminderScheduler({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel(workoutReminderChannelName) {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'answersArrived') _arrived.add(null);
    });
  }

  final MethodChannel _channel;
  final _arrived = StreamController<void>.broadcast();

  @override
  ResultFuture<WorkoutReminderPermission> permission() =>
      _invoke('permission', decode: _decodePermission);

  @override
  ResultFuture<WorkoutReminderPermission> requestPermission() =>
      _invoke('requestPermission', decode: _decodePermission);

  @override
  ResultFuture<Unit> schedule(List<WorkoutReminderNotice> notices) => _invoke(
    'schedule',
    arguments: {
      'notices': [
        for (final n in notices)
          {
            'id': '${encodeWorkoutReminderDate(n.at)}.${n.kind.name}',
            'kind': n.kind.name,
            'date': encodeWorkoutReminderDate(n.at),
            'hour': n.at.hour,
            'minute': n.at.minute,
            'title': n.title,
            'body': n.body,
            'itemIds': n.planItemIds,
          },
      ],
    },
    decode: (_) => unit,
  );

  @override
  ResultFuture<List<WorkoutReminderAnswer>> pendingAnswers() =>
      _invoke('pendingAnswers', decode: decodeWorkoutReminderAnswers);

  @override
  ResultFuture<Unit> clearAnswers(List<WorkoutReminderAnswer> answers) =>
      _invoke(
        'clearAnswers',
        arguments: {
          'answers': [
            for (final a in answers)
              {
                'date': encodeWorkoutReminderDate(a.date),
                'answeredAt': a.answeredAt.millisecondsSinceEpoch,
              },
          ],
        },
        decode: (_) => unit,
      );

  @override
  Stream<void> get answersArrived => _arrived.stream;

  @override
  ResultFuture<Unit> openNotificationSettings() =>
      _invoke('openSettings', decode: (_) => unit);

  Future<Result<T>> _invoke<T>(
    String method, {
    required T Function(Object? reply) decode,
    Object? arguments,
  }) async {
    try {
      final reply = await _channel.invokeMethod<Object?>(method, arguments);
      return Ok(decode(reply));
    } on PlatformException catch (e) {
      return Err(
        PlatformChannelFailure(
          'Workout reminders: $method failed: ${e.message ?? e.code}',
          code: e.code,
          cause: e,
        ),
      );
    } on MissingPluginException catch (e) {
      return Err(
        PlatformChannelFailure(
          'Workout reminders: $method is not available here',
          cause: e,
        ),
      );
    } on FormatException catch (e) {
      return Err(
        PlatformChannelFailure(
          'Workout reminders: $method answered something unexpected',
          cause: e,
        ),
      );
    }
  }

  static WorkoutReminderPermission _decodePermission(Object? reply) =>
      switch (reply) {
        'allowed' => WorkoutReminderPermission.allowed,
        'denied' => WorkoutReminderPermission.denied,
        'notDetermined' => WorkoutReminderPermission.notDetermined,
        _ => throw FormatException('Unknown permission', reply),
      };
}

/// [day] as the wire's `yyyy-MM-dd`, its local calendar date.
String encodeWorkoutReminderDate(DateTime day) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${day.year.toString().padLeft(4, '0')}-${two(day.month)}-'
      '${two(day.day)}';
}

/// The local midnight a `yyyy-MM-dd` names, or `null` if it isn't one.
DateTime? decodeWorkoutReminderDate(Object? wire) {
  if (wire is! String) return null;
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(wire);
  if (match == null) return null;
  final [y, m, d] = [for (var i = 1; i <= 3; i++) int.parse(match[i]!)];
  final date = DateTime(y, m, d);
  // Rejects impossible dates (2026-02-30 would roll into March).
  return date.year == y && date.month == m && date.day == d ? date : null;
}

/// `pendingAnswers`' reply as answers. Entries that aren't a "yes" Steady
/// knows (another status, a bad date or time, no items) are skipped.
List<WorkoutReminderAnswer> decodeWorkoutReminderAnswers(Object? reply) {
  if (reply is! List) throw FormatException('Not a list', reply);
  return [
    for (final entry in reply)
      if (entry is Map && entry['status'] == 'yes')
        if ((
              decodeWorkoutReminderDate(entry['date']),
              entry['itemIds'],
              entry['answeredAt'],
            )
            case (
              final DateTime date,
              final List<Object?> ids,
              final int answeredAt,
            ))
          if ([
                for (final id in ids)
                  if (id is String && id.isNotEmpty) id,
              ]
              case final itemIds when itemIds.isNotEmpty)
            WorkoutReminderAnswer(
              date: date,
              planItemIds: itemIds,
              answeredAt: DateTime.fromMillisecondsSinceEpoch(answeredAt),
            ),
  ];
}
