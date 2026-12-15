import 'dart:async';

import 'package:failures/failures.dart';
import 'package:workout_reminder_domain/workout_reminder_domain.dart';

/// A [WorkoutReminderScheduler] that keeps everything in memory and records
/// what it was asked to do. For tests: it encodes Steady's reading of the
/// interface, not iOS's behaviour.
class FakeWorkoutReminderScheduler implements WorkoutReminderScheduler {
  /// Creates a fake with [permissionNow], and [answerOnRequest] as the
  /// person's reply to the permission sheet.
  FakeWorkoutReminderScheduler({
    this.permissionNow = WorkoutReminderPermission.notDetermined,
    this.answerOnRequest = WorkoutReminderPermission.allowed,
  });

  /// The current permission.
  WorkoutReminderPermission permissionNow;

  /// What the permission sheet answers, if it's shown.
  WorkoutReminderPermission answerOnRequest;

  /// How many times the permission sheet was shown.
  int permissionRequests = 0;

  /// The notices last scheduled.
  List<WorkoutReminderNotice> scheduled = const [];

  /// How many times [schedule] was called.
  int scheduleCalls = 0;

  /// Answers waiting to be saved.
  final List<WorkoutReminderAnswer> answers = [];

  /// How many times Settings was opened.
  int settingsOpened = 0;

  /// When set, every call fails with it.
  Failure? failWith;

  final _arrived = StreamController<void>.broadcast();

  /// Adds [answer] as if it was given on a notification, and announces it.
  void answer(WorkoutReminderAnswer answer) {
    answers
      ..removeWhere((a) => a.date == answer.date)
      ..add(answer);
    _arrived.add(null);
  }

  @override
  ResultFuture<WorkoutReminderPermission> permission() async =>
      failWith != null ? Err(failWith!) : Ok(permissionNow);

  @override
  ResultFuture<WorkoutReminderPermission> requestPermission() async {
    if (failWith != null) return Err(failWith!);
    if (permissionNow == WorkoutReminderPermission.notDetermined) {
      permissionRequests++;
      permissionNow = answerOnRequest;
    }
    return Ok(permissionNow);
  }

  @override
  ResultFuture<Unit> schedule(List<WorkoutReminderNotice> notices) async {
    if (failWith != null) return Err(failWith!);
    scheduleCalls++;
    scheduled = List.unmodifiable(notices);
    return const Ok(unit);
  }

  @override
  ResultFuture<List<WorkoutReminderAnswer>> pendingAnswers() async =>
      failWith != null ? Err(failWith!) : Ok(List.unmodifiable(answers));

  @override
  ResultFuture<Unit> clearAnswers(List<WorkoutReminderAnswer> cleared) async {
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
