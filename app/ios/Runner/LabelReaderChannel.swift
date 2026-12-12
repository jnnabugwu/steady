import AVFoundation
import Flutter
import UIKit
import Vision

/// Reads a Nutrition Facts label on the iPhone (#239): the `steady/label_reader`
/// method channel. The Dart side is `MethodChannelLabelReader` in
/// `features/food_log/food_log_data` (contract: `LabelReaderChannel`); change
/// both together. No macOS twin: food logging is iPhone only.
///
/// **The photo never leaves the phone, and isn't kept.** The camera's photo
/// is held in memory only while Vision reads it, then dropped: it's never
/// written to disk, saved to the photo library or sent anywhere. Only the
/// recognised text and its boxes go to Dart, which finds the numbers.
///
/// **Thin on purpose.** Asks for the camera, shows it, and runs Vision's
/// accurate text recognition. Which numbers are which is Dart's
/// (`parseNutritionLabel`, unit-tested there). The same request runs on a
/// Mac in `scripts/label_reader_eval/recognize_labels.swift`, for the
/// parser's test set; keep the two alike.
///
/// Method `read`: answers `{status: read, text: [{text, x, y, w, h}]}` (boxes
/// 0 to 1, from the photo's top-left corner), `{status: cancelled}`, or an
/// error: `cameraDenied`, `cameraUnavailable` or `recognitionFailed`.
final class SteadyLabelReaderChannel: NSObject, UIImagePickerControllerDelegate,
  UINavigationControllerDelegate
{
  /// Kept alive for the app's run; the channel holds only its handler.
  private static var shared: SteadyLabelReaderChannel?

  /// Registers the channel. Called once from `AppDelegate`, next to the
  /// other runner-adjacent channels.
  static func register(with registry: FlutterPluginRegistry) {
    guard let registrar = registry.registrar(forPlugin: "SteadyLabelReaderChannel") else {
      return
    }
    let instance = SteadyLabelReaderChannel()
    shared = instance
    FlutterMethodChannel(name: "steady/label_reader", binaryMessenger: registrar.messenger())
      .setMethodCallHandler { call, result in
        switch call.method {
        case "read":
          Task { @MainActor in await instance.read(result: result) }
        default:
          result(FlutterMethodNotImplemented)
        }
      }
  }

  /// The answer waiting on the camera, if it's up.
  private var pending: FlutterResult?

  @MainActor
  private func read(result: @escaping FlutterResult) async {
    guard pending == nil else {
      return result(
        FlutterError(code: "recognitionFailed", message: "Already reading", details: nil))
    }
    guard UIImagePickerController.isSourceTypeAvailable(.camera) else {
      return result(
        FlutterError(code: "cameraUnavailable", message: "No camera", details: nil))
    }
    guard await SteadyCamera.requestAccess() else {
      return result(
        FlutterError(code: "cameraDenied", message: "Camera access is off", details: nil))
    }
    guard let presenter = SteadyCamera.topViewController() else {
      return result(
        FlutterError(code: "cameraUnavailable", message: "Nothing to present on", details: nil))
    }
    let picker = UIImagePickerController()
    picker.sourceType = .camera
    picker.cameraCaptureMode = .photo
    picker.allowsEditing = false
    picker.delegate = self
    pending = result
    presenter.present(picker, animated: true)
  }

  // MARK: UIImagePickerControllerDelegate

  func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
    picker.dismiss(animated: true)
    finish(["status": "cancelled"])
  }

  func imagePickerController(
    _ picker: UIImagePickerController,
    didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
  ) {
    // In memory only: never written to disk or the photo library.
    let image = info[.originalImage] as? UIImage
    picker.dismiss(animated: true)
    guard let image, let cgImage = image.cgImage else {
      return finish(
        FlutterError(code: "recognitionFailed", message: "No photo", details: nil))
    }
    let orientation = CGImagePropertyOrientation(image.imageOrientation)
    DispatchQueue.global(qos: .userInitiated).async {
      let answer: Any
      do {
        answer = ["status": "read", "text": try Self.recognize(cgImage, orientation)]
      } catch {
        answer = FlutterError(
          code: "recognitionFailed", message: error.localizedDescription, details: nil)
      }
      // The photo goes out of scope here and is released.
      DispatchQueue.main.async { self.finish(answer) }
    }
  }

  private func finish(_ answer: Any) {
    let result = pending
    pending = nil
    result?(answer)
  }

  /// Vision's accurate text recognition, US English, with language
  /// correction: each piece of text and its box, from the top-left corner.
  private static func recognize(_ image: CGImage, _ orientation: CGImagePropertyOrientation)
    throws -> [[String: Any]]
  {
    let request = VNRecognizeTextRequest()
    request.recognitionLevel = .accurate
    request.usesLanguageCorrection = true
    request.recognitionLanguages = ["en-US"]
    try VNImageRequestHandler(cgImage: image, orientation: orientation).perform([request])
    return (request.results ?? []).compactMap { observation in
      guard let text = observation.topCandidates(1).first?.string else { return nil }
      let box = observation.boundingBox
      return ["text": text, "x": box.minX, "y": 1 - box.maxY, "w": box.width, "h": box.height]
    }
  }
}

/// The camera helpers the label reader (and the barcode scanner) share.
enum SteadyCamera {
  /// Whether Steady may use the camera, asking first wherever it isn't
  /// already allowed: iOS 27 can report "denied" before it ever asked, so
  /// only `authorized` skips the prompt. Where the person did say no,
  /// iOS shows nothing and this answers `false` at once.
  @MainActor
  static func requestAccess() async -> Bool {
    if AVCaptureDevice.authorizationStatus(for: .video) == .authorized { return true }
    return await AVCaptureDevice.requestAccess(for: .video)
  }

  /// The view controller on top of Flutter's, to present the camera on.
  @MainActor
  static func topViewController() -> UIViewController? {
    let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
    let windows = scenes.flatMap(\.windows)
    var top = (windows.first(where: \.isKeyWindow) ?? windows.first)?.rootViewController
    while let presented = top?.presentedViewController { top = presented }
    return top
  }
}

extension CGImagePropertyOrientation {
  /// The EXIF orientation for a `UIImage`'s, so Vision reads the photo the
  /// way up it was taken.
  init(_ orientation: UIImage.Orientation) {
    switch orientation {
    case .up: self = .up
    case .upMirrored: self = .upMirrored
    case .down: self = .down
    case .downMirrored: self = .downMirrored
    case .left: self = .left
    case .leftMirrored: self = .leftMirrored
    case .right: self = .right
    case .rightMirrored: self = .rightMirrored
    @unknown default: self = .up
    }
  }
}
