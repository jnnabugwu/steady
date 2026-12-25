// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'group_invite_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The invite of the group called [groupId], for whoever runs it (#410).
///
/// Opening the screen shows the code that works now, or makes one when none
/// does. **It never turns off a working code by itself:** one that isn't on
/// this iPhone is a [GroupsInviteElsewhereFailure], and only
/// [replaceInvite] makes another. Trying again after any failure is
/// `ref.invalidate`, which is just as safe.

@ProviderFor(GroupInviteController)
final groupInviteControllerProvider = GroupInviteControllerFamily._();

/// The invite of the group called [groupId], for whoever runs it (#410).
///
/// Opening the screen shows the code that works now, or makes one when none
/// does. **It never turns off a working code by itself:** one that isn't on
/// this iPhone is a [GroupsInviteElsewhereFailure], and only
/// [replaceInvite] makes another. Trying again after any failure is
/// `ref.invalidate`, which is just as safe.
final class GroupInviteControllerProvider
    extends $AsyncNotifierProvider<GroupInviteController, GroupInvite> {
  /// The invite of the group called [groupId], for whoever runs it (#410).
  ///
  /// Opening the screen shows the code that works now, or makes one when none
  /// does. **It never turns off a working code by itself:** one that isn't on
  /// this iPhone is a [GroupsInviteElsewhereFailure], and only
  /// [replaceInvite] makes another. Trying again after any failure is
  /// `ref.invalidate`, which is just as safe.
  GroupInviteControllerProvider._({
    required GroupInviteControllerFamily super.from,
    required String super.argument,
  }) : super(
         retry: _retryUnlessFailure,
         name: r'groupInviteControllerProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$groupInviteControllerHash();

  @override
  String toString() {
    return r'groupInviteControllerProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  GroupInviteController create() => GroupInviteController();

  @override
  bool operator ==(Object other) {
    return other is GroupInviteControllerProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$groupInviteControllerHash() =>
    r'9b6920b02b725f30c02bac54c0294461233f1517';

/// The invite of the group called [groupId], for whoever runs it (#410).
///
/// Opening the screen shows the code that works now, or makes one when none
/// does. **It never turns off a working code by itself:** one that isn't on
/// this iPhone is a [GroupsInviteElsewhereFailure], and only
/// [replaceInvite] makes another. Trying again after any failure is
/// `ref.invalidate`, which is just as safe.

final class GroupInviteControllerFamily extends $Family
    with
        $ClassFamilyOverride<
          GroupInviteController,
          AsyncValue<GroupInvite>,
          GroupInvite,
          FutureOr<GroupInvite>,
          String
        > {
  GroupInviteControllerFamily._()
    : super(
        retry: _retryUnlessFailure,
        name: r'groupInviteControllerProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The invite of the group called [groupId], for whoever runs it (#410).
  ///
  /// Opening the screen shows the code that works now, or makes one when none
  /// does. **It never turns off a working code by itself:** one that isn't on
  /// this iPhone is a [GroupsInviteElsewhereFailure], and only
  /// [replaceInvite] makes another. Trying again after any failure is
  /// `ref.invalidate`, which is just as safe.

  GroupInviteControllerProvider call(String groupId) =>
      GroupInviteControllerProvider._(argument: groupId, from: this);

  @override
  String toString() => r'groupInviteControllerProvider';
}

/// The invite of the group called [groupId], for whoever runs it (#410).
///
/// Opening the screen shows the code that works now, or makes one when none
/// does. **It never turns off a working code by itself:** one that isn't on
/// this iPhone is a [GroupsInviteElsewhereFailure], and only
/// [replaceInvite] makes another. Trying again after any failure is
/// `ref.invalidate`, which is just as safe.

abstract class _$GroupInviteController extends $AsyncNotifier<GroupInvite> {
  late final _$args = ref.$arg as String;
  String get groupId => _$args;

  FutureOr<GroupInvite> build(String groupId);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<GroupInvite>, GroupInvite>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<GroupInvite>, GroupInvite>,
              AsyncValue<GroupInvite>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}
