import 'package:failures/failures.dart';

/// What iOS says about the camera or the microphone.
enum DancePermission {
  /// Never asked.
  notDetermined,

  /// Off for Steady.
  denied,

  /// Not allowed on this iPhone at all (Screen Time, a profile).
  restricted,

  /// On.
  allowed,
}

/// Both permissions, and whether this screen's question was ever asked.
typedef DancePermissions = ({
  DancePermission camera,
  DancePermission microphone,
  bool asked,
});

/// The camera and microphone permissions.
abstract interface class DanceCameraPermissions {
  /// Reads both. Never asks.
  ResultFuture<DancePermissions> status();

  /// Asks iOS for the camera, and records that Steady asked.
  ResultFuture<DancePermission> requestCamera();

  /// Asks iOS for the microphone.
  ResultFuture<DancePermission> requestMicrophone();
}
