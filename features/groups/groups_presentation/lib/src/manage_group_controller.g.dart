// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'manage_group_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Changes to the group called [groupId] (#412). What the screen shows comes
/// from [myGroupsProvider], which is read again after each change, and after
/// a failure that says the group isn't as it was.
///
/// Each method is ignored while another change is being sent, or once
/// disposed, and answers whether it worked.

@ProviderFor(ManageGroupController)
final manageGroupControllerProvider = ManageGroupControllerFamily._();

/// Changes to the group called [groupId] (#412). What the screen shows comes
/// from [myGroupsProvider], which is read again after each change, and after
/// a failure that says the group isn't as it was.
///
/// Each method is ignored while another change is being sent, or once
/// disposed, and answers whether it worked.
final class ManageGroupControllerProvider
    extends $NotifierProvider<ManageGroupController, ManageGroupState> {
  /// Changes to the group called [groupId] (#412). What the screen shows comes
  /// from [myGroupsProvider], which is read again after each change, and after
  /// a failure that says the group isn't as it was.
  ///
  /// Each method is ignored while another change is being sent, or once
  /// disposed, and answers whether it worked.
  ManageGroupControllerProvider._({
    required ManageGroupControllerFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'manageGroupControllerProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$manageGroupControllerHash();

  @override
  String toString() {
    return r'manageGroupControllerProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  ManageGroupController create() => ManageGroupController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ManageGroupState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ManageGroupState>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is ManageGroupControllerProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$manageGroupControllerHash() =>
    r'5200f8596cbaaec1064975b6a084ff1c97bb1988';

/// Changes to the group called [groupId] (#412). What the screen shows comes
/// from [myGroupsProvider], which is read again after each change, and after
/// a failure that says the group isn't as it was.
///
/// Each method is ignored while another change is being sent, or once
/// disposed, and answers whether it worked.

final class ManageGroupControllerFamily extends $Family
    with
        $ClassFamilyOverride<
          ManageGroupController,
          ManageGroupState,
          ManageGroupState,
          ManageGroupState,
          String
        > {
  ManageGroupControllerFamily._()
    : super(
        retry: null,
        name: r'manageGroupControllerProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Changes to the group called [groupId] (#412). What the screen shows comes
  /// from [myGroupsProvider], which is read again after each change, and after
  /// a failure that says the group isn't as it was.
  ///
  /// Each method is ignored while another change is being sent, or once
  /// disposed, and answers whether it worked.

  ManageGroupControllerProvider call(String groupId) =>
      ManageGroupControllerProvider._(argument: groupId, from: this);

  @override
  String toString() => r'manageGroupControllerProvider';
}

/// Changes to the group called [groupId] (#412). What the screen shows comes
/// from [myGroupsProvider], which is read again after each change, and after
/// a failure that says the group isn't as it was.
///
/// Each method is ignored while another change is being sent, or once
/// disposed, and answers whether it worked.

abstract class _$ManageGroupController extends $Notifier<ManageGroupState> {
  late final _$args = ref.$arg as String;
  String get groupId => _$args;

  ManageGroupState build(String groupId);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<ManageGroupState, ManageGroupState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<ManageGroupState, ManageGroupState>,
              ManageGroupState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}

/// A report about the name of a member or a group, by its ID (#412): `true`
/// once it was sent. An error is always a [GroupsFailure].

@ProviderFor(GroupReportController)
final groupReportControllerProvider = GroupReportControllerFamily._();

/// A report about the name of a member or a group, by its ID (#412): `true`
/// once it was sent. An error is always a [GroupsFailure].
final class GroupReportControllerProvider
    extends $AsyncNotifierProvider<GroupReportController, bool> {
  /// A report about the name of a member or a group, by its ID (#412): `true`
  /// once it was sent. An error is always a [GroupsFailure].
  GroupReportControllerProvider._({
    required GroupReportControllerFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'groupReportControllerProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$groupReportControllerHash();

  @override
  String toString() {
    return r'groupReportControllerProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  GroupReportController create() => GroupReportController();

  @override
  bool operator ==(Object other) {
    return other is GroupReportControllerProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$groupReportControllerHash() =>
    r'5a6885944b482115a572cce9026bc6824dab4dbb';

/// A report about the name of a member or a group, by its ID (#412): `true`
/// once it was sent. An error is always a [GroupsFailure].

final class GroupReportControllerFamily extends $Family
    with
        $ClassFamilyOverride<
          GroupReportController,
          AsyncValue<bool>,
          bool,
          FutureOr<bool>,
          String
        > {
  GroupReportControllerFamily._()
    : super(
        retry: null,
        name: r'groupReportControllerProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// A report about the name of a member or a group, by its ID (#412): `true`
  /// once it was sent. An error is always a [GroupsFailure].

  GroupReportControllerProvider call(String aboutId) =>
      GroupReportControllerProvider._(argument: aboutId, from: this);

  @override
  String toString() => r'groupReportControllerProvider';
}

/// A report about the name of a member or a group, by its ID (#412): `true`
/// once it was sent. An error is always a [GroupsFailure].

abstract class _$GroupReportController extends $AsyncNotifier<bool> {
  late final _$args = ref.$arg as String;
  String get aboutId => _$args;

  FutureOr<bool> build(String aboutId);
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
    return element.handleCreate(ref, () => build(_$args));
  }
}
