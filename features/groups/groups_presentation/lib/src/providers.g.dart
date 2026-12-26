// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Whether this device has Groups: `false` by default, so the Mac and tests
/// that don't opt in never show them. `app/lib/providers.dart` sets it on
/// iOS only, with the repositories.
///
/// `keepAlive`: a constant for the app's lifetime (D6).

@ProviderFor(groupsSupportAvailable)
final groupsSupportAvailableProvider = GroupsSupportAvailableProvider._();

/// Whether this device has Groups: `false` by default, so the Mac and tests
/// that don't opt in never show them. `app/lib/providers.dart` sets it on
/// iOS only, with the repositories.
///
/// `keepAlive`: a constant for the app's lifetime (D6).

final class GroupsSupportAvailableProvider
    extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// Whether this device has Groups: `false` by default, so the Mac and tests
  /// that don't opt in never show them. `app/lib/providers.dart` sets it on
  /// iOS only, with the repositories.
  ///
  /// `keepAlive`: a constant for the app's lifetime (D6).
  GroupsSupportAvailableProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'groupsSupportAvailableProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$groupsSupportAvailableHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return groupsSupportAvailable(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$groupsSupportAvailableHash() =>
    r'91b79a618e7380d91d4de77b5a5690529b378a1c';

/// Who the person is to Groups. Bound on iOS only
/// (`HostedGroupsMemberRepository`); reading it anywhere else throws, so
/// check [groupsSupportAvailable] first.
///
/// `keepAlive`: it runs its changes one at a time (D6).

@ProviderFor(groupsMemberRepository)
final groupsMemberRepositoryProvider = GroupsMemberRepositoryProvider._();

/// Who the person is to Groups. Bound on iOS only
/// (`HostedGroupsMemberRepository`); reading it anywhere else throws, so
/// check [groupsSupportAvailable] first.
///
/// `keepAlive`: it runs its changes one at a time (D6).

final class GroupsMemberRepositoryProvider
    extends
        $FunctionalProvider<
          GroupsMemberRepository,
          GroupsMemberRepository,
          GroupsMemberRepository
        >
    with $Provider<GroupsMemberRepository> {
  /// Who the person is to Groups. Bound on iOS only
  /// (`HostedGroupsMemberRepository`); reading it anywhere else throws, so
  /// check [groupsSupportAvailable] first.
  ///
  /// `keepAlive`: it runs its changes one at a time (D6).
  GroupsMemberRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'groupsMemberRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$groupsMemberRepositoryHash();

  @$internal
  @override
  $ProviderElement<GroupsMemberRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  GroupsMemberRepository create(Ref ref) {
    return groupsMemberRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(GroupsMemberRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<GroupsMemberRepository>(value),
    );
  }
}

String _$groupsMemberRepositoryHash() =>
    r'd0d53458faade902183fb4c03ad5d6f577b095c1';

/// Where the agreement to what Groups shares is kept, or `null` where it
/// isn't bound, which reads as "not given". Bound on iOS only, to the
/// device-only file `groups_consent.json`.
///
/// `keepAlive`: the file store owns the queue that serialises its writes
/// (D6).

@ProviderFor(groupsConsentRepository)
final groupsConsentRepositoryProvider = GroupsConsentRepositoryProvider._();

/// Where the agreement to what Groups shares is kept, or `null` where it
/// isn't bound, which reads as "not given". Bound on iOS only, to the
/// device-only file `groups_consent.json`.
///
/// `keepAlive`: the file store owns the queue that serialises its writes
/// (D6).

