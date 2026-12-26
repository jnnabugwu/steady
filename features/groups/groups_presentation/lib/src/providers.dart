import 'package:checkin_domain/checkin_domain.dart';
import 'package:failures/failures.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_presentation/src/group_invite_sharer.dart';
import 'package:metrics_domain/metrics_domain.dart' show weekStartFor;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'providers.g.dart';

/// Whether this device has Groups: `false` by default, so the Mac and tests
/// that don't opt in never show them. `app/lib/providers.dart` sets it on
/// iOS only, with the repositories.
///
/// `keepAlive`: a constant for the app's lifetime (D6).
@Riverpod(keepAlive: true)
bool groupsSupportAvailable(Ref ref) => false;

/// Who the person is to Groups. Bound on iOS only
/// (`HostedGroupsMemberRepository`); reading it anywhere else throws, so
/// check [groupsSupportAvailable] first.
///
/// `keepAlive`: it runs its changes one at a time (D6).
@Riverpod(keepAlive: true)
GroupsMemberRepository groupsMemberRepository(Ref ref) =>
    throw UnimplementedError('Override groupsMemberRepositoryProvider in app/');

/// Where the agreement to what Groups shares is kept, or `null` where it
/// isn't bound, which reads as "not given". Bound on iOS only, to the
/// device-only file `groups_consent.json`.
///
/// `keepAlive`: the file store owns the queue that serialises its writes
/// (D6).
@Riverpod(keepAlive: true)
GroupsConsentRepository? groupsConsentRepository(Ref ref) => null;

/// The person's groups: seeing them, starting, joining and inviting (#410).
/// Bound on iOS only (`HostedGroupsRepository`); reading it anywhere else
/// throws, so check [groupsSupportAvailable] first.
///
/// `keepAlive`: it runs its changes one at a time (D6).
@Riverpod(keepAlive: true)
GroupsRepository groupsRepository(Ref ref) =>
    throw UnimplementedError('Override groupsRepositoryProvider in app/');

/// Looking after a group, leaving it and reporting a name (#412). Bound on
/// iOS only (`HostedGroupsManageRepository`); reading it anywhere else
/// throws, so check [groupsSupportAvailable] first.
///
/// `keepAlive`: it runs its changes one at a time (D6).
@Riverpod(keepAlive: true)
GroupsManageRepository groupsManageRepository(Ref ref) =>
    throw UnimplementedError('Override groupsManageRepositoryProvider in app/');

/// Opens the system share sheet with an invite. Tests override it, so they
/// never reach the plugin.
///
/// `keepAlive`: a constant (D6).
@Riverpod(keepAlive: true)
GroupInviteSharer groupInviteSharer(Ref ref) => shareInviteViaSystemSheet;

/// The time now, which tests pin: how long an invite still works.
///
/// `keepAlive`: a constant (D6).
@Riverpod(keepAlive: true)
DateTime Function() groupsClock(Ref ref) => DateTime.now;

/// Stones and waves (#411). Bound on iOS only (`HostedGroupsWeekRepository`);
/// reading it anywhere else throws, so check [groupsSupportAvailable] first.
///
/// `keepAlive`: cheap and stateless (D6).
@Riverpod(keepAlive: true)
GroupsWeekRepository groupsWeekRepository(Ref ref) =>
    throw UnimplementedError('Override groupsWeekRepositoryProvider in app/');

/// What this iPhone remembers about the group's week (#411): random IDs and
/// days, never a name or a stone. Bound on iOS only, to the device-only file
/// `groups_week.json`.
///
/// `keepAlive`: the file store owns the queue that serialises its writes.
@Riverpod(keepAlive: true)
GroupsWeekNotesStore groupsWeekNotesStore(Ref ref) =>
    throw UnimplementedError('Override groupsWeekNotesStoreProvider in app/');

/// The stickers they've unlocked (#474). Bound on iOS only, to the
/// device-only file `stickers.json`.
///
/// `keepAlive`: the file store owns the queue that serialises its writes.
@Riverpod(keepAlive: true)
UnlockedStickersStore unlockedStickersStore(Ref ref) =>
    throw UnimplementedError('Override unlockedStickersStoreProvider in app/');

/// The days from [from] to [to] with a stone: a full or a partial check-in,
/// as local midnights.
typedef StoneDaysReader = ResultFuture<Set<DateTime>> Function(
  DateTime from,
  DateTime to,
);

/// Reads those days in one go, for the stickers they bring (#474). The app
/// binds it to the shared store.
///
/// `keepAlive`: cheap and stateless (D6).
@Riverpod(keepAlive: true)
StoneDaysReader stoneDaysReader(Ref ref) =>
    throw UnimplementedError('Override stoneDaysReaderProvider in app/');

/// The person's own check-ins, read to send their week. Bound on iOS only,
/// to the shared store's (CLAUDE.md §9).
///
/// `keepAlive`: cheap and stateless (D6).
@Riverpod(keepAlive: true)
CheckInRepository groupsCheckInRepository(Ref ref) => throw UnimplementedError(
  'Override groupsCheckInRepositoryProvider in app/',
);

/// The day it is here, at local midnight. The app binds it to the day the
/// check-in screens use, so it moves on at midnight and on return to Steady.
///
/// `keepAlive`: one value for the whole app.
@Riverpod(keepAlive: true)
DateTime groupsToday(Ref ref) {
  final now = ref.watch(groupsClockProvider)().toLocal();
  return DateTime(now.year, now.month, now.day);
}

/// The Friday the current Friday to Thursday week started on. Changes once
/// a week, so what watches it isn't read again every midnight.
///
/// `keepAlive`: one value for the whole app.
@Riverpod(keepAlive: true)
DateTime groupsWeekStart(Ref ref) =>
    weekStartFor(ref.watch(groupsTodayProvider));
