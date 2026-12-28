import Flutter
import UIKit
import UserNotifications

/// Wave notifications (#414), iOS only: the `steady/wave_notifications`
/// platform channel, this iPhone's push token, and the notification-center
/// delegate that catches a tap on a wave. The Dart side is
/// `MethodChannelWaveNotifications` in `features/groups/groups_data`; change
/// both together.
///
/// The only notifications Steady gets from a server (`steady-backend`, "Wave
/// notifications"); the others are the app's own. Thin on purpose: when to
/// ask, when to send the token and what a tap opens are Dart's.
///
/// Methods:
/// - `permission` returns `{status, asked, requested}`: `status` is
///   `notDetermined`, `denied` or `allowed` (`provisional` and `ephemeral`
///   count as `allowed`), the same permission as every other kind; `asked`
///   is whether Steady's own screen about waves was shown; `requested`,
///   whether iOS's question was asked for them. Never asks.
/// - `requestPermission` shows iOS's sheet if it never has (alerts only, no
///   sound or badge), and returns the status.
/// - `markAsked` records that Steady's screen was shown.
/// - `device` registers with Apple's push service and returns
///   `{token, environment, timeZone}`. Shows nothing. Without a connection
///   iOS may not answer until there is one; Dart stops waiting.
/// - `takeOpenedGroup` returns the `groupId` of the last tapped wave, `""`
///   when it had none, and forgets it; `nil` when none was tapped.
/// - `openSettings` opens Steady's notification settings.
///
/// iOS → Dart: `waveOpened`, no arguments.
///
/// **The token is never logged**, here or in an error.
enum SteadyWaveNotifications {
  static let categoryIdentifier = "steady.wave"
  private static let askedKey = "steady.wave.asked"
  private static let requestedKey = "steady.wave.requested"
  private static let openedKey = "steady.wave.openedGroup"

  private static let delegate = WaveNotificationDelegate()
  private static var channel: FlutterMethodChannel?
  /// `device` calls waiting for Apple's answer. Main thread only.
  private static var waiting: [FlutterResult] = []

  /// Sets the notification-center delegate. Called from
  /// `application(_:didFinishLaunchingWithOptions:)` after the other three,
  /// which it passes everything that isn't a wave.
  static func install() {
    let center = UNUserNotificationCenter.current()
    delegate.previous = center.delegate
    center.delegate = delegate
  }

  /// Has no actions: tapping the notification opens the group. Registered
  /// with every other category in one call
  /// (`SteadyNotificationCategories.register()`, `AppDelegate.swift`).
  static var category: UNNotificationCategory {
    UNNotificationCategory(
      identifier: categoryIdentifier, actions: [], intentIdentifiers: [], options: [])
  }

  /// Registers the channel. Called once from `AppDelegate`, next to the
  /// other runner-adjacent channels.
  static func register(with registry: FlutterPluginRegistry) {
    guard let registrar = registry.registrar(forPlugin: "SteadyWaveNotifications") else {
      return
    }
    let channel = FlutterMethodChannel(
      name: "steady/wave_notifications", binaryMessenger: registrar.messenger())
    self.channel = channel
    channel.setMethodCallHandler { call, result in
      handle(call, result: result)
    }
  }

  private static func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "permission":
      Task { @MainActor in
        result([
          "status": await status(),
          "asked": UserDefaults.standard.bool(forKey: askedKey),
          "requested": UserDefaults.standard.bool(forKey: requestedKey),
        ])
      }
    case "requestPermission":
      UserDefaults.standard.set(true, forKey: requestedKey)
      Task { @MainActor in
        do {
          _ = try await UNUserNotificationCenter.current().requestAuthorization(
            options: [.alert])
          result(await status())
        } catch {
          result(
            FlutterError(
              code: "requestPermissionFailed", message: error.localizedDescription,
              details: nil))
        }
      }
    case "markAsked":
      UserDefaults.standard.set(true, forKey: askedKey)
      result(nil)
    case "device":
      // iOS answers every call through the app delegate, also when it already
      // has a token (CloudKit registers too), and it's the same token.
      waiting.append(result)
      UIApplication.shared.registerForRemoteNotifications()
    case "takeOpenedGroup":
      let opened = UserDefaults.standard.string(forKey: openedKey)
      UserDefaults.standard.removeObject(forKey: openedKey)
      result(opened)
    case "openSettings":
      guard let url = URL(string: UIApplication.openNotificationSettingsURLString) else {
        result(FlutterError(code: "openSettingsFailed", message: "No Settings URL", details: nil))
        return
      }
      UIApplication.shared.open(url) { opened in
        result(
          opened
            ? nil
            : FlutterError(
              code: "openSettingsFailed", message: "Could not open Settings", details: nil))
      }
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private static func status() async -> String {
    switch await UNUserNotificationCenter.current().notificationSettings().authorizationStatus {
    case .notDetermined: return "notDetermined"
    case .denied: return "denied"
    default: return "allowed"
    }
  }

