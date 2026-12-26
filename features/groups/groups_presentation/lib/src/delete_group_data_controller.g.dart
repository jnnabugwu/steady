// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'delete_group_data_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// "Delete my group data" in Settings (#412): `true` once the server
/// confirmed and this iPhone forgot the member, the codes, what it noted
/// about their groups' weeks (#411) and the stickers they unlocked (#474). An error is
/// always a [GroupsFailure], and it can be tried again.

@ProviderFor(DeleteGroupDataController)
final deleteGroupDataControllerProvider = DeleteGroupDataControllerProvider._();

/// "Delete my group data" in Settings (#412): `true` once the server
/// confirmed and this iPhone forgot the member, the codes, what it noted
/// about their groups' weeks (#411) and the stickers they unlocked (#474). An error is
/// always a [GroupsFailure], and it can be tried again.
final class DeleteGroupDataControllerProvider
    extends $AsyncNotifierProvider<DeleteGroupDataController, bool> {
  /// "Delete my group data" in Settings (#412): `true` once the server
  /// confirmed and this iPhone forgot the member, the codes, what it noted
  /// about their groups' weeks (#411) and the stickers they unlocked (#474). An error is
  /// always a [GroupsFailure], and it can be tried again.
  DeleteGroupDataControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'deleteGroupDataControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$deleteGroupDataControllerHash();

  @$internal
  @override
  DeleteGroupDataController create() => DeleteGroupDataController();
}

String _$deleteGroupDataControllerHash() =>
    r'c6dcce0b5060b3025bd59f29a67ca018733beebe';

/// "Delete my group data" in Settings (#412): `true` once the server
/// confirmed and this iPhone forgot the member, the codes, what it noted
/// about their groups' weeks (#411) and the stickers they unlocked (#474). An error is
/// always a [GroupsFailure], and it can be tried again.

abstract class _$DeleteGroupDataController extends $AsyncNotifier<bool> {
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
