import Flutter
import StoreKit
import UIKit

/// The `steady/review` platform channel, iOS only: Apple's own App Store
/// review prompt. The Dart side is `MethodChannelReviewRequester` in
/// `app/lib/review_prompt.dart`, which decides when; change both together.
///
/// Methods:
/// - `requestReview`: asks StoreKit to show the prompt over the scene in
///   front. StoreKit decides whether it appears and never says, so this
///   answers `nil` either way.
enum SteadyReview {
  static func register(with registry: FlutterPluginRegistry) {
    guard let registrar = registry.registrar(forPlugin: "SteadyReview") else {
      return
    }
    let channel = FlutterMethodChannel(
      name: "steady/review", binaryMessenger: registrar.messenger())
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "requestReview":
        Task { @MainActor in
          let scene = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first { $0.activationState == .foregroundActive }
          if let scene { AppStore.requestReview(in: scene) }
          result(nil)
        }
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }
}
