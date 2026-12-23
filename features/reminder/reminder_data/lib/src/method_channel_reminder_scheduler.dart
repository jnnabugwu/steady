import 'dart:async';

import 'package:failures/failures.dart';
import 'package:flutter/services.dart';
import 'package:reminder_domain/reminder_domain.dart';

/// The check-in reminder's channel name. The iOS side is
/// `SteadyCheckInReminder` in `app/ios/Runner/CheckInReminderChannel.swift`;
/// change both together.
const checkInReminderChannelName = 'steady/checkin_reminder';

/// A [ReminderScheduler] over the `steady/checkin_reminder` channel (#211),
/// iOS only. Thin: it marshals; every rule is the caller's.
///
/// Wire format (Dart → iOS):
/// - `permission` and `requestPermission` return `notDetermined`, `denied`
///   or `allowed`. iOS's `provisional` and `ephemeral` are `allowed`.
/// - `schedule` with `{"reminders": [{"date": "yyyy-MM-dd", "hour": int,
///   "minute": int}], "title": String, "body": String}` replaces every
///   pending check-in reminder; `[]` cancels them. A reminder with a
///   `"promise": String` asks about that promise, with its own answers.
/// - `pendingAnswers` returns `[{"date": "yyyy-MM-dd", "status": "logged" |
///   "partial" | "skipped", "answeredAt": int (ms since epoch)}]`.
/// - `clearAnswers` with `{"answers": [{"date", "answeredAt"}]}` removes
///   each entry that still has that `answeredAt`.
/// - `openSettings` opens Steady's notification settings.
///
/// iOS → Dart: `answersArrived` (no arguments) when an answer lands while
/// the engine is running.
///
/// Errors are `PlatformChannelFailure`s. An answer with an unknown status
/// or date is skipped, never an error: a newer native side can't break an
/// older Dart one.
class MethodChannelReminderScheduler implements ReminderScheduler {
  /// Creates the scheduler on [channel] (the real one by default) and
  /// starts listening for `answersArrived`.
  MethodChannelReminderScheduler({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel(checkInReminderChannelName) {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'answersArrived') _arrived.add(null);
    });
  }

  final MethodChannel _channel;
  final _arrived = StreamController<void>.broadcast();

  @override
  ResultFuture<ReminderPermission> permission() =>
      _invoke('permission', decode: _decodePermission);

  @override
  ResultFuture<ReminderPermission> requestPermission() =>
      _invoke('requestPermission', decode: _decodePermission);

  @override
  ResultFuture<Unit> schedule(
    List<DateTime> times, {
    required String title,
    required String body,
    Map<DateTime, String> promises = const {},
  }) => _invoke(
    'schedule',
    arguments: {
      'reminders': [
        for (final t in times)
          {
            'date': encodeReminderDate(t),
            'hour': t.hour,
            'minute': t.minute,
            'promise': ?promises[DateTime(t.year, t.month, t.day)],
          },
      ],
      'title': title,
      'body': body,
    },
    decode: (_) => unit,
  );

  @override
  ResultFuture<List<ReminderAnswer>> pendingAnswers() =>
      _invoke('pendingAnswers', decode: decodeReminderAnswers);

  @override
  ResultFuture<Unit> clearAnswers(List<ReminderAnswer> answers) => _invoke(
    'clearAnswers',
    arguments: {
      'answers': [
        for (final a in answers)
          {
            'date': encodeReminderDate(a.date),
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
          'Notifications: $method failed: ${e.message ?? e.code}',
          code: e.code,
          cause: e,
        ),
      );
    } on MissingPluginException catch (e) {
      return Err(
        PlatformChannelFailure(
          'Notifications: $method is not available here',
          cause: e,
        ),
      );
    } on FormatException catch (e) {
      return Err(
        PlatformChannelFailure(
          'Notifications: $method answered something unexpected',
          cause: e,
        ),
      );
    }
  }

  static ReminderPermission _decodePermission(Object? reply) => switch (reply) {
    'allowed' => ReminderPermission.allowed,
    'denied' => ReminderPermission.denied,
    'notDetermined' => ReminderPermission.notDetermined,
    _ => throw FormatException('Unknown permission', reply),
  };
}

/// [day] as the wire's `yyyy-MM-dd`, its local calendar date.
String encodeReminderDate(DateTime day) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${day.year.toString().padLeft(4, '0')}-${two(day.month)}-'
      '${two(day.day)}';
}

/// The local midnight a `yyyy-MM-dd` names, or `null` if it isn't one.
DateTime? decodeReminderDate(Object? wire) {
  if (wire is! String) return null;
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(wire);
  if (match == null) return null;
  final [y, m, d] = [for (var i = 1; i <= 3; i++) int.parse(match[i]!)];
  final date = DateTime(y, m, d);
  // Rejects impossible dates (2026-02-30 would roll into March).
  return date.year == y && date.month == m && date.day == d ? date : null;
}

/// `pendingAnswers`' reply as answers. Entries that aren't an answer
/// Steady knows (an unknown status, a bad date or time) are skipped.
List<ReminderAnswer> decodeReminderAnswers(Object? reply) {
  if (reply is! List) throw FormatException('Not a list', reply);
  return [
    for (final entry in reply)
      if (entry is Map)
        if ((
              decodeReminderDate(entry['date']),
              _choice(entry['status']),
              entry['answeredAt'],
            )
            case (
              final DateTime date,
              final ReminderChoice choice,
              final int answeredAt,
            ))
          ReminderAnswer(
            date: date,
            choice: choice,
            answeredAt: DateTime.fromMillisecondsSinceEpoch(answeredAt),
          ),
  ];
}

ReminderChoice? _choice(Object? wire) => switch (wire) {
  'logged' => ReminderChoice.logged,
  'partial' => ReminderChoice.partial,
  'skipped' => ReminderChoice.skipped,
  _ => null,
};
