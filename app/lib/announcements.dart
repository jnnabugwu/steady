/// Steady's in-app announcements: what each says, who it's for, and where
/// its button goes. Shown on Today in the tortoise's box
/// (`AnnouncementBox`, `features/announcements`), once per device.
///
/// **Adding one** (it ships with the release that brings the feature):
/// 1. Add an `Announcement` with a new id, `yyyy-MM-<what>`. Never reuse
///    or rename an id: the seen record keeps ids forever.
/// 2. Put it in [steadyAnnouncements] with its rule. Newest first, so
///    the newest relevant one shows; the rest wait their turn.
/// 3. Say where its button goes in [openAnnouncement], or leave out its
///    `actionLabel` when it only says something (one "Got it" button).
/// 4. The notification center opens it again in a sheet, away from Today:
///    write a body that reads right in both, and give one with no button on
///    Today its way there in [announcementSheetAction].
///
/// Keep the copy calm (CLAUDE.md §1, no hype, no streaks), and keep the
/// rule tight: someone who already uses the feature shouldn't be told
/// about it. Old announcements can be deleted once most people have seen
/// them; a deleted id that was seen changes nothing.
library;

import 'package:announcements_domain/announcements_domain.dart';
import 'package:checkin_presentation/checkin_presentation.dart'
    show
        checkInClockProvider,
        promiseRepositoryProvider,
        promiseSupportAvailableProvider;
import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart'
    show ProviderListenableSelect;
import 'package:food_log_presentation/food_log_presentation.dart'
    show foodLogRepositoryProvider, foodLogSupportAvailableProvider;
import 'package:groups_domain/groups_domain.dart' show GroupsConsent;
import 'package:groups_presentation/groups_presentation.dart'
    show
        groupsConsentRepositoryProvider,
        groupsMemberRepositoryProvider,
        groupsNoticesProvider,
        groupsSupportAvailableProvider;
import 'package:metrics_domain/metrics_domain.dart' show weekStartFor;
import 'package:onboarding_domain/onboarding_domain.dart';
import 'package:onboarding_presentation/onboarding_presentation.dart'
    show onboardingRepositoryProvider;
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:steady/providers.dart';

/// Food logging (#235): Steady is the food log, from the + beside the
/// tab bar. It names the + sheet's ways in: describing, Snap a photo
/// (#230), Scan a barcode (#238) and Search foods (#285). Steady competes
/// with other food trackers (2026-12-12), so it no longer tells Cal AI
/// users they needn't log here.
const foodLogAnnouncement = Announcement(
  id: '2026-12-food-log',
  title: 'Log food right here',
  body:
      'Tap + to describe a meal, snap a photo, scan a barcode or search for '
      'a food. It goes into Apple Health, so Today counts it.',
  actionLabel: 'Try it',
);

/// Groups (#415), said by Charles: what one is, and what friends never see.
const groupsAnnouncement = Announcement(
  id: '2026-12-groups',
  title: 'Stack with friends',
  body:
      'Start a small group and see each other’s stones for the week. Just '
      'the stones: never your food, your weight or the words of your promise.',
  actionLabel: 'See Groups',
  signedBy: 'Charles',
);

/// What a group sees has changed (#470): for someone in Groups who agreed to
/// an earlier version, whose groups are paused until they agree again. Its
/// words are [GroupsConsent.changed]'s, shorter, and a later version of the
/// consent needs a new id, so everyone it pauses is told.
const groupsChangedAnnouncement = Announcement(
  id: '2026-12-groups-shared',
  title: 'What your group sees has changed',
  body:
      'Friends now see the whole week you join in, and a wave can carry a '
      'line or a sticker. Nothing goes to your group until you agree.',
  actionLabel: "See what's shared",
);

/// The cozy pack (#475), said by Charles to people in a group. It has no
/// button on Today: the stickers come by themselves, and nothing counts down
/// to them.
const cozyPackAnnouncement = Announcement(
  id: '2026-12-cozy-pack',
  title: 'Something cozy',
  body:
      'Every seven stones bring a sticker to send with a wave, however long '
      'they take. Five cozy ones now come after the others.',
  signedBy: 'Charles',
);

