import 'package:failures/failures.dart';

/// Why food couldn't be saved to, changed in, deleted from or read from
/// Apple Health: every failure a `FoodLogRepository` returns, besides a
/// `ValidationFailure` for numbers or a time Health must not be given.
/// Mapped from `health_sync`'s failures at the `food_log_data` boundary
/// (CLAUDE.md §9).
sealed class FoodLogFailure extends Failure {
  /// Creates the failure with a plain-English [message].
  const FoodLogFailure(super.message, {super.cause});
}

/// Steady isn't allowed to write food to Apple Health: the person turned it
/// off on the permission sheet or in Settings → Health. Asking again shows
/// nothing, so the screen says where to turn it on.
final class FoodLogWriteDeniedFailure extends FoodLogFailure {
  /// Creates the failure; [message] defaults to plain-English copy.
  const FoodLogWriteDeniedFailure({
    String message = 'Steady is not allowed to save food to Apple Health.',
    super.cause,
  }) : super(message);
}

/// Apple Health isn't available on this device.
final class FoodLogHealthUnavailableFailure extends FoodLogFailure {
  /// Creates the failure; [message] defaults to plain-English copy.
  const FoodLogHealthUnavailableFailure({
    String message = 'Apple Health is not available on this device.',
    super.cause,
  }) : super(message);
}

/// Apple Health refused a save, delete or read Steady was allowed to make
/// (the iPhone was locked, the store was busy or full), or the channel to
/// it failed. Trying again later may work. [message] says what was and
/// wasn't done, e.g. an edit whose new values were saved but whose old ones
/// couldn't be removed.
final class FoodLogHealthFailure extends FoodLogFailure {
  /// Creates the failure with a plain-English [message].
  const FoodLogHealthFailure(super.message, {super.cause});
}
