import AVFoundation
import Flutter
import ImageIO
import PhotosUI
import UIKit
import UniformTypeIdentifiers

/// Meal photos (#230), iOS only: the `steady/food_photo` platform channel.
/// The Dart side is `MethodChannelFoodPhotoSource` in
/// `features/food_log/food_log_data`; change both together. The camera's
/// preview and shutter are the `camera` plugin's; the shrinking and the
/// photo's file are Dart's.
///
/// Thin on purpose: it asks, picks and marks a file, nothing else.
///
/// Methods:
/// - `cameraPermission` returns `{status, asked}`: `status` is
///   `notDetermined`, `denied`, `restricted` or `allowed`; `asked` is whether
///   Steady asked for the camera on this install. Never asks.
/// - `requestCameraAccess` calls `AVCaptureDevice.requestAccess` whatever the
///   status says (iOS can say denied before it ever asked, and then shows the
///   sheet), records that Steady asked, and returns the status after.
/// - `pickPhoto` shows the system photo picker (`PHPickerViewController`: one
///   image, no photo-library permission, nothing written to the library) and
///   returns the picture as JPEG bytes: upright, at most 3,000 px on its long
///   side, with no metadata (ImageIO writes no EXIF or GPS unless it's given
///   them). `nil` when cancelled.
/// - `excludeFromBackup` with `{path}` sets the file's `isExcludedFromBackup`.
enum SteadyFoodPhoto {
  private static let askedKey = "steady.foodPhoto.askedCamera"
  /// The picker's delegate, kept while it's on screen.
  private static var picking: PhotoPickerDelegate?

  /// Registers the channel. Called once from `AppDelegate`, next to the
  /// other runner-adjacent channels.
  static func register(with registry: FlutterPluginRegistry) {
    guard let registrar = registry.registrar(forPlugin: "SteadyFoodPhoto") else {
      return
    }
    let channel = FlutterMethodChannel(
      name: "steady/food_photo", binaryMessenger: registrar.messenger())
    channel.setMethodCallHandler { call, result in
      handle(call, result: result)
    }
  }

  private static func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let arguments = call.arguments as? [String: Any]
    switch call.method {
    case "cameraPermission":
      result([
        "status": status(), "asked": UserDefaults.standard.bool(forKey: askedKey),
      ])
    case "requestCameraAccess":
      UserDefaults.standard.set(true, forKey: askedKey)
      AVCaptureDevice.requestAccess(for: .video) { _ in
        DispatchQueue.main.async { result(status()) }
      }
    case "pickPhoto":
      DispatchQueue.main.async { pick(result: result) }
    case "excludeFromBackup":
      guard let path = arguments?["path"] as? String else {
        result(FlutterError(code: "badArguments", message: "No path", details: nil))
        return
      }
      var url = URL(fileURLWithPath: path)
      var values = URLResourceValues()
      values.isExcludedFromBackup = true
      do {
        try url.setResourceValues(values)
        result(nil)
      } catch {
        result(
          FlutterError(
            code: "excludeFromBackupFailed", message: error.localizedDescription,
            details: nil))
      }
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private static func status() -> String {
    switch AVCaptureDevice.authorizationStatus(for: .video) {
    case .authorized: return "allowed"
    case .denied: return "denied"
    case .restricted: return "restricted"
    case .notDetermined: return "notDetermined"
    @unknown default: return "denied"
    }
  }

  private static func pick(result: @escaping FlutterResult) {
    guard picking == nil, let presenter = topViewController() else {
      result(FlutterError(code: "pickerUnavailable", message: nil, details: nil))
      return
    }
    var configuration = PHPickerConfiguration()
    configuration.filter = .images
    configuration.selectionLimit = 1
    let picker = PHPickerViewController(configuration: configuration)
    let delegate = PhotoPickerDelegate { bytes, error in
      picking = nil
      if let error {
        result(
          FlutterError(code: "pickFailed", message: error.localizedDescription, details: nil))
      } else {
        result(bytes.map { FlutterStandardTypedData(bytes: $0) })
      }
    }
    picking = delegate
    picker.delegate = delegate
    presenter.present(picker, animated: true)
  }

  private static func topViewController() -> UIViewController? {
    let window = UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .flatMap(\.windows)
      .first(where: \.isKeyWindow)
    var top = window?.rootViewController
    while let presented = top?.presentedViewController { top = presented }
    return top
  }

  /// [data] as an upright JPEG, at most [maxPixelSize] on its long side, with
  /// no metadata: ImageIO's thumbnail applies the orientation, and the
  /// destination is given no properties but the quality.
  static func uprightJpeg(_ data: Data, maxPixelSize: Int = 3000) -> Data? {
    guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
    let options: [CFString: Any] = [
      kCGImageSourceCreateThumbnailFromImageAlways: true,
      kCGImageSourceCreateThumbnailWithTransform: true,
      kCGImageSourceThumbnailMaxPixelSize: maxPixelSize,
    ]
    guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    else { return nil }
    let out = NSMutableData()
    guard
      let destination = CGImageDestinationCreateWithData(
        out as CFMutableData, UTType.jpeg.identifier as CFString, 1, nil)
    else { return nil }
    CGImageDestinationAddImage(
      destination, image,
      [kCGImageDestinationLossyCompressionQuality: 0.9] as CFDictionary)
    guard CGImageDestinationFinalize(destination) else { return nil }
    return out as Data
  }
}

/// The photo picker's delegate: loads the one picture as data and hands it
/// back as an upright JPEG with no metadata, or `nil` for a cancel.
private final class PhotoPickerDelegate: NSObject, PHPickerViewControllerDelegate {
  init(done: @escaping (Data?, Error?) -> Void) {
    self.done = done
  }

  private let done: (Data?, Error?) -> Void

  func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
    picker.dismiss(animated: true)
    guard let provider = results.first?.itemProvider,
      provider.hasItemConformingToTypeIdentifier(UTType.image.identifier)
    else {
      done(nil, nil)
      return
    }
    provider.loadDataRepresentation(forTypeIdentifier: UTType.image.identifier) {
      [done] data, error in
      let jpeg = data.flatMap { SteadyFoodPhoto.uprightJpeg($0) }
      DispatchQueue.main.async {
        if let jpeg {
          done(jpeg, nil)
        } else {
          done(
            nil,
            error
              ?? NSError(
                domain: "SteadyFoodPhoto", code: 1,
                userInfo: [NSLocalizedDescriptionKey: "The picture couldn't be read"]))
        }
      }
    }
  }
}
