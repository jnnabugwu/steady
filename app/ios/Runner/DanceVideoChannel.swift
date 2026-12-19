import AVFoundation
import Flutter
import Foundation
import ImageIO
import Photos
import PhotosUI
import UIKit
import UniformTypeIdentifiers

/// Film with Charles (#328), iOS only: the `steady/dance_video` channel. The
/// Dart side is `MethodChannelDanceCameraPermissions` in
/// `features/dance_video/dance_video_data`; change both together.
///
/// Permissions and the finished video: the preview and the recording are the
/// `camera` plugin's, and the video is made by `DanceVideoComposer`.
/// The plugin doesn't ask when iOS reports denied, so Steady asks first.
///
/// Methods: `status` returns `{camera, microphone, asked}`; `requestCamera`
/// and `requestMicrophone` ask and return the status after. Statuses are
/// `notDetermined`, `denied`, `restricted` or `allowed`. `compose` with
/// `{video, frames: [PNG], fps, x, y, height}` returns the new MP4's path.
enum SteadyDanceVideo {
  private static let askedKey = "steady.danceVideo.asked"

  static func register(with registry: FlutterPluginRegistry) {
    guard let registrar = registry.registrar(forPlugin: "SteadyDanceVideo") else {
      return
    }
    let channel = FlutterMethodChannel(
      name: "steady/dance_video", binaryMessenger: registrar.messenger())
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "status":
        result([
          "camera": status(.video), "microphone": status(.audio),
          "asked": UserDefaults.standard.bool(forKey: askedKey),
        ])
      case "requestCamera":
        UserDefaults.standard.set(true, forKey: askedKey)
        request(.video, result: result)
      case "requestMicrophone":
        request(.audio, result: result)
      case "pickVideo":
        pickVideo(result: result)
      case "save":
        save((call.arguments as? [String: Any])?["path"] as? String, result: result)
      case "compose":
        compose(call.arguments as? [String: Any], result: result)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  /// Adds the video to the library with add-only access, asking the first
  /// time. Steady can't see the other photos.
  private static func save(_ path: String?, result: @escaping FlutterResult) {
    guard let path else {
      result(FlutterError(code: "badArguments", message: nil, details: nil))
      return
    }
    let asked = PHPhotoLibrary.authorizationStatus(for: .addOnly) == .notDetermined
    PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
      guard status == .authorized || status == .limited else {
        DispatchQueue.main.async { result(["saved": false, "asked": asked]) }
        return
      }
      PHPhotoLibrary.shared().performChanges {
        PHAssetChangeRequest.creationRequestForAssetFromVideo(
          atFileURL: URL(fileURLWithPath: path))
      } completionHandler: { saved, error in
        DispatchQueue.main.async {
          if saved {
            result(["saved": true, "asked": asked])
          } else {
            result(
              FlutterError(
                code: "saveFailed", message: error?.localizedDescription, details: nil))
          }
        }
      }
    }
  }

  /// The picker's delegate, kept while it's on screen.
  private static var picking: VideoPickerDelegate?

  /// The system picker (no photo permission). The video is copied to temp,
  /// with an upright still from it to place the tortoise on.
  private static func pickVideo(result: @escaping FlutterResult) {
    guard picking == nil, let presenter = topViewController() else {
      result(FlutterError(code: "pickerUnavailable", message: nil, details: nil))
      return
    }
    var configuration = PHPickerConfiguration()
    configuration.filter = .videos
    configuration.selectionLimit = 1
    let picker = PHPickerViewController(configuration: configuration)
    let delegate = VideoPickerDelegate { url, error in
      picking = nil
      guard let url else {
        result(
          error.map {
            FlutterError(code: "pickFailed", message: $0.localizedDescription, details: nil)
          })
        return
      }
      Task {
        do {
          let asset = AVURLAsset(url: url)
          let duration = try await asset.load(.duration)
          let generator = AVAssetImageGenerator(asset: asset)
          generator.appliesPreferredTrackTransform = true
          generator.maximumSize = CGSize(width: 1280, height: 1280)
          let still = try await generator.image(at: .zero).image
          let jpeg = UIImage(cgImage: still).jpegData(compressionQuality: 0.8) ?? Data()
          let reply: [String: Any] = [
            "path": url.path, "poster": FlutterStandardTypedData(bytes: jpeg),
            "width": still.width, "height": still.height,
            "seconds": Int(min(duration.seconds, DanceVideoComposer.maxSeconds).rounded()),
          ]
          DispatchQueue.main.async { result(reply) }
        } catch {
          try? FileManager.default.removeItem(at: url)
          DispatchQueue.main.async {
            result(FlutterError(code: "pickFailed", message: "\(error)", details: nil))
          }
        }
      }
    }
    picking = delegate
    picker.delegate = delegate
    presenter.present(picker, animated: true)
  }

