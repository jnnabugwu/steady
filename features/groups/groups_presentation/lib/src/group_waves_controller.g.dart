// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'group_waves_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The waves noticed today and yesterday, one per friend.
///
/// The server keeps a wave under the day it was where the friend is, so
/// today's and yesterday's are both read: a friend whose clock is behind can
/// wave now and still be on yesterday. The notification center lists a wave
/// on the day this iPhone first reads about it and the day after (#480); the
/// group's week only on the first ([ReceivedWave.noticedOn]). Names stay in
/// memory; which waves were noticed and opened is kept on this iPhone
/// ([GroupsWeekNotes]), so an opened one isn't new again after a relaunch.
///
/// Empty until [refreshWaves], and always without consent.
///
/// `keepAlive`: the notification center and the group's week share it.

@ProviderFor(GroupWaves)
final groupWavesProvider = GroupWavesProvider._();

/// The waves noticed today and yesterday, one per friend.
///
/// The server keeps a wave under the day it was where the friend is, so
/// today's and yesterday's are both read: a friend whose clock is behind can
/// wave now and still be on yesterday. The notification center lists a wave
/// on the day this iPhone first reads about it and the day after (#480); the
/// group's week only on the first ([ReceivedWave.noticedOn]). Names stay in
/// memory; which waves were noticed and opened is kept on this iPhone
/// ([GroupsWeekNotes]), so an opened one isn't new again after a relaunch.
///
/// Empty until [refreshWaves], and always without consent.
///
/// `keepAlive`: the notification center and the group's week share it.
final class GroupWavesProvider
    extends $NotifierProvider<GroupWaves, List<ReceivedWave>> {
  /// The waves noticed today and yesterday, one per friend.
  ///
  /// The server keeps a wave under the day it was where the friend is, so
  /// today's and yesterday's are both read: a friend whose clock is behind can
  /// wave now and still be on yesterday. The notification center lists a wave
  /// on the day this iPhone first reads about it and the day after (#480); the
  /// group's week only on the first ([ReceivedWave.noticedOn]). Names stay in
  /// memory; which waves were noticed and opened is kept on this iPhone
  /// ([GroupsWeekNotes]), so an opened one isn't new again after a relaunch.
  ///
  /// Empty until [refreshWaves], and always without consent.
  ///
  /// `keepAlive`: the notification center and the group's week share it.
  GroupWavesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'groupWavesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$groupWavesHash();

  @$internal
  @override
  GroupWaves create() => GroupWaves();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<ReceivedWave> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<ReceivedWave>>(value),
    );
  }
}

String _$groupWavesHash() => r'04b343ca30d66cf89fdf25678934106538251ea6';

/// The waves noticed today and yesterday, one per friend.
///
/// The server keeps a wave under the day it was where the friend is, so
/// today's and yesterday's are both read: a friend whose clock is behind can
/// wave now and still be on yesterday. The notification center lists a wave
/// on the day this iPhone first reads about it and the day after (#480); the
/// group's week only on the first ([ReceivedWave.noticedOn]). Names stay in
/// memory; which waves were noticed and opened is kept on this iPhone
/// ([GroupsWeekNotes]), so an opened one isn't new again after a relaunch.
///
/// Empty until [refreshWaves], and always without consent.
///
/// `keepAlive`: the notification center and the group's week share it.

abstract class _$GroupWaves extends $Notifier<List<ReceivedWave>> {
  List<ReceivedWave> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<List<ReceivedWave>, List<ReceivedWave>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<List<ReceivedWave>, List<ReceivedWave>>,
              List<ReceivedWave>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Waving at friends, once a day each, whatever groups they share.
///
/// The server doesn't say which waves someone sent, so this iPhone keeps the
/// day of the last one to each friend ([GroupsWeekNotes]), and the button
/// still says it's done after a relaunch. On another iPhone it can be tapped
/// again, which does nothing.
///
/// `keepAlive`: the same friend can be in two groups.

@ProviderFor(SentWaves)
final sentWavesProvider = SentWavesProvider._();

/// Waving at friends, once a day each, whatever groups they share.
///
/// The server doesn't say which waves someone sent, so this iPhone keeps the
/// day of the last one to each friend ([GroupsWeekNotes]), and the button
/// still says it's done after a relaunch. On another iPhone it can be tapped
/// again, which does nothing.
///
/// `keepAlive`: the same friend can be in two groups.
final class SentWavesProvider
    extends $AsyncNotifierProvider<SentWaves, WavesSent> {
  /// Waving at friends, once a day each, whatever groups they share.
  ///
  /// The server doesn't say which waves someone sent, so this iPhone keeps the
  /// day of the last one to each friend ([GroupsWeekNotes]), and the button
  /// still says it's done after a relaunch. On another iPhone it can be tapped
  /// again, which does nothing.
  ///
  /// `keepAlive`: the same friend can be in two groups.
  SentWavesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sentWavesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sentWavesHash();

  @$internal
  @override
  SentWaves create() => SentWaves();
}

String _$sentWavesHash() => r'2c838271bda10cc4228d59225bb3f1c92226e5d4';

/// Waving at friends, once a day each, whatever groups they share.
///
/// The server doesn't say which waves someone sent, so this iPhone keeps the
/// day of the last one to each friend ([GroupsWeekNotes]), and the button
/// still says it's done after a relaunch. On another iPhone it can be tapped
/// again, which does nothing.
///
/// `keepAlive`: the same friend can be in two groups.

abstract class _$SentWaves extends $AsyncNotifier<WavesSent> {
  FutureOr<WavesSent> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<WavesSent>, WavesSent>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<WavesSent>, WavesSent>,
              AsyncValue<WavesSent>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