/// The weekly promise (#400), said by Charles: what a stone means once
/// there's a promise (until then Today asks how the day went). It has no
/// button of its own there, since Today has "Make a promise".
const promiseAnnouncement = Announcement(
  id: '2026-12-promise',
  title: 'One promise a week',
  body:
      'Make a small promise on Today, and this week’s stones stand for '
      'that, not food logging. Every answer stacks: accountability without '
      'the guilt.',
  signedBy: 'Charles',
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
  final promises = ref.read(promiseSupportAvailableProvider)
      ? ref.read(promiseRepositoryProvider)
      : null;
  final groups = ref.read(groupsSupportAvailableProvider)
      ? ref.read(groupsMemberRepositoryProvider)
      : null;
  final groupsConsent = groups == null
      ? null
      : ref.read(groupsConsentRepositoryProvider);
  // Watched: it's known once the launch's read of their groups is back, so
  // this asks the server for nothing.
  final inAGroup =
      groups != null &&
      ref.watch(
        groupsNoticesProvider.select(
          (notices) => notices.mine?.groups.isNotEmpty ?? false,
        ),
      );
  final week = weekStartFor(ref.read(checkInClockProvider)().toLocal());
  final foodLog = ref.read(foodLogSupportAvailableProvider)
      ? ref.read(foodLogRepositoryProvider)
      : null;

  if (onboarding != null) {
    final done = switch (await onboarding.read()) {
      Ok(:final value) => value.completed,
      Err(failure: OnboardingUnreadableFailure()) => true,
      Err() => false,
    };
    if (!done) return const [];
  }
  final member = await groups?.memberId();
  return [
    // For people whose groups are paused until they agree again.
    if (member case Ok(value: _?))
      if (await groupsConsent?.readAgreedVersion() case Ok(:final value)
          when GroupsConsent.isOutdated(value))
        groupsChangedAnnouncement,
    if (inAGroup) cozyPackAnnouncement,
    // For people who have never been in a group. Read from this iPhone's
    // Keychain: nothing is sent.
    if (member case Ok(value: null)) groupsAnnouncement,
    // For people with no promise this week.
    if (promises != null)
      if (await promises.promiseFor(week) case Ok(value: null))
        promiseAnnouncement,
    // For people who haven't logged food in Steady yet: whether Steady
    // has written any food to Apple Health, on any day.
    if (foodLog != null)
      if (await foodLog.hasLoggedFood() case Ok(value: false))
        foodLogAnnouncement,
  ];
}

/// Where an announcement's button goes.
enum AnnouncementDestination {
  /// The + sheet, where food logging starts.
  addSheet,

  /// The Groups tab, where a group is started or joined.
  groups,

  /// What Groups shares, to agree to again.
  groupsConsent,

  /// Today, where a promise is made.
  today,
}

/// Where [announcement]'s button goes, on Today or in the notification
/// center's sheet, or `null` for one with no button in either or one this
/// build doesn't know (nothing happens; it's already recorded as seen).
AnnouncementDestination? openAnnouncement(Announcement announcement) =>
    switch (announcement.id) {
      _ when announcement.id == foodLogAnnouncement.id =>
        AnnouncementDestination.addSheet,
      _ when announcement.id == groupsAnnouncement.id =>
        AnnouncementDestination.groups,
      _ when announcement.id == groupsChangedAnnouncement.id =>
        AnnouncementDestination.groupsConsent,
      _ when announcement.id == cozyPackAnnouncement.id =>
        AnnouncementDestination.groups,
      _ when announcement.id == promiseAnnouncement.id =>
        AnnouncementDestination.today,
      _ => null,
    };

/// What the button says when [announcement] is read again from the
/// notification center, or `null` for only "Got it". Its own `actionLabel`,
/// or a way to what it's about for one that needs none on Today.
String? announcementSheetAction(Announcement announcement) =>
    switch (announcement.id) {
      _ when announcement.id == cozyPackAnnouncement.id => 'See Groups',
      _ when announcement.id == promiseAnnouncement.id => 'Go to Today',
      _ => announcement.actionLabel,
    };
