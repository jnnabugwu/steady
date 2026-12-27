// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'groups_week_sync.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Keeps the person's groups up to date with their stones (#411). The app
/// runs it at launch, on every return to Steady, after every check-in
/// (lock-screen answers too) and after they start or join a group.
///
/// Each run asks for their groups first. That is also what the server counts
/// as opening Steady, so it happens even in a week with no stones. In a
/// group, it then sends the whole current week, which the server puts in
/// place of the one it has, and reads who waved. Before that it works out
/// the stickers their stones have brought (#474).
///
/// - **Nothing without consent**, and nothing for someone in no group beyond
///   asking which they're in.
/// - **A skipped day can't be sent**: a [StoneWeek] has no way to say it. It
///   is left out like an unanswered one, which also takes back a stone that
///   was sent before the day was changed.
/// - **The whole week, whenever they joined** (#477). The server shows a
///   group no week from before the one they joined in.
/// - **Silent.** A failure is dropped, and the next run sends the same whole
///   week, so there's no queue of things to send. A check-in that can't be
///   read stops the run: sending without it would take its stone away.
/// - **One at a time.** Calls made during a run share one more run after it,
///   which reads the check-ins as they are then.
///
/// `keepAlive`: app-scoped.

@ProviderFor(GroupsWeekSync)
final groupsWeekSyncProvider = GroupsWeekSyncProvider._();

/// Keeps the person's groups up to date with their stones (#411). The app
/// runs it at launch, on every return to Steady, after every check-in
/// (lock-screen answers too) and after they start or join a group.
///
/// Each run asks for their groups first. That is also what the server counts
/// as opening Steady, so it happens even in a week with no stones. In a
/// group, it then sends the whole current week, which the server puts in
/// place of the one it has, and reads who waved. Before that it works out
/// the stickers their stones have brought (#474).
///
/// - **Nothing without consent**, and nothing for someone in no group beyond
///   asking which they're in.
/// - **A skipped day can't be sent**: a [StoneWeek] has no way to say it. It
///   is left out like an unanswered one, which also takes back a stone that
///   was sent before the day was changed.
/// - **The whole week, whenever they joined** (#477). The server shows a
///   group no week from before the one they joined in.
/// - **Silent.** A failure is dropped, and the next run sends the same whole
///   week, so there's no queue of things to send. A check-in that can't be
///   read stops the run: sending without it would take its stone away.
/// - **One at a time.** Calls made during a run share one more run after it,
///   which reads the check-ins as they are then.
///
/// `keepAlive`: app-scoped.
final class GroupsWeekSyncProvider
    extends $NotifierProvider<GroupsWeekSync, void> {
  /// Keeps the person's groups up to date with their stones (#411). The app
  /// runs it at launch, on every return to Steady, after every check-in
  /// (lock-screen answers too) and after they start or join a group.
  ///
  /// Each run asks for their groups first. That is also what the server counts
  /// as opening Steady, so it happens even in a week with no stones. In a
  /// group, it then sends the whole current week, which the server puts in
  /// place of the one it has, and reads who waved. Before that it works out
  /// the stickers their stones have brought (#474).
  ///
  /// - **Nothing without consent**, and nothing for someone in no group beyond
  ///   asking which they're in.
  /// - **A skipped day can't be sent**: a [StoneWeek] has no way to say it. It
  ///   is left out like an unanswered one, which also takes back a stone that
  ///   was sent before the day was changed.
  /// - **The whole week, whenever they joined** (#477). The server shows a
  ///   group no week from before the one they joined in.
  /// - **Silent.** A failure is dropped, and the next run sends the same whole
  ///   week, so there's no queue of things to send. A check-in that can't be
  ///   read stops the run: sending without it would take its stone away.
  /// - **One at a time.** Calls made during a run share one more run after it,
  ///   which reads the check-ins as they are then.
  ///
  /// `keepAlive`: app-scoped.
  GroupsWeekSyncProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'groupsWeekSyncProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$groupsWeekSyncHash();

  @$internal
  @override
  GroupsWeekSync create() => GroupsWeekSync();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$groupsWeekSyncHash() => r'8cd30be30cd53f386a705ca83ee400a113d323ad';

/// Keeps the person's groups up to date with their stones (#411). The app
/// runs it at launch, on every return to Steady, after every check-in
/// (lock-screen answers too) and after they start or join a group.
///
/// Each run asks for their groups first. That is also what the server counts
/// as opening Steady, so it happens even in a week with no stones. In a
/// group, it then sends the whole current week, which the server puts in
/// place of the one it has, and reads who waved. Before that it works out
/// the stickers their stones have brought (#474).
///
/// - **Nothing without consent**, and nothing for someone in no group beyond
///   asking which they're in.
/// - **A skipped day can't be sent**: a [StoneWeek] has no way to say it. It
///   is left out like an unanswered one, which also takes back a stone that
///   was sent before the day was changed.
/// - **The whole week, whenever they joined** (#477). The server shows a
///   group no week from before the one they joined in.
/// - **Silent.** A failure is dropped, and the next run sends the same whole
///   week, so there's no queue of things to send. A check-in that can't be
///   read stops the run: sending without it would take its stone away.
/// - **One at a time.** Calls made during a run share one more run after it,
///   which reads the check-ins as they are then.
///
/// `keepAlive`: app-scoped.

abstract class _$GroupsWeekSync extends $Notifier<void> {
  void build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<void, void>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<void, void>,
              void,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
