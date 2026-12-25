import 'package:coach_domain/coach_domain.dart';
import 'package:coach_presentation/coach_presentation.dart';
import 'package:failures/failures.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test("a limit's reset time, in local time", () {
    expect(coachResetLabel(null), 'later');
    expect(coachResetLabel(DateTime(2026, 11, 30, 18)), 'after 6:00 PM');
    expect(coachResetLabel(DateTime(2026, 11, 30, 9, 5)), 'after 9:05 AM');
    expect(coachResetLabel(DateTime(2026, 12)), 'after 12:00 AM');
    expect(coachResetLabel(DateTime(2026, 11, 30, 12, 30)), 'after 12:30 PM');
    // 2026-11-29 is a Sunday.
    expect(
      coachResetLabel(DateTime(2026, 11, 29, 18), weekday: true),
      'on Sunday at 6:00 PM',
    );
  });

  test('a UTC reset time is shown in local time', () {
    final utc = DateTime.utc(2026, 12);
    final local = utc.toLocal();
    final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
    // Not always :00: half- and quarter-hour zones (India, Nepal) move it.
    final minute = local.minute.toString().padLeft(2, '0');
    expect(coachResetLabel(utc), startsWith('after $hour:$minute '));
  });

  test('a rate limit says when it lifts, roughly', () {
    expect(coachRetryAfterLabel(null), 'later');
    expect(
      coachRetryAfterLabel(const Duration(seconds: 30)),
      'in a few minutes',
    );
    expect(
      coachRetryAfterLabel(const Duration(minutes: 25)),
      'in about 25 minutes',
    );
    expect(
      coachRetryAfterLabel(const Duration(minutes: 70)),
      'in about an hour',
    );
    expect(coachRetryAfterLabel(const Duration(hours: 7)), 'in about 7 hours');
  });

  test('"Check again" only where it could help', () {
    final canRetry = {
      for (final failure in <Failure>[
        const CoachConsentNotGivenFailure(),
        const CoachTurnedOffFailure(),
        const CoachDeviceNotVerifiedFailure(),
        const CoachOfflineFailure(),
        const CoachRateLimitedFailure(),
        const CoachServerFailure(),
        const UnknownFailure('x'),
      ])
        failure.runtimeType: coachUnavailableCopy(failure).canRetry,
    };
    expect(canRetry, {
      // Consent is the consent screen's job (#153), not a retry.
      CoachConsentNotGivenFailure: false,
      CoachTurnedOffFailure: true,
      CoachDeviceNotVerifiedFailure: false,
      CoachOfflineFailure: true,
      CoachRateLimitedFailure: true,
      CoachServerFailure: true,
      UnknownFailure: true,
    });
  });

  test("the kill switch says he isn't available right now", () {
    expect(
      coachUnavailableCopy(const CoachTurnedOffFailure()).title,
      "Charles isn't available right now",
    );
  });
}