  private static func topViewController() -> UIViewController? {
    var controller = UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .flatMap(\.windows)
      .first(where: \.isKeyWindow)?.rootViewController
    while let presented = controller?.presentedViewController { controller = presented }
    return controller
  }

  private static func compose(_ arguments: [String: Any]?, result: @escaping FlutterResult) {
    guard let video = arguments?["video"] as? String,
      let data = arguments?["frames"] as? [FlutterStandardTypedData],
      let fps = arguments?["fps"] as? Int,
      let x = arguments?["x"] as? Double, let y = arguments?["y"] as? Double,
      let height = arguments?["height"] as? Double
    else {
      result(FlutterError(code: "badArguments", message: nil, details: nil))
      return
    }
    let output = URL(fileURLWithPath: NSTemporaryDirectory())
      .appendingPathComponent("steady-dance-\(UUID().uuidString).mp4")
    Task {
      do {
        let frames = data.compactMap { frame in
          CGImageSourceCreateWithData(frame.data as CFData, nil)
            .flatMap { CGImageSourceCreateImageAtIndex($0, 0, nil) }
            .flatMap(DanceVideoComposer.renderable)
        }
        try await DanceVideoComposer.compose(
          input: URL(fileURLWithPath: video), frames: frames, fps: fps,
          placement: .init(x: x, y: y, height: height), output: output)
        DispatchQueue.main.async { result(output.path) }
      } catch {
        try? FileManager.default.removeItem(at: output)
        DispatchQueue.main.async {
          result(FlutterError(code: "composeFailed", message: "\(error)", details: nil))
        }
      }
    }
  }

  private static func request(_ media: AVMediaType, result: @escaping FlutterResult) {
    AVCaptureDevice.requestAccess(for: media) { _ in
      DispatchQueue.main.async { result(status(media)) }
    }
  }

  private static func status(_ media: AVMediaType) -> String {
    switch AVCaptureDevice.authorizationStatus(for: media) {
    case .authorized: return "allowed"
    case .denied: return "denied"
    case .restricted: return "restricted"
    case .notDetermined: return "notDetermined"
    @unknown default: return "denied"
    }
  }
}

private final class VideoPickerDelegate: NSObject, PHPickerViewControllerDelegate {
  private let done: (URL?, Error?) -> Void

  init(done: @escaping (URL?, Error?) -> Void) { self.done = done }

  func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
    picker.dismiss(animated: true)
    guard let provider = results.first?.itemProvider else {
      done(nil, nil)
      return
    }
    provider.loadFileRepresentation(forTypeIdentifier: UTType.movie.identifier) { url, error in
      // The picker's file goes when this returns, so copy it first.
      var copy: URL?
      var failure = error
      if let url {
        let target = URL(fileURLWithPath: NSTemporaryDirectory())
          .appendingPathComponent("steady-chosen-\(UUID().uuidString).\(url.pathExtension)")
        do {
          try FileManager.default.copyItem(at: url, to: target)
          copy = target
        } catch {
          failure = error
        }
      }
      DispatchQueue.main.async { self.done(copy, failure) }
    }
  }
}
