import 'package:groups_domain/groups_domain.dart';
import 'package:groups_presentation/src/group_invite_sharer.dart';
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
