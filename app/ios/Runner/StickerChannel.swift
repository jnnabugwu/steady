import Flutter
import UIKit

/// The `steady/sticker` platform channel, iOS only (#314): puts a sticker's
/// PNG on the pasteboard so it can be pasted into Instagram Stories (or any
/// app) on top of the person's own photo. The Dart side is
/// `MethodChannelStickerPasteboard` in `app/lib/sticker_pasteboard.dart`;
/// change both together.
///
/// Methods:
/// - `copyPng`, with `{"png": FlutterStandardTypedData}`: sets the PNG as the
///   pasteboard's one item, **local only** (`.localOnly: true`, so Universal
///   Clipboard doesn't send it to the person's other devices) and expiring in
///   10 minutes. Answers `true`, or a `copy_failed` error when the bytes
///   aren't an image. Thin: no logic, nothing is written to disk.
enum SteadySticker {
  /// How long a copied sticker stays on the pasteboard.
  private static let expiry: TimeInterval = 10 * 60

  static func register(with registry: FlutterPluginRegistry) {
    guard let registrar = registry.registrar(forPlugin: "SteadySticker") else {
      return
    }
    let channel = FlutterMethodChannel(
      name: "steady/sticker", binaryMessenger: registrar.messenger())
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "copyPng":
        let arguments = call.arguments as? [String: Any]
        guard let data = (arguments?["png"] as? FlutterStandardTypedData)?.data,
          UIImage(data: data) != nil
        else {
          result(FlutterError(code: "copy_failed", message: "Not an image.", details: nil))
          return
        }
        UIPasteboard.general.setItems(
          [["public.png": data]],
          options: [
            .localOnly: true,
            .expirationDate: Date().addingTimeInterval(expiry),
          ])
        result(true)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }
}
