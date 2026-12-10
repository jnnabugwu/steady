import 'package:health_sync_domain/src/health_authorization_status.dart';

/// Whether Steady may write a kind of data (weight, or food) to Apple
/// Health.
///
/// Unlike reading ([HealthAuthorizationStatus]), HealthKit does tell an app
/// whether it may write a type, so this has an answer for each case.
enum HealthWriteStatus {
  /// Health isn't available on this device.
  unavailable,

  /// The permission sheet hasn't asked about writing it yet (for food: at
  /// least one of the four types hasn't been asked about).
  notDetermined,

  /// The person let Steady write it.
  allowed,

  /// The person turned writing it off. Only Settings → Health → Data
  /// Access & Devices → Steady can turn it back on; asking again shows
  /// nothing.
  denied,
}
