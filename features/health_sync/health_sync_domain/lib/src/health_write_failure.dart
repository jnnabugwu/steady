import 'package:failures/failures.dart';

/// Steady isn't allowed to write weight to Apple Health: the person turned
/// it off on the permission sheet or in Settings → Health. Asking again
/// shows nothing, so the screen says where to turn it on.
class HealthWriteDeniedFailure extends Failure {
  /// Creates the failure.
  const HealthWriteDeniedFailure([
    super.message = 'Steady is not allowed to write weight to Apple Health',
  ]);
}