final class GroupsConsentRepositoryProvider
    extends
        $FunctionalProvider<
          GroupsConsentRepository?,
          GroupsConsentRepository?,
          GroupsConsentRepository?
        >
    with $Provider<GroupsConsentRepository?> {
  /// Where the agreement to what Groups shares is kept, or `null` where it
  /// isn't bound, which reads as "not given". Bound on iOS only, to the
  /// device-only file `groups_consent.json`.
  ///
  /// `keepAlive`: the file store owns the queue that serialises its writes
  /// (D6).
  GroupsConsentRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'groupsConsentRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$groupsConsentRepositoryHash();

  @$internal
  @override
  $ProviderElement<GroupsConsentRepository?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  GroupsConsentRepository? create(Ref ref) {
    return groupsConsentRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(GroupsConsentRepository? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<GroupsConsentRepository?>(value),
    );
  }
}

String _$groupsConsentRepositoryHash() =>
    r'ed2d4a501de6b25373c949317c478e8d6a9973dd';

/// The person's groups: seeing them, starting, joining and inviting (#410).
/// Bound on iOS only (`HostedGroupsRepository`); reading it anywhere else
/// throws, so check [groupsSupportAvailable] first.
///
/// `keepAlive`: it runs its changes one at a time (D6).

@ProviderFor(groupsRepository)
final groupsRepositoryProvider = GroupsRepositoryProvider._();

/// The person's groups: seeing them, starting, joining and inviting (#410).
/// Bound on iOS only (`HostedGroupsRepository`); reading it anywhere else
/// throws, so check [groupsSupportAvailable] first.
///
/// `keepAlive`: it runs its changes one at a time (D6).

final class GroupsRepositoryProvider
    extends
        $FunctionalProvider<
          GroupsRepository,
          GroupsRepository,
          GroupsRepository
        >
    with $Provider<GroupsRepository> {
  /// The person's groups: seeing them, starting, joining and inviting (#410).
  /// Bound on iOS only (`HostedGroupsRepository`); reading it anywhere else
  /// throws, so check [groupsSupportAvailable] first.
  ///
  /// `keepAlive`: it runs its changes one at a time (D6).
  GroupsRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'groupsRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$groupsRepositoryHash();

  @$internal
  @override
  $ProviderElement<GroupsRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  GroupsRepository create(Ref ref) {
    return groupsRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(GroupsRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<GroupsRepository>(value),
    );
  }
}

String _$groupsRepositoryHash() => r'a9aaf7a5057049c8d18cbc00c74be1ac7c33c6f8';

/// Looking after a group, leaving it and reporting a name (#412). Bound on
/// iOS only (`HostedGroupsManageRepository`); reading it anywhere else
/// throws, so check [groupsSupportAvailable] first.
///
/// `keepAlive`: it runs its changes one at a time (D6).

@ProviderFor(groupsManageRepository)
final groupsManageRepositoryProvider = GroupsManageRepositoryProvider._();

/// Looking after a group, leaving it and reporting a name (#412). Bound on
/// iOS only (`HostedGroupsManageRepository`); reading it anywhere else
/// throws, so check [groupsSupportAvailable] first.
///
/// `keepAlive`: it runs its changes one at a time (D6).

final class GroupsManageRepositoryProvider
    extends
        $FunctionalProvider<
          GroupsManageRepository,
          GroupsManageRepository,
          GroupsManageRepository
        >
    with $Provider<GroupsManageRepository> {
  /// Looking after a group, leaving it and reporting a name (#412). Bound on
  /// iOS only (`HostedGroupsManageRepository`); reading it anywhere else
  /// throws, so check [groupsSupportAvailable] first.
  ///
  /// `keepAlive`: it runs its changes one at a time (D6).
  GroupsManageRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'groupsManageRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$groupsManageRepositoryHash();

  @$internal
  @override
  $ProviderElement<GroupsManageRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  GroupsManageRepository create(Ref ref) {
    return groupsManageRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(GroupsManageRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<GroupsManageRepository>(value),
    );
  }
}

String _$groupsManageRepositoryHash() =>
    r'711076cc5e4010d7f47ca3397b08c61a0894f4a5';

/// Opens the system share sheet with an invite. Tests override it, so they
/// never reach the plugin.
///
/// `keepAlive`: a constant (D6).

