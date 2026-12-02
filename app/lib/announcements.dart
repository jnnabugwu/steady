/// Steady's in-app announcements: what each says, who it's for, and where
/// its button goes. Shown on Today in the tortoise's box
/// (`AnnouncementBox`, `features/announcements`), once per device.
///
/// **Adding one** (it ships with the release that brings the feature):
/// 1. Add an `Announcement` with a new id, `yyyy-MM-<what>`. Never reuse
///    or rename an id: the seen record keeps ids forever.
/// 2. Put it in [steadyAnnouncements] with its rule. Newest first, so
///    the newest relevant one shows; the rest wait their turn.
/// 3. Say where its button goes in [openAnnouncement].
///
/// Keep the copy calm (CLAUDE.md §1, no hype, no streaks), and keep the
/// rule tight: someone who already uses the feature shouldn't be told
/// about it. Old announcements can be deleted once most people have seen
/// them; a deleted id that was seen changes nothing.
library;

import 'package:announcements_domain/announcements_domain.dart';
import 'package:failures/failures.dart';
import 'package:onboarding_domain/onboarding_domain.dart';
import 'package:onboarding_presentation/onboarding_presentation.dart'
    show onboardingRepositoryProvider;
import 'package:reminder_presentation/reminder_presentation.dart'
    show reminderSettingsRepositoryProvider, reminderSupportAvailableProvider;
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:steady/providers.dart';

/// The check-in reminder (#211): answered from the lock screen.
const checkInReminderAnnouncement = Announcement(
  id: '2026-12-checkin-reminder',
  title: 'Check in from your lock screen',
  body:
      'Turn on an evening reminder. Press and hold it to answer Logged '
      'fully, Partial or Skipped, without opening Steady.',
  actionLabel: 'Set it up',
);

/// The announcements for this person, newest first. Bound to
/// `announcementCandidatesProvider` on iOS (`providers.dart`).
///
/// None until onboarding is done (Today shows under it for a moment on a
/// first launch). Anything that can't be read leaves that one out.
Future<List<Announcement>> steadyAnnouncements(Ref ref) async {
  // Everything from `ref` before the first await: the provider can be
  // disposed while the files are read.
  final onboarding = ref.read(onboardingSupportAvailableProvider)
      ? ref.read(onboardingRepositoryProvider)
      : null;
  final reminders = ref.read(reminderSupportAvailableProvider)
      ? ref.read(reminderSettingsRepositoryProvider)
      : null;

  if (onboarding != null) {
    final done = switch (await onboarding.read()) {
      Ok(:final value) => value.completed,
      Err(failure: OnboardingUnreadableFailure()) => true,
      Err() => false,
    };
    if (!done) return const [];
  }
  return [
    // For people who haven't turned the reminder on.
    if (reminders != null)
      if (await reminders.read() case Ok(value: final settings)
          when !settings.enabled)
        checkInReminderAnnouncement,
  ];
}

/// Where an announcement's button goes.
enum AnnouncementDestination {
  /// Settings, where the check-in reminder's card is.
  settings,
}

/// Where [announcement]'s button goes, or `null` for one this build
/// doesn't know (nothing happens; it's already recorded as seen).
AnnouncementDestination? openAnnouncement(Announcement announcement) =>
    switch (announcement.id) {
      _ when announcement.id == checkInReminderAnnouncement.id =>
        AnnouncementDestination.settings,
      _ => null,
    };
