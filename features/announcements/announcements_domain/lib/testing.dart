/// An in-memory [AnnouncementRepository], for tests.
library;

import 'package:announcements_domain/announcements_domain.dart';
import 'package:failures/failures.dart';

/// Seen ids in memory.
class InMemoryAnnouncementRepository implements AnnouncementRepository {
  /// Creates a store that has seen [seenIds].
  InMemoryAnnouncementRepository([Set<String>? seenIds])
    : seenIds = {...?seenIds};

  /// The ids seen.
  final Set<String> seenIds;

  /// When set, every call fails with it.
  Failure? failWith;

  @override
  ResultFuture<Set<String>> seen() async =>
      failWith != null ? Err(failWith!) : Ok({...seenIds});

  @override
  ResultFuture<Unit> markSeen(String id) async {
    if (failWith != null) return Err(failWith!);
    seenIds.add(id);
    return const Ok(unit);
  }
}
