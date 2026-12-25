import 'package:failures/failures.dart';
import 'package:groups_domain/groups_domain.dart';

/// Where this person's invite codes are kept, so the same code can be shown
/// again: the server sends one once and keeps only a hash of it. Failures
/// are [GroupsStorageFailure]s.
abstract interface class GroupInviteStore {
  /// The codes kept, one per group at most. Some may have stopped working:
  /// only the server knows.
  ResultFuture<List<GroupInvite>> read();

  /// Keeps [invites] in place of any others.
  ResultFuture<Unit> write(List<GroupInvite> invites);

  /// Forgets them all. None is fine.
  ResultFuture<Unit> clear();
}
