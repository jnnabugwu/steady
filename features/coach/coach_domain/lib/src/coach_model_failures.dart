import 'package:failures/failures.dart';

/// Why the coach couldn't reply, or can't run at all: every failure a
/// `CoachModel` returns. One final class per thing the coach screens have
/// to say plainly, so they can `switch` on it (CLAUDE.md §11). Mapped from
/// the proxy's error codes and from transport and App Attest errors at the
/// `coach_data` boundary (CLAUDE.md §9).
sealed class CoachModelFailure extends Failure {
  /// Creates the failure with a plain-English [message].
  const CoachModelFailure(super.message, {super.cause});
}

/// The coach can't run here right now, before anything is sent: no consent
/// yet, the coach turned off, or this iPhone can't be verified. The coach
/// screens show a card saying why instead of a conversation.
sealed class CoachUnavailableFailure extends CoachModelFailure {
  /// Creates the failure with a plain-English [message].
  const CoachUnavailableFailure(super.message, {super.cause});
}

/// The person hasn't agreed to the coach sending what a conversation needs
/// (App Store 5.1.2), or turned it off in Settings → Coach. Never sent: the
/// request is refused before it's built. The consent screen
/// (`CoachConsent`) is what changes this.
final class CoachConsentNotGivenFailure extends CoachUnavailableFailure {
  /// Creates the failure; [message] defaults to plain-English copy.
  const CoachConsentNotGivenFailure({
    String message = 'The coach is off until you turn it on.',
    super.cause,
  }) : super(message);
}

/// The coach is off: the proxy's kill switch (`coach_disabled`), or a build
/// with no proxy configured. Nothing was sent to the model. Not a transport
/// failure: no retry loop, just "try again later".
final class CoachTurnedOffFailure extends CoachUnavailableFailure {
  /// Creates the failure; [message] defaults to plain-English copy.
  const CoachTurnedOffFailure({
    String message = 'The coach is off right now.',
    super.cause,
  }) : super(message);
}

/// This iPhone can't prove it's running the genuine app (App Attest isn't
/// supported here), which the proxy requires. Nothing the person can change.
final class CoachDeviceNotVerifiedFailure extends CoachUnavailableFailure {
  /// Creates the failure; [message] defaults to plain-English copy.
  const CoachDeviceNotVerifiedFailure({
    String message = "This iPhone can't be verified, which the coach needs.",
    super.cause,
  }) : super(message);
}

/// The proxy found no subscription that counts (`not_subscribed`): none
/// on this Apple Account, or it ended or was refunded (#182). The proxy
/// checks Apple's signed transaction itself, so this can come even when the
/// app's own view of the subscription was out of date. The coach screens
/// offer the paywall; past sessions stay readable.
final class CoachNotSubscribedFailure extends CoachUnavailableFailure {
  /// Creates the failure; [message] defaults to plain-English copy.
  const CoachNotSubscribedFailure({
    String message = "The coach needs Steady's subscription.",
    super.cause,
  }) : super(message);
}

/// The subscription is already in use on the most devices the proxy allows
/// (`device_limit`: 5, counting those that used the coach in the last 30
/// days). Nothing to retry now; a device unused for 30 days frees its place.
final class CoachDeviceLimitFailure extends CoachUnavailableFailure {
  /// Creates the failure; [message] defaults to plain-English copy.
  const CoachDeviceLimitFailure({
    String message = 'This subscription is in use on too many devices.',
    super.cause,
  }) : super(message);
}

/// No connection, or the proxy didn't answer in time. Worth trying again.
final class CoachOfflineFailure extends CoachModelFailure {
  /// Creates the failure; [message] defaults to plain-English copy.
  const CoachOfflineFailure({
    String message = "Couldn't reach the coach.",
    super.cause,
  }) : super(message);
}

/// Which of the proxy's limits a [CoachRateLimitedFailure] hit (its
/// `scope`).
enum CoachLimit {
  /// The subscription's chat messages for today ([coachDailyChatLimit]).
  chatMessages,

  /// The subscription's weekly check-in allowance for this week.
  weeklyCheckIn,

  /// Anything else: the coach's overall limit, a device's own limit
  /// without a verified subscription, or a proxy that didn't say.
  coachBusy,
}

/// How many chat messages a subscription gets a day: the paywall's "Up to
/// 15 coach messages a day". The proxy enforces it
/// (`COACH_CHAT_DAILY_LIMIT` in steady-backend); change both together.
const int coachDailyChatLimit = 15;

/// A limit is used up (`rate_limited`, HTTP 429): [limit] says which.
final class CoachRateLimitedFailure extends CoachModelFailure {
  /// Creates the failure; [message] defaults to plain-English copy.
  const CoachRateLimitedFailure({
    this.retryAfter,
    this.resetsAt,
    this.limit = CoachLimit.coachBusy,
    String message = 'The coach has reached its limit for today.',
    super.cause,
  }) : super(message);

  /// How long until the limit resets, if the proxy said.
  final Duration? retryAfter;

  /// When the limit resets, if the proxy said: [retryAfter] from when the
  /// failure arrived, so a screen left open doesn't move it later. The
  /// screens show it in the person's local time.
  final DateTime? resetsAt;

  /// Which limit was hit.
  final CoachLimit limit;

  @override
  List<Object?> get props => [message, retryAfter, resetsAt, limit];
}

/// The model declined to answer (`refusal`), even after the proxy's
/// fallback. This can be what a hard moment looks like from here, so the
/// coach screens discard any partial reply and show `CoachCopy.helpLine`.
final class CoachRefusalFailure extends CoachModelFailure {
  /// Creates the failure; [message] defaults to plain-English copy.
  const CoachRefusalFailure({
    String message = "The coach can't reply to that.",
    super.cause,
  }) : super(message);
}

/// Anything else on the proxy's side or between: a server error, the model
/// provider unavailable, a malformed or broken stream, a request the proxy
/// rejected, or attestation that kept failing. Worth trying again shortly.
final class CoachServerFailure extends CoachModelFailure {
  /// Creates the failure; [message] defaults to plain-English copy.
  const CoachServerFailure({
    String message = "The coach couldn't reply just now.",
    super.cause,
  }) : super(message);
}
