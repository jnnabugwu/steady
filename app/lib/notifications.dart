/// The notification center (#480), iPhone only: a bell on Today and one list
/// of what happened. A friend waved, something changed in a group, an
/// estimate is ready, last week's recap is here.
///
/// **What happened, never what to do.** Check-in, workout, reminder and
/// Health prompts keep their own places: in here they'd be a nag with a mark
/// on it.
///
/// It keeps no history. Every item is worked out from what its feature
/// already knows, and leaves when that does ([steadyNotifications]). Only
/// which ones were seen is written down ([NotificationsSeenStore]): ids made
/// of random IDs and days, on this iPhone, never a name.
///
/// It lives in the app layer because no feature may see another's.
library;

import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:io';

import 'package:announcements_domain/announcements_domain.dart';
import 'package:announcements_presentation/announcements_presentation.dart';
import 'package:checkin_presentation/checkin_presentation.dart'
    show checkInTodayProvider;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:food_log_presentation/food_log_presentation.dart'
    show
        PendingMealStatus,
        foodLogSupportAvailableProvider,
        pendingMealsProvider;
import 'package:groups_presentation/groups_presentation.dart';
import 'package:metrics_presentation/metrics_presentation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:steady/announcements.dart';
import 'package:steady/weekly_recap_pill.dart';

part 'notifications.g.dart';

/// One thing that happened.
@immutable
sealed class SteadyNotification {
  const SteadyNotification();

  /// Stable for as long as it's the same thing, and what's written down once
  /// it's seen: never a name.
  String get id;

  /// Whether the person already met it somewhere else, so it's never new.
  bool get metElsewhere => false;
}

/// A friend waved.
final class WaveNotification extends SteadyNotification {
  /// Creates it, naming the group they share.
  const WaveNotification(this.received, {this.groupName});

  /// The wave.
  final ReceivedWave received;

  /// The first group they share, when its name is known.
  final String? groupName;

  @override
  String get id =>
      'wave:${received.wave.memberId}:${_dayKey(received.wave.day)}';

  @override
  bool get metElsewhere => received.opened;
}

/// Something changed in one of their groups.
final class GroupNoticeNotification extends SteadyNotification {
  /// Creates it.
  const GroupNoticeNotification(this.notice);

  /// What the Groups tab says too.
  final GroupNotice notice;

  @override
  String get id => switch (notice.kind) {
    // About them, whichever group is first now.
    GroupNoticeKind.nameReset => 'group:nameReset',
    final kind => 'group:${kind.name}:${notice.groupId}',
  };
}

/// A meal's estimate is back, to be checked.
final class MealReadyNotification extends SteadyNotification {
  /// Creates it.
  const MealReadyNotification({
    required this.mealId,
    required this.createdAt,
    required this.kcal,
  });

  /// The waiting meal's random id.
  final String mealId;

  /// When it was described or photographed.
  final DateTime createdAt;

  /// The estimate, not counted anywhere yet.
  final int kcal;

  @override
  String get id => 'meal:$mealId';
}

/// Last week's recap is open (Friday and Saturday).
final class RecapNotification extends SteadyNotification {
  /// Creates it for [week].
  const RecapNotification(this.week);

  /// The week it's about.
  final MetricPeriod week;

  @override
  String get id => 'recap:${_dayKey(week.start)}';
}

/// An announcement Today already showed, kept readable.
final class AnnouncementNotification extends SteadyNotification {
  /// Creates it.
  const AnnouncementNotification(this.announcement);

  /// The announcement.
  final Announcement announcement;

  @override
  String get id => 'announcement:${announcement.id}';

  @override
  bool get metElsewhere => true;
}

String _dayKey(DateTime day) =>
    '${day.year}-${'${day.month}'.padLeft(2, '0')}-'
    '${'${day.day}'.padLeft(2, '0')}';

/// Whether there's a notification center here: on the iPhone only.
///
/// `keepAlive`: a constant for the app's lifetime.
@Riverpod(keepAlive: true)
bool notificationsSupportAvailable(Ref ref) => false;

/// Everything to list now, people first: waves, then groups, meals, the
/// recap and announcements. Most of them have no time to sort by.
List<SteadyNotification> steadyNotifications(WidgetRef ref) {
  final groups =
      ref.watch(groupsSupportAvailableProvider) &&
      isGroupsConsentGiven(ref.watch(groupsConsentGivenProvider));
  final told = groups ? ref.watch(groupsNoticesProvider) : null;
  final mine = told?.mine;
  final waves = groups ? ref.watch(groupWavesProvider) : const <ReceivedWave>[];
  final meals = ref.watch(foodLogSupportAvailableProvider)
      ? ref.watch(pendingMealsProvider).value ?? const []
      : const <Never>[];
  return [
    for (final received in [
      ...waves.where((wave) => wave.isToday),
      ...waves.where((wave) => !wave.isToday),
    ])
      WaveNotification(
        received,
        groupName: switch (received.wave.groupIds.firstOrNull) {
          final id? => mine?.byId(id)?.name,
          null => null,
        },
      ),
    if (mine != null && told != null)
      for (final notice in groupNoticesFor(mine, told))
        GroupNoticeNotification(notice),
    for (final meal in meals)
      if (meal.status == PendingMealStatus.ready)
        MealReadyNotification(
          mealId: meal.id,
          createdAt: meal.meal.createdAt,
          kcal: meal.meal.estimate!.totalKcal,
        ),
    if (weeklyRecapPillShows(ref))
      RecapNotification(recapWeek(ref.watch(checkInTodayProvider))),
    for (final announcement
        in ref.watch(seenAnnouncementsProvider).value ?? const <Announcement>[])
      // The page's own invite says it, to the same people.
      if (announcement != groupsAnnouncement)
        AnnouncementNotification(announcement),
  ];
}

