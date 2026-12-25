// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'groups_notices_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Which of the notices about their groups the person has read (#412).
///
/// The server remembers two of them, being taken out for being away and
/// taking a group over, until it's told they were read. If that can't be
/// sent, the notice stays away until Steady is opened afresh, and is then
/// shown again. The server says nothing about a group someone took them out
/// of, so that one is only noticed while Steady is open: a group that was
/// there and isn't.
///
/// `keepAlive`: what they've read, for as long as the app is open.

@ProviderFor(GroupsNotices)
final groupsNoticesProvider = GroupsNoticesProvider._();

/// Which of the notices about their groups the person has read (#412).
///
/// The server remembers two of them, being taken out for being away and
/// taking a group over, until it's told they were read. If that can't be
/// sent, the notice stays away until Steady is opened afresh, and is then
/// shown again. The server says nothing about a group someone took them out
/// of, so that one is only noticed while Steady is open: a group that was
/// there and isn't.
///
/// `keepAlive`: what they've read, for as long as the app is open.
final class GroupsNoticesProvider
    extends $NotifierProvider<GroupsNotices, GroupsNoticesState> {
  /// Which of the notices about their groups the person has read (#412).
  ///
  /// The server remembers two of them, being taken out for being away and
  /// taking a group over, until it's told they were read. If that can't be
  /// sent, the notice stays away until Steady is opened afresh, and is then
  /// shown again. The server says nothing about a group someone took them out
  /// of, so that one is only noticed while Steady is open: a group that was
  /// there and isn't.
  ///
  /// `keepAlive`: what they've read, for as long as the app is open.
  GroupsNoticesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'groupsNoticesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$groupsNoticesHash();

  @$internal
  @override
  GroupsNotices create() => GroupsNotices();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(GroupsNoticesState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<GroupsNoticesState>(value),
    );
  }
}

String _$groupsNoticesHash() => r'73c044fdd6d44709284c28394d26e52e667295ca';

/// Which of the notices about their groups the person has read (#412).
///
/// The server remembers two of them, being taken out for being away and
/// taking a group over, until it's told they were read. If that can't be
/// sent, the notice stays away until Steady is opened afresh, and is then
/// shown again. The server says nothing about a group someone took them out
/// of, so that one is only noticed while Steady is open: a group that was
/// there and isn't.
///
/// `keepAlive`: what they've read, for as long as the app is open.

abstract class _$GroupsNotices extends $Notifier<GroupsNoticesState> {
  GroupsNoticesState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<GroupsNoticesState, GroupsNoticesState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<GroupsNoticesState, GroupsNoticesState>,
              GroupsNoticesState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
