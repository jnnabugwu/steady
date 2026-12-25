// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'groups_consent_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Whether the person has agreed to what Groups shares, in the **current**
/// version of the consent text ([GroupsConsent.currentVersion]). An
/// agreement to an earlier version doesn't count, so a bumped version asks
/// again. A separate answer from the coach's and food estimates'.
///
/// **Nothing about the person goes to a group unless this is a settled
/// `true`** ([isGroupsConsentGiven]): the groups client reads it before
/// every request and again right before it leaves the phone
/// (`app/lib/providers.dart`). Deleting group data is the one request that
/// doesn't need it.
///
/// Read from [groupsConsentRepositoryProvider], the device-only store; with
/// none bound (the Mac, a test), not given.
///
/// `keepAlive`: the one answer for the whole app.

@ProviderFor(GroupsConsentGiven)
final groupsConsentGivenProvider = GroupsConsentGivenProvider._();

/// Whether the person has agreed to what Groups shares, in the **current**
/// version of the consent text ([GroupsConsent.currentVersion]). An
/// agreement to an earlier version doesn't count, so a bumped version asks
/// again. A separate answer from the coach's and food estimates'.
///
/// **Nothing about the person goes to a group unless this is a settled
/// `true`** ([isGroupsConsentGiven]): the groups client reads it before
/// every request and again right before it leaves the phone
/// (`app/lib/providers.dart`). Deleting group data is the one request that
/// doesn't need it.
///
/// Read from [groupsConsentRepositoryProvider], the device-only store; with
/// none bound (the Mac, a test), not given.
///
/// `keepAlive`: the one answer for the whole app.
final class GroupsConsentGivenProvider
    extends $AsyncNotifierProvider<GroupsConsentGiven, bool> {
  /// Whether the person has agreed to what Groups shares, in the **current**
  /// version of the consent text ([GroupsConsent.currentVersion]). An
  /// agreement to an earlier version doesn't count, so a bumped version asks
  /// again. A separate answer from the coach's and food estimates'.
  ///
  /// **Nothing about the person goes to a group unless this is a settled
  /// `true`** ([isGroupsConsentGiven]): the groups client reads it before
  /// every request and again right before it leaves the phone
  /// (`app/lib/providers.dart`). Deleting group data is the one request that
  /// doesn't need it.
  ///
  /// Read from [groupsConsentRepositoryProvider], the device-only store; with
  /// none bound (the Mac, a test), not given.
  ///
  /// `keepAlive`: the one answer for the whole app.
  GroupsConsentGivenProvider._()
    : super(
        from: null,
        argument: null,
        retry: _retryUnlessFailure,
        name: r'groupsConsentGivenProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$groupsConsentGivenHash();

  @$internal
  @override
  GroupsConsentGiven create() => GroupsConsentGiven();
}

String _$groupsConsentGivenHash() =>
    r'135770b9754523a8c0b4f319e53c4e256b75c608';

/// Whether the person has agreed to what Groups shares, in the **current**
/// version of the consent text ([GroupsConsent.currentVersion]). An
/// agreement to an earlier version doesn't count, so a bumped version asks
/// again. A separate answer from the coach's and food estimates'.
///
/// **Nothing about the person goes to a group unless this is a settled
/// `true`** ([isGroupsConsentGiven]): the groups client reads it before
/// every request and again right before it leaves the phone
/// (`app/lib/providers.dart`). Deleting group data is the one request that
/// doesn't need it.
///
/// Read from [groupsConsentRepositoryProvider], the device-only store; with
/// none bound (the Mac, a test), not given.
///
/// `keepAlive`: the one answer for the whole app.

abstract class _$GroupsConsentGiven extends $AsyncNotifier<bool> {
  FutureOr<bool> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<bool>, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<bool>, bool>,
              AsyncValue<bool>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
