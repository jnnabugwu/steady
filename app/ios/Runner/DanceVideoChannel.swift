import AVFoundation
import Flutter
import Foundation
import ImageIO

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
      case "compose":
        compose(call.arguments as? [String: Any], result: result)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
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
