// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'group_week_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// [groupId]'s current Friday to Thursday week, as the server has it: the
/// person's own stones too, so they see what their friends see. Read when
/// it's opened, and again after their stones are sent (`GroupsWeekSync`).
///
/// An error is always a [GroupsFailure]. The last week that loaded stays in
/// [lastGroupWeeksProvider].

@ProviderFor(groupWeek)
final groupWeekProvider = GroupWeekFamily._();

/// [groupId]'s current Friday to Thursday week, as the server has it: the
/// person's own stones too, so they see what their friends see. Read when
/// it's opened, and again after their stones are sent (`GroupsWeekSync`).
///
/// An error is always a [GroupsFailure]. The last week that loaded stays in
/// [lastGroupWeeksProvider].

final class GroupWeekProvider
    extends
        $FunctionalProvider<
          AsyncValue<LoadedGroupWeek>,
          LoadedGroupWeek,
          FutureOr<LoadedGroupWeek>
        >
    with $FutureModifier<LoadedGroupWeek>, $FutureProvider<LoadedGroupWeek> {
  /// [groupId]'s current Friday to Thursday week, as the server has it: the
  /// person's own stones too, so they see what their friends see. Read when
  /// it's opened, and again after their stones are sent (`GroupsWeekSync`).
  ///
  /// An error is always a [GroupsFailure]. The last week that loaded stays in
  /// [lastGroupWeeksProvider].
  GroupWeekProvider._({
    required GroupWeekFamily super.from,
    required String super.argument,
  }) : super(
         retry: _retryUnlessFailure,
         name: r'groupWeekProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$groupWeekHash();

  @override
  String toString() {
    return r'groupWeekProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<LoadedGroupWeek> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<LoadedGroupWeek> create(Ref ref) {
    final argument = this.argument as String;
    return groupWeek(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is GroupWeekProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$groupWeekHash() => r'a41dad79fc77718cc06312f9cf9e599f06b8401c';

/// [groupId]'s current Friday to Thursday week, as the server has it: the
/// person's own stones too, so they see what their friends see. Read when
/// it's opened, and again after their stones are sent (`GroupsWeekSync`).
///
/// An error is always a [GroupsFailure]. The last week that loaded stays in
/// [lastGroupWeeksProvider].

final class GroupWeekFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<LoadedGroupWeek>, String> {
  GroupWeekFamily._()
    : super(
        retry: _retryUnlessFailure,
        name: r'groupWeekProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// [groupId]'s current Friday to Thursday week, as the server has it: the
  /// person's own stones too, so they see what their friends see. Read when
  /// it's opened, and again after their stones are sent (`GroupsWeekSync`).
  ///
  /// An error is always a [GroupsFailure]. The last week that loaded stays in
  /// [lastGroupWeeksProvider].

  GroupWeekProvider call(String groupId) =>
      GroupWeekProvider._(argument: groupId, from: this);

  @override
  String toString() => r'groupWeekProvider';
}

/// The last week that loaded for each group, for when the server can't be
/// reached. **In memory only:** it's friends' names and check-ins, so it's
/// never written to this iPhone, and a relaunch offline has nothing to show.
/// Forgotten when consent changes and when a new week starts.
///
/// `keepAlive`: it outlives the group's screen.

@ProviderFor(LastGroupWeeks)
final lastGroupWeeksProvider = LastGroupWeeksProvider._();

/// The last week that loaded for each group, for when the server can't be
/// reached. **In memory only:** it's friends' names and check-ins, so it's
/// never written to this iPhone, and a relaunch offline has nothing to show.
/// Forgotten when consent changes and when a new week starts.
///
/// `keepAlive`: it outlives the group's screen.
final class LastGroupWeeksProvider
    extends $NotifierProvider<LastGroupWeeks, Map<String, LoadedGroupWeek>> {
  /// The last week that loaded for each group, for when the server can't be
  /// reached. **In memory only:** it's friends' names and check-ins, so it's
  /// never written to this iPhone, and a relaunch offline has nothing to show.
  /// Forgotten when consent changes and when a new week starts.
  ///
  /// `keepAlive`: it outlives the group's screen.
  LastGroupWeeksProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'lastGroupWeeksProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$lastGroupWeeksHash();

  @$internal
  @override
  LastGroupWeeks create() => LastGroupWeeks();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Map<String, LoadedGroupWeek> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Map<String, LoadedGroupWeek>>(value),
    );
  }
}

String _$lastGroupWeeksHash() => r'a1f6451cafc3e4e02eb77057cadbeee4896b356e';

/// The last week that loaded for each group, for when the server can't be
/// reached. **In memory only:** it's friends' names and check-ins, so it's
/// never written to this iPhone, and a relaunch offline has nothing to show.
/// Forgotten when consent changes and when a new week starts.
///
/// `keepAlive`: it outlives the group's screen.

abstract class _$LastGroupWeeks
    extends $Notifier<Map<String, LoadedGroupWeek>> {
  Map<String, LoadedGroupWeek> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<Map<String, LoadedGroupWeek>, Map<String, LoadedGroupWeek>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                Map<String, LoadedGroupWeek>,
                Map<String, LoadedGroupWeek>
              >,
              Map<String, LoadedGroupWeek>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
