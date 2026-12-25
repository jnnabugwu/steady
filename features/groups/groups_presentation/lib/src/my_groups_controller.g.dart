// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'my_groups_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The groups the person is in, and the server's limit. Read again when
/// their consent changes, after they start or join one, and whenever
/// Start or Join opens (`ref.invalidate`).
///
/// With no member yet it's empty, without a request. An error is always a
/// [GroupsFailure]: without consent, a [GroupsConsentNotGivenFailure]
/// (someone who agreed before, then reinstalled Steady).

@ProviderFor(myGroups)
final myGroupsProvider = MyGroupsProvider._();

/// The groups the person is in, and the server's limit. Read again when
/// their consent changes, after they start or join one, and whenever
/// Start or Join opens (`ref.invalidate`).
///
/// With no member yet it's empty, without a request. An error is always a
/// [GroupsFailure]: without consent, a [GroupsConsentNotGivenFailure]
/// (someone who agreed before, then reinstalled Steady).

final class MyGroupsProvider
    extends
        $FunctionalProvider<AsyncValue<MyGroups>, MyGroups, FutureOr<MyGroups>>
    with $FutureModifier<MyGroups>, $FutureProvider<MyGroups> {
  /// The groups the person is in, and the server's limit. Read again when
  /// their consent changes, after they start or join one, and whenever
  /// Start or Join opens (`ref.invalidate`).
  ///
  /// With no member yet it's empty, without a request. An error is always a
  /// [GroupsFailure]: without consent, a [GroupsConsentNotGivenFailure]
  /// (someone who agreed before, then reinstalled Steady).
  MyGroupsProvider._()
    : super(
        from: null,
        argument: null,
        retry: _retryUnlessFailure,
        name: r'myGroupsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$myGroupsHash();

  @$internal
  @override
  $FutureProviderElement<MyGroups> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<MyGroups> create(Ref ref) {
    return myGroups(ref);
  }
}

String _$myGroupsHash() => r'17b9c2790f3c5fd6d19b319de4f5309607521005';
