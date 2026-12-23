import 'dart:async';

import 'package:failures/failures.dart';
import 'package:reminder_domain/reminder_domain.dart';

/// A [ReminderScheduler] that keeps everything in memory and records what
/// it was asked to do. For tests: it encodes Steady's reading of the
/// interface, not iOS's behaviour.
class FakeReminderScheduler implements ReminderScheduler {
  /// Creates a fake with [permissionNow], and [answerOnRequest] as the
  /// person's reply to the permission sheet.
  FakeReminderScheduler({
    this.permissionNow = ReminderPermission.notDetermined,
    this.answerOnRequest = ReminderPermission.allowed,
  });

  /// The current permission.
  ReminderPermission permissionNow;

  /// What the permission sheet answers, if it's shown.
  ReminderPermission answerOnRequest;

  /// How many times the permission sheet was shown.
  int permissionRequests = 0;

  /// The times last scheduled.
  List<DateTime> scheduled = const [];

  /// The title and body last scheduled.
  ({String title, String body})? copy;

  /// How many times [schedule] was called.
  int scheduleCalls = 0;

  /// Answers waiting to be saved.
  final List<ReminderAnswer> answers = [];

  /// How many times Settings was opened.
  int settingsOpened = 0;

  /// When set, every call fails with it.
  Failure? failWith;

  final _arrived = StreamController<void>.broadcast();

  /// Adds [answer] as if it was given on a notification, and announces it.
  void answer(ReminderAnswer answer) {
    answers
      ..removeWhere((a) => a.date == answer.date)
      ..add(answer);
    _arrived.add(null);
  }

  @override
  ResultFuture<ReminderPermission> permission() async =>
      failWith != null ? Err(failWith!) : Ok(permissionNow);

  @override
  ResultFuture<ReminderPermission> requestPermission() async {
    if (failWith != null) return Err(failWith!);
    if (permissionNow == ReminderPermission.notDetermined) {
      permissionRequests++;
      permissionNow = answerOnRequest;
    }
    return Ok(permissionNow);
  }

  /// The promises the last [schedule] was given.
  Map<DateTime, String> scheduledPromises = const {};

  @override
  ResultFuture<Unit> schedule(
    List<DateTime> times, {
    required String title,
    required String body,
    Map<DateTime, String> promises = const {},
  }) async {
    if (failWith != null) return Err(failWith!);
    scheduleCalls++;
    scheduled = List.unmodifiable(times);
    copy = (title: title, body: body);
    scheduledPromises = Map.unmodifiable(promises);
    return const Ok(unit);
  }

  @override
  ResultFuture<List<ReminderAnswer>> pendingAnswers() async =>
      failWith != null ? Err(failWith!) : Ok(List.unmodifiable(answers));

  @override
  ResultFuture<Unit> clearAnswers(List<ReminderAnswer> cleared) async {
    if (failWith != null) return Err(failWith!);
    // As iOS does: by date and answeredAt, so one given again since is
    // kept.
    answers.removeWhere(
      (answer) => cleared.any(
        (c) => c.date == answer.date && c.answeredAt == answer.answeredAt,
      ),
    );
    return const Ok(unit);
  }

  @override
  Stream<void> get answersArrived => _arrived.stream;

  @override
  ResultFuture<Unit> openNotificationSettings() async {
    if (failWith != null) return Err(failWith!);
    settingsOpened++;
    return const Ok(unit);
  }

  /// Closes [answersArrived].
  Future<void> close() => _arrived.close();
}
