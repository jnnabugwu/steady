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
