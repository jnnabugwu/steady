import Flutter
import UIKit
import UserNotifications

/// Food estimates in the background (#231), iOS only: the
/// `steady/food_estimates` platform channel, the background task an
/// estimate's request runs under, and the local notification that says it's
/// ready while Steady isn't on screen. The Dart side is
/// `MethodChannelFoodEstimateNotifications` and `MethodChannelBackgroundWork`
/// in `features/food_log/food_log_data`; change both together.
///
/// Thin on purpose: when to post, the copy and what a tap opens are Dart's.
/// No server sends anything: the app posts the notification itself, from the
/// background task the estimate ran under.
///
/// Methods:
/// - `permission` returns `{status, asked}`: `status` is `notDetermined`,
///   `denied` or `allowed` (`provisional` and `ephemeral` count as
///   `allowed`), the same permission the check-in reminder uses; `asked` is
///   whether Steady already asked for estimates. Never asks.
/// - `requestPermission` shows iOS's sheet if it never has (alerts only, no
///   sound or badge), records that Steady asked, and returns the status.
/// - `markAsked` records that Steady asked, showing nothing ("Not now").
/// - `notifyReady` with `{id, title, body}` posts the meal's notification
///   now: no sound, not time-sensitive, replacing one for the same meal.
/// - `withdraw` with `{id}` removes the meal's notification.
/// - `takeOpenedMeals` returns the ids of meals whose notification was
///   tapped, oldest first, and forgets them.
/// - `beginBackgroundTask` with `{name}` returns the task's id, or `nil` when
///   iOS gave none; `endBackgroundTask` with `{id}` ends it. iOS gives about
///   30 seconds once Steady leaves the screen; when it runs out, the task is
///   ended here, and Dart sends the meal again on the next launch.
///
/// iOS → Dart: `mealsOpened`, no arguments.
enum SteadyFoodEstimates {
  static let categoryIdentifier = "steady.foodEstimateReady"
  private static let requestPrefix = "steady.foodEstimate."
  private static let openedKey = "steady.foodEstimate.openedMeals"
  private static let askedKey = "steady.foodEstimate.askedNotifications"

  private static let delegate = FoodEstimateNotificationDelegate()
  private static var channel: FlutterMethodChannel?
  /// Background tasks still open, ended by Dart or by their expiry. Main
  /// thread only.
  private static var tasks = Set<UIBackgroundTaskIdentifier>()

  /// Sets the notification-center delegate that catches a tap on a ready
  /// estimate. Called from `application(_:didFinishLaunchingWithOptions:)`
  /// before `SteadyCheckInReminder.install()`, which passes it everything
  /// that isn't a check-in reminder.
  static func install() {
    let center = UNUserNotificationCenter.current()
    delegate.previous = center.delegate
    center.delegate = delegate
  }

  /// Registers the channel. Called once from `AppDelegate`, next to the
  /// other runner-adjacent channels.
  static func register(with registry: FlutterPluginRegistry) {
    guard let registrar = registry.registrar(forPlugin: "SteadyFoodEstimates") else {
      return
    }
    let channel = FlutterMethodChannel(
      name: "steady/food_estimates", binaryMessenger: registrar.messenger())
    self.channel = channel
    channel.setMethodCallHandler { call, result in
      handle(call, result: result)
    }
  }

