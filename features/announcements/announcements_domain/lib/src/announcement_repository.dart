import 'package:failures/failures.dart';

/// Which announcements this device has seen (dismissed or opened). Kept on
/// the device only: an announcement is about this phone's app.
abstract class AnnouncementRepository {
  /// The ids seen so far. None before the first.
  ResultFuture<Set<String>> seen();

  /// Records [id] as seen, so it never shows again here.
  ResultFuture<Unit> markSeen(String id);
}

/// The seen record couldn't be read or written.
class AnnouncementStorageFailure extends Failure {
  /// Creates an [AnnouncementStorageFailure].
  const AnnouncementStorageFailure(super.message, {super.cause});
}
