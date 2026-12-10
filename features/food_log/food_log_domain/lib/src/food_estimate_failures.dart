import 'package:failures/failures.dart';

/// Why a meal couldn't be estimated: every failure a `FoodEstimator`
/// returns. One final class per thing the food screens have to say plainly,
/// so they can `switch` on it, organised like the coach's
/// `CoachModelFailure`. Mapped from the proxy's error codes and from
/// transport and App Attest errors at the `food_log_data` boundary
/// (CLAUDE.md §9).
///
/// `notFood` is not a failure: it's a valid estimate with nothing to log
/// (`FoodEstimate.nothingToLog`).
sealed class FoodEstimateFailure extends Failure {
  /// Creates the failure with a plain-English [message].
  const FoodEstimateFailure(super.message, {super.cause});
}

/// Estimates can't run here right now, and nothing was estimated: no
/// consent yet, estimates turned off, this iPhone can't be verified, no
/// subscription that counts, or the subscription is on too many devices.
/// The screen says why instead of offering to try again; adding by hand
/// still works.
sealed class FoodEstimateUnavailableFailure extends FoodEstimateFailure {
  /// Creates the failure with a plain-English [message].
  const FoodEstimateUnavailableFailure(super.message, {super.cause});
}

/// The person hasn't agreed to what an estimate sends (App Store 5.1.2), or
/// turned estimates off in Settings → Food estimates. Never sent: the
/// request is refused before it's built. The consent screen (#203) is what
/// changes this.
final class FoodEstimateConsentNotGivenFailure
    extends FoodEstimateUnavailableFailure {
  /// Creates the failure; [message] defaults to plain-English copy.
  const FoodEstimateConsentNotGivenFailure({
    String message = 'Estimates are off until you turn them on.',
    super.cause,
  }) : super(message);
}

/// Estimates are off: the proxy's kill switch (`coach_disabled`, which
/// covers estimates too), or a build with no proxy configured. Nothing was
/// sent to the model. No retry loop, just "try again later".
final class FoodEstimateTurnedOffFailure
    extends FoodEstimateUnavailableFailure {
  /// Creates the failure; [message] defaults to plain-English copy.
  const FoodEstimateTurnedOffFailure({
    String message = 'Estimates are off right now.',
    super.cause,
  }) : super(message);
}

/// This iPhone can't prove it's running the genuine app (App Attest isn't
/// supported here), which the proxy requires. Nothing the person can change.
final class FoodEstimateDeviceNotVerifiedFailure
    extends FoodEstimateUnavailableFailure {
  /// Creates the failure; [message] defaults to plain-English copy.
  const FoodEstimateDeviceNotVerifiedFailure({
    String message = "This iPhone can't be verified, which estimates need.",
    super.cause,
  }) : super(message);
}

/// The proxy found no subscription that counts (`not_subscribed`): none on
/// this Apple Account, or it ended or was refunded. Estimates always need
/// one. The screen offers the paywall.
final class FoodEstimateNotSubscribedFailure
    extends FoodEstimateUnavailableFailure {
  /// Creates the failure; [message] defaults to plain-English copy.
  const FoodEstimateNotSubscribedFailure({
    String message = "Estimates need Steady's subscription.",
    super.cause,
  }) : super(message);
}

/// The subscription is already in use on the most devices the proxy allows
/// (`device_limit`: 5 in the last 30 days, the coach's cap). Nothing to
/// retry now.
final class FoodEstimateDeviceLimitFailure
    extends FoodEstimateUnavailableFailure {
  /// Creates the failure; [message] defaults to plain-English copy.
  const FoodEstimateDeviceLimitFailure({
    String message = 'This subscription is in use on too many devices.',
    super.cause,
  }) : super(message);
}

/// No connection, or the proxy didn't answer in time. Worth trying again
/// (the background estimate sends it again next time, #231).
final class FoodEstimateOfflineFailure extends FoodEstimateFailure {
  /// Creates the failure; [message] defaults to plain-English copy.
  const FoodEstimateOfflineFailure({
    String message = "Couldn't reach Steady's estimate service.",
    super.cause,
  }) : super(message);
}

/// Which of the day's limits a [FoodEstimateRateLimitedFailure] hit (the
/// proxy's `scope`).
enum FoodEstimateLimit {
  /// Today's photo estimates (`foodPhotoDailyLimit`). Describing a meal
  /// or adding it by hand still works.
  photos,

  /// Today's described estimates (`foodDescribedDailyLimit`). Snapping a
  /// photo or adding by hand still works.
  described,

  /// Anything else: the service's overall limit (which only a debug build
  /// reaches), or a proxy that didn't say.
  overall,
}

/// A limit is used up (`rate_limited`, HTTP 429): [limit] says which.
/// Failed estimates don't count against it.
final class FoodEstimateRateLimitedFailure extends FoodEstimateFailure {
  /// Creates the failure; [message] defaults to plain-English copy.
  const FoodEstimateRateLimitedFailure({
    this.retryAfter,
    this.resetsAt,
    this.limit = FoodEstimateLimit.overall,
    String message = 'Estimates have reached their limit for today.',
    super.cause,
  }) : super(message);

  /// How long until the limit resets, if the proxy said (it resets at UTC
  /// midnight).
  final Duration? retryAfter;

  /// When the limit resets, if the proxy said: [retryAfter] from when the
  /// failure arrived. The screens show it in the person's local time.
  final DateTime? resetsAt;

  /// Which limit was hit.
  final FoodEstimateLimit limit;

  @override
  List<Object?> get props => [message, retryAfter, resetsAt, limit];
}

/// The model declined to answer (`refusal`). Not counted. The screen says
/// "Couldn't estimate that one." and offers to describe it instead or add
/// it by hand.
final class FoodEstimateRefusalFailure extends FoodEstimateFailure {
  /// Creates the failure; [message] defaults to plain-English copy.
  const FoodEstimateRefusalFailure({
    String message = "Couldn't estimate that one.",
    super.cause,
  }) : super(message);
}

/// The request broke the proxy's rules (`bad_request`), or this build
/// caught it first (`validateFoodEstimateRequest`): text too long, a photo
/// that isn't a JPEG or is too large, a malformed locale. A bug in this
/// build, so never retried.
final class FoodEstimateBadRequestFailure extends FoodEstimateFailure {
  /// Creates the failure; [message] defaults to plain-English copy.
  const FoodEstimateBadRequestFailure({
    String message = "That meal couldn't be sent for an estimate.",
    super.cause,
  }) : super(message);
}

/// Anything else on the proxy's side or between: a server error, the model
/// provider busy or past its deadline (`upstream_unavailable`), a malformed
/// answer or one with nothing usable in it, or attestation that kept
/// failing. Worth trying again shortly. The proxy's own errors aren't
/// counted against the day's limit; an answer this build couldn't use (a
/// `200` it couldn't read) was.
final class FoodEstimateServerFailure extends FoodEstimateFailure {
  /// Creates the failure; [message] defaults to plain-English copy.
  const FoodEstimateServerFailure({
    String message = "Couldn't estimate that just now.",
    super.cause,
  }) : super(message);
}