@ProviderFor(groupInviteSharer)
final groupInviteSharerProvider = GroupInviteSharerProvider._();

/// Opens the system share sheet with an invite. Tests override it, so they
/// never reach the plugin.
///
/// `keepAlive`: a constant (D6).

final class GroupInviteSharerProvider
    extends
        $FunctionalProvider<
          GroupInviteSharer,
          GroupInviteSharer,
          GroupInviteSharer
        >
    with $Provider<GroupInviteSharer> {
  /// Opens the system share sheet with an invite. Tests override it, so they
  /// never reach the plugin.
  ///
  /// `keepAlive`: a constant (D6).
  GroupInviteSharerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'groupInviteSharerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$groupInviteSharerHash();

  @$internal
  @override
  $ProviderElement<GroupInviteSharer> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  GroupInviteSharer create(Ref ref) {
    return groupInviteSharer(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(GroupInviteSharer value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<GroupInviteSharer>(value),
    );
  }
}

String _$groupInviteSharerHash() => r'0f922185630a418592ba946a1333ec2f2ee0e4b9';

/// The time now, which tests pin: how long an invite still works.
///
/// `keepAlive`: a constant (D6).

@ProviderFor(groupsClock)
final groupsClockProvider = GroupsClockProvider._();

/// The time now, which tests pin: how long an invite still works.
///
/// `keepAlive`: a constant (D6).

final class GroupsClockProvider
    extends
        $FunctionalProvider<
          DateTime Function(),
          DateTime Function(),
          DateTime Function()
        >
    with $Provider<DateTime Function()> {
  /// The time now, which tests pin: how long an invite still works.
  ///
  /// `keepAlive`: a constant (D6).
  GroupsClockProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'groupsClockProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$groupsClockHash();

  @$internal
  @override
  $ProviderElement<DateTime Function()> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  DateTime Function() create(Ref ref) {
    return groupsClock(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DateTime Function() value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DateTime Function()>(value),
    );
  }
}

String _$groupsClockHash() => r'93f080c5d9c0f0326d800d44c489f686683826df';

/// Stones and waves (#411). Bound on iOS only (`HostedGroupsWeekRepository`);
/// reading it anywhere else throws, so check [groupsSupportAvailable] first.
///
/// `keepAlive`: cheap and stateless (D6).

@ProviderFor(groupsWeekRepository)
final groupsWeekRepositoryProvider = GroupsWeekRepositoryProvider._();

/// Stones and waves (#411). Bound on iOS only (`HostedGroupsWeekRepository`);
/// reading it anywhere else throws, so check [groupsSupportAvailable] first.
///
/// `keepAlive`: cheap and stateless (D6).

final class GroupsWeekRepositoryProvider
    extends
        $FunctionalProvider<
          GroupsWeekRepository,
          GroupsWeekRepository,
          GroupsWeekRepository
        >
    with $Provider<GroupsWeekRepository> {
  /// Stones and waves (#411). Bound on iOS only (`HostedGroupsWeekRepository`);
  /// reading it anywhere else throws, so check [groupsSupportAvailable] first.
  ///
  /// `keepAlive`: cheap and stateless (D6).
  GroupsWeekRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'groupsWeekRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$groupsWeekRepositoryHash();

  @$internal
  @override
  $ProviderElement<GroupsWeekRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  GroupsWeekRepository create(Ref ref) {
    return groupsWeekRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(GroupsWeekRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<GroupsWeekRepository>(value),
    );
  }
}

String _$groupsWeekRepositoryHash() =>
    r'1d1693de7f52dfc56fa8d121608d782a2ea87327';

/// What this iPhone remembers about the group's week (#411): random IDs and
/// days, never a name or a stone. Bound on iOS only, to the device-only file
/// `groups_week.json`.
///
/// `keepAlive`: the file store owns the queue that serialises its writes.

@ProviderFor(groupsWeekNotesStore)
final groupsWeekNotesStoreProvider = GroupsWeekNotesStoreProvider._();

/// What this iPhone remembers about the group's week (#411): random IDs and
/// days, never a name or a stone. Bound on iOS only, to the device-only file
/// `groups_week.json`.
///
/// `keepAlive`: the file store owns the queue that serialises its writes.

final class GroupsWeekNotesStoreProvider
    extends
        $FunctionalProvider<
          GroupsWeekNotesStore,
          GroupsWeekNotesStore,
          GroupsWeekNotesStore
        >
    with $Provider<GroupsWeekNotesStore> {
  /// What this iPhone remembers about the group's week (#411): random IDs and
  /// days, never a name or a stone. Bound on iOS only, to the device-only file
  /// `groups_week.json`.
  ///
  /// `keepAlive`: the file store owns the queue that serialises its writes.
  GroupsWeekNotesStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'groupsWeekNotesStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$groupsWeekNotesStoreHash();

  @$internal
  @override
  $ProviderElement<GroupsWeekNotesStore> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  GroupsWeekNotesStore create(Ref ref) {
    return groupsWeekNotesStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(GroupsWeekNotesStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<GroupsWeekNotesStore>(value),
    );
  }
}

String _$groupsWeekNotesStoreHash() =>
    r'32b949fdd7e899f9122ed8a6c6d86fb18d47e715';

/// The stickers they've unlocked (#474). Bound on iOS only, to the
/// device-only file `stickers.json`.
///
/// `keepAlive`: the file store owns the queue that serialises its writes.

@ProviderFor(unlockedStickersStore)
final unlockedStickersStoreProvider = UnlockedStickersStoreProvider._();

/// The stickers they've unlocked (#474). Bound on iOS only, to the
/// device-only file `stickers.json`.
///
/// `keepAlive`: the file store owns the queue that serialises its writes.

final class UnlockedStickersStoreProvider
    extends
        $FunctionalProvider<
          UnlockedStickersStore,
          UnlockedStickersStore,
          UnlockedStickersStore
        >
    with $Provider<UnlockedStickersStore> {
  /// The stickers they've unlocked (#474). Bound on iOS only, to the
  /// device-only file `stickers.json`.
  ///
  /// `keepAlive`: the file store owns the queue that serialises its writes.
  UnlockedStickersStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'unlockedStickersStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$unlockedStickersStoreHash();

  @$internal
  @override
  $ProviderElement<UnlockedStickersStore> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  UnlockedStickersStore create(Ref ref) {
    return unlockedStickersStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(UnlockedStickersStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<UnlockedStickersStore>(value),
    );
  }
}

String _$unlockedStickersStoreHash() =>
    r'bacccef1e564d08f76579aada3d9855a42e1c3c7';

/// Reads those days in one go, for the stickers they bring (#474). The app
/// binds it to the shared store.
///
/// `keepAlive`: cheap and stateless (D6).

@ProviderFor(stoneDaysReader)
final stoneDaysReaderProvider = StoneDaysReaderProvider._();

/// Reads those days in one go, for the stickers they bring (#474). The app
/// binds it to the shared store.
///
/// `keepAlive`: cheap and stateless (D6).

final class StoneDaysReaderProvider
    extends
        $FunctionalProvider<StoneDaysReader, StoneDaysReader, StoneDaysReader>
    with $Provider<StoneDaysReader> {
  /// Reads those days in one go, for the stickers they bring (#474). The app
  /// binds it to the shared store.
  ///
  /// `keepAlive`: cheap and stateless (D6).
  StoneDaysReaderProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'stoneDaysReaderProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$stoneDaysReaderHash();

  @$internal
  @override
  $ProviderElement<StoneDaysReader> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  StoneDaysReader create(Ref ref) {
    return stoneDaysReader(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(StoneDaysReader value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<StoneDaysReader>(value),
    );
  }
}

String _$stoneDaysReaderHash() => r'4fc33a6ba652706e3255bf90ea077667e64f4369';

/// The person's own check-ins, read to send their week. Bound on iOS only,
/// to the shared store's (CLAUDE.md §9).
///
/// `keepAlive`: cheap and stateless (D6).

@ProviderFor(groupsCheckInRepository)
final groupsCheckInRepositoryProvider = GroupsCheckInRepositoryProvider._();

/// The person's own check-ins, read to send their week. Bound on iOS only,
/// to the shared store's (CLAUDE.md §9).
///
/// `keepAlive`: cheap and stateless (D6).

final class GroupsCheckInRepositoryProvider
    extends
        $FunctionalProvider<
          CheckInRepository,
          CheckInRepository,
          CheckInRepository
        >
    with $Provider<CheckInRepository> {
  /// The person's own check-ins, read to send their week. Bound on iOS only,
  /// to the shared store's (CLAUDE.md §9).
  ///
  /// `keepAlive`: cheap and stateless (D6).
  GroupsCheckInRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'groupsCheckInRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$groupsCheckInRepositoryHash();

  @$internal
  @override
  $ProviderElement<CheckInRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  CheckInRepository create(Ref ref) {
    return groupsCheckInRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CheckInRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CheckInRepository>(value),
    );
  }
}

String _$groupsCheckInRepositoryHash() =>
    r'f21d155a914c6483d84cb59616c65a9b267fe5dd';

/// The day it is here, at local midnight. The app binds it to the day the
/// check-in screens use, so it moves on at midnight and on return to Steady.
///
/// `keepAlive`: one value for the whole app.

@ProviderFor(groupsToday)
final groupsTodayProvider = GroupsTodayProvider._();

/// The day it is here, at local midnight. The app binds it to the day the
/// check-in screens use, so it moves on at midnight and on return to Steady.
///
/// `keepAlive`: one value for the whole app.

final class GroupsTodayProvider
    extends $FunctionalProvider<DateTime, DateTime, DateTime>
    with $Provider<DateTime> {
  /// The day it is here, at local midnight. The app binds it to the day the
  /// check-in screens use, so it moves on at midnight and on return to Steady.
  ///
  /// `keepAlive`: one value for the whole app.
  GroupsTodayProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'groupsTodayProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$groupsTodayHash();

  @$internal
  @override
  $ProviderElement<DateTime> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  DateTime create(Ref ref) {
    return groupsToday(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DateTime value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DateTime>(value),
    );
  }
}

String _$groupsTodayHash() => r'95aac41f6ec69a979b845c404c4ab103fc1d56dc';

/// The Friday the current Friday to Thursday week started on. Changes once
/// a week, so what watches it isn't read again every midnight.
///
/// `keepAlive`: one value for the whole app.

@ProviderFor(groupsWeekStart)
final groupsWeekStartProvider = GroupsWeekStartProvider._();

/// The Friday the current Friday to Thursday week started on. Changes once
/// a week, so what watches it isn't read again every midnight.
///
/// `keepAlive`: one value for the whole app.

final class GroupsWeekStartProvider
    extends $FunctionalProvider<DateTime, DateTime, DateTime>
    with $Provider<DateTime> {
  /// The Friday the current Friday to Thursday week started on. Changes once
  /// a week, so what watches it isn't read again every midnight.
  ///
  /// `keepAlive`: one value for the whole app.
  GroupsWeekStartProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'groupsWeekStartProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$groupsWeekStartHash();

  @$internal
  @override
  $ProviderElement<DateTime> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  DateTime create(Ref ref) {
    return groupsWeekStart(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DateTime value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DateTime>(value),
    );
  }
}

String _$groupsWeekStartHash() => r'91465577182859364e8b3b3796bbb1cc34447fdc';
