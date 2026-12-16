import AVFoundation
import Flutter
import Foundation

/// Film with Charles (#328), iOS only: the `steady/dance_video` channel. The
/// Dart side is `MethodChannelDanceCameraPermissions` in
/// `features/dance_video/dance_video_data`; change both together.
///
/// Permissions only: the preview and the recording are the `camera` plugin's.
/// The plugin doesn't ask when iOS reports denied, so Steady asks first.
///
/// Methods: `status` returns `{camera, microphone, asked}`; `requestCamera`
/// and `requestMicrophone` ask and return the status after. Statuses are
/// `notDetermined`, `denied`, `restricted` or `allowed`.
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
      default:
        result(FlutterMethodNotImplemented)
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
