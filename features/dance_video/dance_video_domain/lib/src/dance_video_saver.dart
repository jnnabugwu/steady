import 'package:failures/failures.dart';

/// The answer to a save: whether it's `saved` (`false` when Steady may not
/// add to Photos), and whether iOS `asked` for that just now.
typedef DanceSaveOutcome = ({bool saved, bool asked});

/// Adds a video to the photo library, with add-only access.
// One method, but an interface: the data layer implements it.
abstract interface class DanceVideoSaver {
  /// Saves the video at [path].
  ResultFuture<DanceSaveOutcome> save(String path);
}
