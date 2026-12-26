// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'your_stickers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The stickers this person has unlocked (#474): one every seven stones
/// since they first used Groups, and Full cairn once ([stickersEarned]).
///
/// Worked out on this iPhone from the check-ins and the day the server says
/// they first used Groups, and kept for good ([UnlockedStickersStore]). None
/// when they can't be read.
///
/// `keepAlive`: one answer for the whole app, and what's new outlives Today.

@ProviderFor(StickerUnlocks)
final stickerUnlocksProvider = StickerUnlocksProvider._();

/// The stickers this person has unlocked (#474): one every seven stones
/// since they first used Groups, and Full cairn once ([stickersEarned]).
///
/// Worked out on this iPhone from the check-ins and the day the server says
/// they first used Groups, and kept for good ([UnlockedStickersStore]). None
/// when they can't be read.
///
/// `keepAlive`: one answer for the whole app, and what's new outlives Today.
final class StickerUnlocksProvider
    extends $AsyncNotifierProvider<StickerUnlocks, UnlockedStickers> {
  /// The stickers this person has unlocked (#474): one every seven stones
  /// since they first used Groups, and Full cairn once ([stickersEarned]).
  ///
  /// Worked out on this iPhone from the check-ins and the day the server says
  /// they first used Groups, and kept for good ([UnlockedStickersStore]). None
  /// when they can't be read.
  ///
  /// `keepAlive`: one answer for the whole app, and what's new outlives Today.
  StickerUnlocksProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'stickerUnlocksProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$stickerUnlocksHash();

  @$internal
  @override
  StickerUnlocks create() => StickerUnlocks();
}

String _$stickerUnlocksHash() => r'ac4be89debcf8da1f5a781870d3023d286f7648b';

/// The stickers this person has unlocked (#474): one every seven stones
/// since they first used Groups, and Full cairn once ([stickersEarned]).
///
/// Worked out on this iPhone from the check-ins and the day the server says
/// they first used Groups, and kept for good ([UnlockedStickersStore]). None
/// when they can't be read.
///
/// `keepAlive`: one answer for the whole app, and what's new outlives Today.

abstract class _$StickerUnlocks extends $AsyncNotifier<UnlockedStickers> {
  FutureOr<UnlockedStickers> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<UnlockedStickers>, UnlockedStickers>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<UnlockedStickers>, UnlockedStickers>,
              AsyncValue<UnlockedStickers>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// "Yours" in the wave sheet: the unlocked ones, newest first.
///
/// `keepAlive`: one answer for the whole app.

@ProviderFor(yourStickers)
final yourStickersProvider = YourStickersProvider._();

/// "Yours" in the wave sheet: the unlocked ones, newest first.
///
/// `keepAlive`: one answer for the whole app.

final class YourStickersProvider
    extends
        $FunctionalProvider<
          List<WaveSticker>,
          List<WaveSticker>,
          List<WaveSticker>
        >
    with $Provider<List<WaveSticker>> {
  /// "Yours" in the wave sheet: the unlocked ones, newest first.
  ///
  /// `keepAlive`: one answer for the whole app.
  YourStickersProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'yourStickersProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$yourStickersHash();

  @$internal
  @override
  $ProviderElement<List<WaveSticker>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  List<WaveSticker> create(Ref ref) {
    return yourStickers(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<WaveSticker> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<WaveSticker>>(value),
    );
  }
}

String _$yourStickersHash() => r'e3b666197e0fd7c283dc18ef46154076ef5df102';

/// The new sticker they chose to send to a friend, while they pick whom: the
/// wave sheet opens on it.
///
/// `keepAlive`: it goes from Today to the group.

@ProviderFor(StickerToSend)
final stickerToSendProvider = StickerToSendProvider._();

/// The new sticker they chose to send to a friend, while they pick whom: the
/// wave sheet opens on it.
///
/// `keepAlive`: it goes from Today to the group.
final class StickerToSendProvider
    extends $NotifierProvider<StickerToSend, WaveSticker?> {
  /// The new sticker they chose to send to a friend, while they pick whom: the
  /// wave sheet opens on it.
  ///
  /// `keepAlive`: it goes from Today to the group.
  StickerToSendProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'stickerToSendProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$stickerToSendHash();

  @$internal
  @override
  StickerToSend create() => StickerToSend();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(WaveSticker? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<WaveSticker?>(value),
    );
  }
}

String _$stickerToSendHash() => r'4851546ec1975d0c570377a4f5b66f1704a5d78a';

/// The new sticker they chose to send to a friend, while they pick whom: the
/// wave sheet opens on it.
///
/// `keepAlive`: it goes from Today to the group.

abstract class _$StickerToSend extends $Notifier<WaveSticker?> {
  WaveSticker? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<WaveSticker?, WaveSticker?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<WaveSticker?, WaveSticker?>,
              WaveSticker?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
