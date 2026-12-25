// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'group_entry_controllers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// "Create group" on the Start a group screen (#410). `null` until a group
/// is started, then that group; an error is always a [GroupsFailure].
///
/// It's two or three requests, and any of them can fail. **Trying again
/// never makes a second member or a second group:** the member is made (or
/// renamed) once per name, and after an answer that never came
/// ([GroupsOfflineFailure], [GroupsServerFailure]) the person's groups are
/// read again first, since the server may have made it.

@ProviderFor(StartGroupController)
final startGroupControllerProvider = StartGroupControllerProvider._();

/// "Create group" on the Start a group screen (#410). `null` until a group
/// is started, then that group; an error is always a [GroupsFailure].
///
/// It's two or three requests, and any of them can fail. **Trying again
/// never makes a second member or a second group:** the member is made (or
/// renamed) once per name, and after an answer that never came
/// ([GroupsOfflineFailure], [GroupsServerFailure]) the person's groups are
/// read again first, since the server may have made it.
final class StartGroupControllerProvider
    extends $AsyncNotifierProvider<StartGroupController, FriendGroup?> {
  /// "Create group" on the Start a group screen (#410). `null` until a group
  /// is started, then that group; an error is always a [GroupsFailure].
  ///
  /// It's two or three requests, and any of them can fail. **Trying again
  /// never makes a second member or a second group:** the member is made (or
  /// renamed) once per name, and after an answer that never came
  /// ([GroupsOfflineFailure], [GroupsServerFailure]) the person's groups are
  /// read again first, since the server may have made it.
  StartGroupControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'startGroupControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$startGroupControllerHash();

  @$internal
  @override
  StartGroupController create() => StartGroupController();
}

String _$startGroupControllerHash() =>
    r'737983a82c8af75e01f86e4f1e36f13e38e96ddf';

/// "Create group" on the Start a group screen (#410). `null` until a group
/// is started, then that group; an error is always a [GroupsFailure].
///
/// It's two or three requests, and any of them can fail. **Trying again
/// never makes a second member or a second group:** the member is made (or
/// renamed) once per name, and after an answer that never came
/// ([GroupsOfflineFailure], [GroupsServerFailure]) the person's groups are
/// read again first, since the server may have made it.

abstract class _$StartGroupController extends $AsyncNotifier<FriendGroup?> {
  FutureOr<FriendGroup?> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<FriendGroup?>, FriendGroup?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<FriendGroup?>, FriendGroup?>,
              AsyncValue<FriendGroup?>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// "Join group" on the Join a group screen (#410). `null` until a group is
/// joined, then that group (also when they were already in it); an error is
/// always a [GroupsFailure].

@ProviderFor(JoinGroupController)
final joinGroupControllerProvider = JoinGroupControllerProvider._();

/// "Join group" on the Join a group screen (#410). `null` until a group is
/// joined, then that group (also when they were already in it); an error is
/// always a [GroupsFailure].
final class JoinGroupControllerProvider
    extends $AsyncNotifierProvider<JoinGroupController, FriendGroup?> {
  /// "Join group" on the Join a group screen (#410). `null` until a group is
  /// joined, then that group (also when they were already in it); an error is
  /// always a [GroupsFailure].
  JoinGroupControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'joinGroupControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$joinGroupControllerHash();

  @$internal
  @override
  JoinGroupController create() => JoinGroupController();
}

String _$joinGroupControllerHash() =>
    r'b762b80aaf75096e72f2056ce507eeabffa8fbc6';

/// "Join group" on the Join a group screen (#410). `null` until a group is
/// joined, then that group (also when they were already in it); an error is
/// always a [GroupsFailure].

abstract class _$JoinGroupController extends $AsyncNotifier<FriendGroup?> {
  FutureOr<FriendGroup?> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<FriendGroup?>, FriendGroup?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<FriendGroup?>, FriendGroup?>,
              AsyncValue<FriendGroup?>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
