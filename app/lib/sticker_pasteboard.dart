/// Puts a sticker's PNG on the pasteboard (#314), through the
/// `steady/sticker` channel (`app/ios/Runner/StickerChannel.swift`): local
/// only, so Universal Clipboard doesn't send it to the person's other
/// devices, and gone from the pasteboard after 10 minutes. iPhone only: off
/// the iPhone [stickerPasteboardProvider] is `null`.
library;

import 'package:failures/failures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Where a copied sticker goes.
abstract interface class StickerPasteboard {
  /// Copies [png]. An `Err` carries why it couldn't.
  ResultFuture<Unit> copyPng(Uint8List png);
}

/// The real pasteboard, over the `steady/sticker` channel.
class MethodChannelStickerPasteboard implements StickerPasteboard {
  /// Creates the pasteboard over [channel] (tests pass a mocked one).
  MethodChannelStickerPasteboard([
    MethodChannel channel = const MethodChannel('steady/sticker'),
  ]) : _channel = channel;

  final MethodChannel _channel;

  @override
  ResultFuture<Unit> copyPng(Uint8List png) async {
    try {
      await _channel.invokeMethod<bool>('copyPng', {'png': png});
      return const Ok(unit);
    } on PlatformException catch (e) {
      return Err(UnknownFailure('The sticker could not be copied.', cause: e));
    } on MissingPluginException catch (e) {
      return Err(UnknownFailure('The sticker could not be copied.', cause: e));
    }
  }
}

/// The app's pasteboard for stickers: `null` except on the iPhone, where
/// `appProviderOverridesFor(isIOS: true)` binds it. With none, the sheet
/// can still share.
final stickerPasteboardProvider = Provider<StickerPasteboard?>((ref) => null);