  private static func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let arguments = call.arguments as? [String: Any]
    switch call.method {
    case "permission":
      Task { @MainActor in
        result(["status": await status(), "asked": UserDefaults.standard.bool(forKey: askedKey)])
      }
    case "requestPermission":
      UserDefaults.standard.set(true, forKey: askedKey)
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
    case "notifyReady":
      guard let id = arguments?["id"] as? String, !id.isEmpty else {
        result(FlutterError(code: "notifyFailed", message: "No meal id", details: nil))
        return
      }
      let content = UNMutableNotificationContent()
      content.title = arguments?["title"] as? String ?? ""
      content.body = arguments?["body"] as? String ?? ""
      content.categoryIdentifier = categoryIdentifier
      content.threadIdentifier = categoryIdentifier
      content.userInfo = ["mealId": id]
      content.sound = nil
      content.interruptionLevel = .active
      Task { @MainActor in
        do {
          // No trigger: shown now.
          try await UNUserNotificationCenter.current().add(
            UNNotificationRequest(identifier: requestPrefix + id, content: content, trigger: nil))
          result(nil)
        } catch {
          result(
            FlutterError(
              code: "notifyFailed", message: error.localizedDescription, details: nil))
        }
      }
    case "withdraw":
      if let id = arguments?["id"] as? String {
        let center = UNUserNotificationCenter.current()
        center.removeDeliveredNotifications(withIdentifiers: [requestPrefix + id])
        center.removePendingNotificationRequests(withIdentifiers: [requestPrefix + id])
      }
      result(nil)
    case "takeOpenedMeals":
      let opened = UserDefaults.standard.stringArray(forKey: openedKey) ?? []
      UserDefaults.standard.removeObject(forKey: openedKey)
      result(opened)
    case "beginBackgroundTask":
      let name = arguments?["name"] as? String ?? "Food estimate"
      var task = UIBackgroundTaskIdentifier.invalid
      task = UIApplication.shared.beginBackgroundTask(withName: name) {
        // Out of time: end it, as iOS requires. The meal is still waiting
        // in Dart's file and is sent again on the next launch.
        end(task)
      }
      if task == .invalid {
        result(nil)
      } else {
        tasks.insert(task)
        result(task.rawValue)
      }
    case "endBackgroundTask":
      if let raw = arguments?["id"] as? Int {
        end(UIBackgroundTaskIdentifier(rawValue: raw))
      }
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private static func end(_ task: UIBackgroundTaskIdentifier) {
    guard tasks.remove(task) != nil else { return }
    UIApplication.shared.endBackgroundTask(task)
  }

  private static func status() async -> String {
    switch await UNUserNotificationCenter.current().notificationSettings().authorizationStatus {
    case .notDetermined: return "notDetermined"
    case .denied: return "denied"
    default: return "allowed"
    }
  }

  /// Records a tap on a ready estimate's notification, for Dart to open its
  /// review. Kept in `UserDefaults`, since a tap can launch Steady before
  /// the Flutter engine runs.
  fileprivate static func record(_ response: UNNotificationResponse) {
    guard response.actionIdentifier == UNNotificationDefaultActionIdentifier,
      let id = response.notification.request.content.userInfo["mealId"] as? String
    else { return }
    let opened = UserDefaults.standard.stringArray(forKey: openedKey) ?? []
    UserDefaults.standard.set(opened.filter { $0 != id } + [id], forKey: openedKey)
    DispatchQueue.main.async { channel?.invokeMethod("mealsOpened", arguments: nil) }
  }
}

/// Handles ready estimates and passes anything else to the delegate that
/// was there before.
private final class FoodEstimateNotificationDelegate: NSObject,
  UNUserNotificationCenterDelegate
{
  weak var previous: UNUserNotificationCenterDelegate?

  private func isEstimate(_ notification: UNNotification) -> Bool {
    notification.request.content.categoryIdentifier == SteadyFoodEstimates.categoryIdentifier
  }

  func userNotificationCenter(
    _ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
    withCompletionHandler completionHandler: @escaping () -> Void
  ) {
    if isEstimate(response.notification) {
      SteadyFoodEstimates.record(response)
      SteadyNotificationOpens.record(response, kind: "foodEstimate")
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

  /// Dart posts one only when Steady isn't on screen. If Steady came back in
  /// the moment it was posted, it still shows, so the person hears once.
  func userNotificationCenter(
    _ center: UNUserNotificationCenter, willPresent notification: UNNotification,
    withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
  ) {
    if isEstimate(notification) {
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
