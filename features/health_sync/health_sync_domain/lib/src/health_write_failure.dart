import 'package:failures/failures.dart';

/// Steady isn't allowed to write to Apple Health what it was asked to save
/// (weight, or food): the person turned it off on the permission sheet or
/// in Settings → Health. Asking again shows nothing, so the screen says
/// where to turn it on.
class HealthWriteDeniedFailure extends Failure {
  /// Creates the failure.
  const HealthWriteDeniedFailure([
    super.message = 'Steady is not allowed to write this to Apple Health',
  ]);
}

/// Apple Health refused a save or a delete Steady was allowed to make (the
/// device was locked, the store was busy or full). Trying again later may
/// work. [message] says what was and wasn't done, e.g. an edit whose new
/// samples were saved but whose old ones couldn't be removed.
class HealthWriteFailure extends Failure {
  /// Creates the failure.
  const HealthWriteFailure(super.message, {super.cause});
}
