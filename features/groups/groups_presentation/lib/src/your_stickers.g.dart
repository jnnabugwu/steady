// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'your_stickers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The stickers this person has unlocked, newest first: "Yours" in the wave
/// sheet. None until unlocking is built (#474).
///
/// `keepAlive`: one answer for the whole app.

@ProviderFor(yourStickers)
final yourStickersProvider = YourStickersProvider._();

/// The stickers this person has unlocked, newest first: "Yours" in the wave
/// sheet. None until unlocking is built (#474).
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
  /// The stickers this person has unlocked, newest first: "Yours" in the wave
  /// sheet. None until unlocking is built (#474).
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

String _$yourStickersHash() => r'f97b70c6a833bacbdba2c0d91b7664c90553e88b';