  /// Apple's token, from the app delegate. Nothing is waiting when something
  /// else (CloudKit) registered.
  static func didRegister(deviceToken: Data) {
    let device = [
      "token": deviceToken.map { String(format: "%02x", $0) }.joined(),
      "environment": pushEnvironment,
      "timeZone": TimeZone.autoupdatingCurrent.identifier,
    ]
    answerWaiting(device)
  }

  /// Apple gave no token, from the app delegate.
  static func didFailToRegister(_ error: Error) {
    answerWaiting(
      FlutterError(code: "deviceFailed", message: error.localizedDescription, details: nil))
  }

  private static func answerWaiting(_ answer: Any) {
    let results = waiting
    waiting = []
    results.forEach { $0(answer) }
  }

  /// Which of Apple's push services this app's tokens belong to: what its
  /// signed `aps-environment` entitlement says.
  ///
  /// iOS has no public call for an app's own entitlements, but a build that
  /// isn't from the store carries its provisioning profile, and an app can't
  /// be installed unless its entitlement is the profile's. Xcode's
  /// development profile says `development` whatever the build mode, so a
  /// Release or Profile build run from Xcode is still `sandbox`, which
  /// `#if DEBUG` would get wrong. Apple removes the profile from TestFlight
  /// and App Store installs, which are always `production`
  /// (`scripts/verify-ios-ipa.sh` refuses to ship anything else). The
  /// Simulator has no profile, and its tokens are the sandbox's.
  private static let pushEnvironment: String = {
    #if targetEnvironment(simulator)
      return "sandbox"
    #else
      guard let path = Bundle.main.path(forResource: "embedded", ofType: "mobileprovision"),
        let profile = FileManager.default.contents(atPath: path)
      else { return "production" }
      return environment(inProfile: profile) == "development" ? "sandbox" : "production"
    #endif
  }()

  /// `aps-environment` in a provisioning profile: a signed file with a
  /// property list inside.
  static func environment(inProfile profile: Data) -> String? {
    guard let start = profile.range(of: Data("<?xml".utf8)),
      let end = profile.range(
        of: Data("</plist>".utf8), in: start.lowerBound..<profile.endIndex),
      let plist = try? PropertyListSerialization.propertyList(
        from: profile.subdata(in: start.lowerBound..<end.upperBound), format: nil)
        as? [String: Any],
      let entitlements = plist["Entitlements"] as? [String: Any]
    else { return nil }
    return entitlements["aps-environment"] as? String
  }

  /// Records a tap on a wave, for Dart to open its group. Kept in
  /// `UserDefaults`, since a tap can launch Steady before the Flutter engine
  /// runs.
  fileprivate static func record(_ response: UNNotificationResponse) {
    guard response.actionIdentifier == UNNotificationDefaultActionIdentifier else { return }
    let groupId = response.notification.request.content.userInfo["groupId"] as? String
    UserDefaults.standard.set(groupId ?? "", forKey: openedKey)
    DispatchQueue.main.async { channel?.invokeMethod("waveOpened", arguments: nil) }
  }
}

/// Handles waves and passes anything else to the delegate that was there
/// before (the workout reminders', which passes on to the check-in reminder's
/// and the food estimates').
private final class WaveNotificationDelegate: NSObject, UNUserNotificationCenterDelegate {
  weak var previous: UNUserNotificationCenterDelegate?

  private func isWave(_ notification: UNNotification) -> Bool {
    notification.request.content.categoryIdentifier
      == SteadyWaveNotifications.categoryIdentifier
  }

  func userNotificationCenter(
    _ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
    withCompletionHandler completionHandler: @escaping () -> Void
  ) {
    if isWave(response.notification) {
      SteadyWaveNotifications.record(response)
      SteadyNotificationOpens.record(response, kind: "wave")
      completionHandler()
    } else if let previous,
      previous.responds(
        to: #selector(
          UNUserNotificationCenterDelegate.userNotificationCenter(_:didReceive:withCompletionHandler:)
        ))
    {
      previous.userNotificationCenter?(
        center, didReceive: response, withCompletionHandler: completionHandler)
    } else {
      completionHandler()
    }
  }

  /// A wave that arrives while Steady is open shows as a banner too, without
  /// a sound: there's at most one a day, and nothing on most screens would
  /// say it otherwise.
  func userNotificationCenter(
    _ center: UNUserNotificationCenter, willPresent notification: UNNotification,
    withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
  ) {
    if isWave(notification) {
      completionHandler([.banner, .list])
    } else if let previous,
      previous.responds(
        to: #selector(
          UNUserNotificationCenterDelegate.userNotificationCenter(_:willPresent:withCompletionHandler:)
        ))
    {
      previous.userNotificationCenter?(
        center, willPresent: notification, withCompletionHandler: completionHandler)
    } else {
      completionHandler([])
    }
  }
}
