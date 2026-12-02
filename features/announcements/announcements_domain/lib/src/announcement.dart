import 'package:flutter/foundation.dart';

/// Something new in Steady, said once on Today in the tortoise's box.
///
/// Announcements ship in the app with the release that brings the thing
/// they announce, so there's no server and nothing is fetched. The app
/// lists them (`app/lib/announcements.dart`) with a rule for who each is
/// for, and says what [actionLabel] does.
///
/// A value class (fields compared, not identity), hand-written: no
/// codegen needed for four strings.
@immutable
class Announcement {
  /// Creates an announcement.
  const Announcement({
    required this.id,
    required this.title,
    required this.body,
    required this.actionLabel,
  });

  /// Stable and unique, never reused: the seen record keeps it forever.
  /// By convention `yyyy-MM-<what>`, e.g. `2026-12-checkin-reminder`.
  final String id;

  /// One short line.
  final String title;

  /// A sentence or two: what it is and why it helps. Calm, no hype.
  final String body;

  /// The button that goes to it ("Set it up").
  final String actionLabel;

  @override
  bool operator ==(Object other) =>
      other is Announcement &&
      other.id == id &&
      other.title == title &&
      other.body == body &&
      other.actionLabel == actionLabel;

  @override
  int get hashCode => Object.hash(id, title, body, actionLabel);
}

/// The announcement to show: the first of [candidates] not in [seen], or
/// `null`. [candidates] are already only the ones for this person, in the
/// app's order; one shows at a time.
Announcement? nextAnnouncement(
  List<Announcement> candidates,
  Set<String> seen,
) {
  for (final announcement in candidates) {
    if (!seen.contains(announcement.id)) return announcement;
  }
  return null;
}