/// Whether the person is in a group: `null` when it isn't known yet
/// (offline since launch).
bool? inAGroup(WidgetRef ref) {
  final consent = ref.watch(groupsConsentGivenProvider);
  if (consent.isLoading) return null;
  // Nobody is in one without having agreed.
  if (!isGroupsConsentGiven(consent)) return false;
  return ref.watch(groupsNoticesProvider).mine?.groups.isNotEmpty;
}

/// Whether the bell carries its mark: something in the list hasn't been seen.
/// Not before it's known what was.
bool hasNewNotifications(WidgetRef ref) {
  final seen = ref.watch(notificationsSeenProvider).value;
  return seen != null &&
      steadyNotifications(ref)
          .any((item) => !item.metElsewhere && !seen.contains(item.id));
}

/// Which notifications this iPhone has shown, by id.
///
/// `keepAlive`: app-scoped, so what was seen stays seen for this run even
/// when it couldn't be written.
@Riverpod(keepAlive: true)
class NotificationsSeen extends _$NotificationsSeen {
  @override
  Future<Set<String>> build() =>
      ref.watch(notificationsSeenStoreProvider).read();

  /// Domain event: NotificationsSeen.
  Future<void> markNotificationsSeen(Set<String> ids) async {
    final before = await future;
    if (!ref.mounted) return;
    final now = {...state.value ?? before, ...ids};
    if (now.length == (state.value ?? before).length) return;
    state = AsyncData(now);
    await ref.read(notificationsSeenStoreProvider).write(now);
  }
}

/// Where the seen ids are kept. In memory by default; `main.dart` binds a
/// [FileNotificationsSeenStore] on [notificationsSeenFile].
///
/// `keepAlive`: cheap; the file store owns the queue its writes wait in.
@Riverpod(keepAlive: true)
NotificationsSeenStore notificationsSeenStore(Ref ref) =>
    InMemoryNotificationsSeenStore();

/// Which notifications were seen, kept on this device only.
abstract interface class NotificationsSeenStore {
  /// The ids, oldest first. None when missing or unreadable.
  Future<Set<String>> read();

  /// Replaces them with [ids].
  Future<void> write(Set<String> ids);
}

/// Keeps them in memory: the default, so tests touch no disk.
class InMemoryNotificationsSeenStore implements NotificationsSeenStore {
  /// The ids.
  Set<String> ids = {};

  @override
  Future<Set<String>> read() async => ids;

  @override
  Future<void> write(Set<String> ids) async => this.ids = ids;
}

/// The device-only file: `notifications_seen.json` in the application support
/// directory, next to `announcements.json`.
Future<File> notificationsSeenFile() async => File(
  '${(await getApplicationSupportDirectory()).path}/notifications_seen.json',
);

/// `{"version": 1, "seen": [id, ...]}`, never in iCloud. A failure to read or
/// write is logged, by its type alone, and treated as nothing seen: the worst
/// case is the bell's mark coming back.
class FileNotificationsSeenStore implements NotificationsSeenStore {
  /// Creates the store; [locate] finds the file.
  FileNotificationsSeenStore(this.locate);

  /// Finds the file.
  final Future<File> Function() locate;

  /// The most kept. Far more than can be listed at once, so what falls off
  /// left the list long ago.
  static const int limit = 200;

  Future<void> _queue = Future<void>.value();

  @override
  Future<Set<String>> read() async {
    try {
      final file = await locate();
      if (!file.existsSync()) return {};
      if (jsonDecode(await file.readAsString()) case {
        'seen': final List<Object?> ids,
      }) {
        return {...ids.whereType<String>()};
      }
    } on Object catch (error) {
      _log('Reading', error);
    }
    return {};
  }

  @override
  Future<void> write(Set<String> ids) => _queue = _queue.then((_) async {
    try {
      final file = await locate();
      await file.parent.create(recursive: true);
      final tmp = File('${file.path}.tmp');
      await tmp.writeAsString(
        jsonEncode({
          'version': 1,
          'seen': [...ids.skip(ids.length > limit ? ids.length - limit : 0)],
        }),
        flush: true,
      );
      await tmp.rename(file.path);
    } on Object catch (error) {
      _log('Saving', error);
    }
  });

  static void _log(String what, Object error) => developer.log(
    '$what the seen notifications failed: ${error.runtimeType}',
    name: 'steady',
  );
}
