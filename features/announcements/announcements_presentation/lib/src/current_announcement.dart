import 'dart:async';

import 'package:announcements_domain/announcements_domain.dart';
import 'package:announcements_presentation/src/providers.dart';
import 'package:failures/failures.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'current_announcement.g.dart';

/// The announcement Today shows now, or `null` for none: the first of
/// [announcementCandidatesProvider] this device hasn't seen.
///
/// Anything that fails (the candidates, the seen record) is no
/// announcement: it's never worth an error on Today.
///
/// `keepAlive`: once dismissed it stays gone for the session even if the
/// seen record couldn't be written; it's re-read on the next launch.
@Riverpod(keepAlive: true)
class CurrentAnnouncement extends _$CurrentAnnouncement {
  @override
  Future<Announcement?> build() async {
    final List<Announcement> candidates;
    try {
      candidates = await ref.watch(announcementCandidatesProvider.future);
    } on Object {
      return null;
    }
    if (candidates.isEmpty) return null;
    return switch (await ref.watch(announcementRepositoryProvider).seen()) {
      Ok(:final value) => nextAnnouncement(candidates, value),
      Err() => null,
    };
  }

  /// Domain event: AnnouncementDismissed ("Not now").
  ///
  /// Hides it at once and records it as seen, so it doesn't come back.
  Future<void> dismissAnnouncement() => _markSeen();

  /// Domain event: AnnouncementOpened (its action button).
  ///
  /// Hides and records it like a dismissal, and returns it so the caller
  /// can go where it points; `null` if there was none.
  Future<Announcement?> openAnnouncement() async {
    final announcement = state.value;
    await _markSeen();
    return announcement;
  }

  Future<void> _markSeen() async {
    final announcement = state.value;
    if (announcement == null) return;
    state = const AsyncData(null);
    // A failed write only means it may show again next launch.
    await ref.read(announcementRepositoryProvider).markSeen(announcement.id);
  }
}
