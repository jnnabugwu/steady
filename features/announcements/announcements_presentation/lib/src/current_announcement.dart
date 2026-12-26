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
/// `keepAlive`: app-scoped. Once dismissed it stays gone for the session
/// even if the seen record couldn't be written
/// ([AnnouncementsSeenThisSession]); a relaunch re-reads the record.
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
    final thisSession = ref.read(announcementsSeenThisSessionProvider);
    return switch (await ref.watch(announcementRepositoryProvider).seen()) {
      Ok(:final value) => nextAnnouncement(candidates, {
        ...value,
        ...thisSession,
      }),
      Err() => null,
    };
  }

  /// Domain event: AnnouncementDismissed ("Not now" or "Got it").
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
    ref
        .read(announcementsSeenThisSessionProvider.notifier)
        .recordAnnouncementSeen(announcement.id);
    state = const AsyncData(null);
    // A failed write only means it may show again next launch.
    await ref.read(announcementRepositoryProvider).markSeen(announcement.id);
  }
}

/// The announcements for this person that were already shown on Today, in
/// the app's order: the notification center keeps them readable (#480).
/// None when either can't be read.
@riverpod
Future<List<Announcement>> seenAnnouncements(Ref ref) async {
  final thisSession = ref.watch(announcementsSeenThisSessionProvider);
  final List<Announcement> candidates;
  try {
    candidates = await ref.watch(announcementCandidatesProvider.future);
  } on Object {
    return const [];
  }
  if (candidates.isEmpty || !ref.mounted) return const [];
  final stored = switch (await ref
      .read(announcementRepositoryProvider)
      .seen()) {
    Ok(:final value) => value,
    Err() => const <String>{},
  };
  return [
    for (final announcement in candidates)
      if (stored.contains(announcement.id) ||
          thisSession.contains(announcement.id))
        announcement,
  ];
}

/// Announcements dismissed or opened this session, so one whose seen
/// record couldn't be written doesn't come back when the candidates are
/// read again (on resume, after onboarding, after a reminder change).
///
/// `keepAlive`: for the session; in memory only.
@Riverpod(keepAlive: true)
class AnnouncementsSeenThisSession extends _$AnnouncementsSeenThisSession {
  @override
  Set<String> build() => const {};

  /// Domain event: AnnouncementSeen.
  void recordAnnouncementSeen(String id) => state = {...state, id};
}
