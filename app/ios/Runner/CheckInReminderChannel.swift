import Flutter
import UIKit
import UserNotifications

/// The check-in reminder (#211), iOS only: the `steady/checkin_reminder`
/// platform channel, and the notification-center delegate that catches an
/// answer given on the notification. The Dart side is
/// `MethodChannelReminderScheduler` in `features/reminder/reminder_data`;
/// change both together.
///
/// **Why answers are kept here.** Tapping Went well, Partly or Not today
/// launches Steady in the background if it isn't running, and with the
/// UIScene setup that starts no Flutter engine. So the delegate writes the
/// answer to `UserDefaults` and calls iOS back. Dart saves it as that day's
/// check-in the next time it runs (`ReminderSync`), then clears it. If the
/// engine is running, `answersArrived` tells it at once. Thin on purpose:
/// which days, the copy and what a status means are all Dart's.
///
/// Methods:
/// - `permission` returns `notDetermined`, `denied` or `allowed`
///   (`provisional` and `ephemeral` count as `allowed`). Never asks.
/// - `requestPermission` shows the sheet if it never has (alerts only, no
///   sound or badge), then returns the same.
/// - `schedule` with `{reminders: [{date: "yyyy-MM-dd", hour, minute}],
///   title, body}` removes every pending check-in reminder and adds one
///   per entry: a one-off calendar trigger at that local date and time,
///   silent, in the check-in category, with the date in `userInfo`.
/// - `pendingAnswers` returns `[{date, status, answeredAt}]`, at most one
///   per date (the latest), oldest first. `answeredAt` is ms since epoch.
/// - `clearAnswers` with `{answers: [{date, answeredAt}]}` removes each
///   entry still holding that `answeredAt`, so one given again meanwhile
///   is kept.
/// - `openSettings` opens Steady's notification settings.
///
/// iOS → Dart: `answersArrived`, no arguments.
enum SteadyCheckInReminder {
  static let categoryIdentifier = "steady.checkInReminder"
  /// A reminder about the week's promise (#398): the same answers, worded
  /// for a promise.
  static let promiseCategoryIdentifier = "steady.checkInReminder.promise"
  private static let requestPrefix = "steady.checkInReminder."
  private static let pendingKey = "steady.checkInReminder.pendingAnswers"

  /// The three answers: wire status, title (the check-in card's labels)
  /// and SF Symbol. Registered at launch, before Dart runs, so the titles
  /// live here.
  private static let answers: [(status: String, title: String, symbol: String)] = [
    ("logged", "Went well", "checkmark.circle"),
    ("partial", "Partly", "circle.lefthalf.filled"),
    ("skipped", "Not today", "minus.circle"),
  ]

  private static let delegate = CheckInReminderNotificationDelegate()
  private static var channel: FlutterMethodChannel?

  /// Sets the notification-center delegate.
  /// Called from `application(_:didFinishLaunchingWithOptions:)`, before it
  /// returns: iOS delivers an answer given while Steady wasn't running to
  /// the delegate set by then.
  static func install() {
    let center = UNUserNotificationCenter.current()
    delegate.previous = center.delegate
    center.delegate = delegate
  }

  private static let promiseTitles = [
    "logged": "Kept it", "partial": "Partly", "skipped": "Not today",
  ]

  static var promiseCategory: UNNotificationCategory {
    let actions = answers.map { answer in
      UNNotificationAction(
        identifier: answer.status, title: promiseTitles[answer.status] ?? answer.title,
        options: [], icon: UNNotificationActionIcon(systemImageName: answer.symbol))
    }
    return UNNotificationCategory(
      identifier: promiseCategoryIdentifier, actions: actions, intentIdentifiers: [],
      options: [])
  }

  /// The answers' category, with its three actions. Registered with every
  /// other category in one call (`SteadyNotificationCategories.register()`,
  /// `AppDelegate.swift`), since `setNotificationCategories` replaces the
  /// whole set.
  static var category: UNNotificationCategory {
    let actions = answers.map { answer in
      UNNotificationAction(
        identifier: answer.status, title: answer.title, options: [],
        icon: UNNotificationActionIcon(systemImageName: answer.symbol))
    }
    return UNNotificationCategory(
      identifier: categoryIdentifier, actions: actions, intentIdentifiers: [],
      options: [])
  }

  /// Registers the channel. Called once from `AppDelegate`, next to the
  /// other runner-adjacent channels.
  static func register(with registry: FlutterPluginRegistry) {
    guard let registrar = registry.registrar(forPlugin: "SteadyCheckInReminder") else {
      return
    }
    let channel = FlutterMethodChannel(
      name: "steady/checkin_reminder", binaryMessenger: registrar.messenger())
    self.channel = channel
    channel.setMethodCallHandler { call, result in
      handle(call, result: result)
    }
  }

  private static func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let arguments = call.arguments as? [String: Any]
    switch call.method {
    case "permission":
      Task { @MainActor in result(await permission()) }
    case "requestPermission":
      Task { @MainActor in
        do {
          _ = try await UNUserNotificationCenter.current().requestAuthorization(
            options: [.alert])
          result(await permission())
        } catch {
          result(
            FlutterError(
              code: "requestPermissionFailed", message: error.localizedDescription,
              details: nil))
        }
      }
    case "schedule":
      let reminders = arguments?["reminders"] as? [[String: Any]] ?? []
      let title = arguments?["title"] as? String ?? ""
      let body = arguments?["body"] as? String ?? ""
      Task { @MainActor in
        do {
          try await schedule(reminders, title: title, body: body)
          result(nil)
        } catch {
          result(
            FlutterError(
              code: "scheduleFailed", message: error.localizedDescription, details: nil))
        }
      }
    case "pendingAnswers":
      result(
        pending().sorted {
          ($0["answeredAt"] as? Int ?? 0) < ($1["answeredAt"] as? Int ?? 0)
        })
    case "clearAnswers":
      let cleared = arguments?["answers"] as? [[String: Any]] ?? []
      let keys = Set(
        cleared.compactMap { entry -> String? in
          guard let date = entry["date"] as? String,
            let answeredAt = entry["answeredAt"] as? Int
          else { return nil }
          return "\(date)@\(answeredAt)"
        })
      savePending(
        pending().filter { entry in
          !keys.contains(
            "\(entry["date"] as? String ?? "")@\(entry["answeredAt"] as? Int ?? 0)")
        })
      result(nil)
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

  private static func permission() async -> String {
    switch await UNUserNotificationCenter.current().notificationSettings().authorizationStatus {
    case .notDetermined: return "notDetermined"
    case .denied: return "denied"
    default: return "allowed"
    }
  }

  private static func schedule(_ reminders: [[String: Any]], title: String, body: String)
    async throws
  {
    let center = UNUserNotificationCenter.current()
    let stale = await center.pendingNotificationRequests()
      .map(\.identifier)
      .filter { $0.hasPrefix(requestPrefix) }
    center.removePendingNotificationRequests(withIdentifiers: stale)
    for reminder in reminders {
      guard let date = reminder["date"] as? String,
        let hour = reminder["hour"] as? Int,
        let minute = reminder["minute"] as? Int,
        case let parts = date.split(separator: "-").compactMap({ Int($0) }),
        parts.count == 3
      else { continue }
      let content = UNMutableNotificationContent()
      let promise = reminder["promise"] as? String
      content.title = promise == nil ? title : "Did you keep your promise?"
      content.body = promise ?? body
      content.categoryIdentifier =
        promise == nil ? categoryIdentifier : promiseCategoryIdentifier
      content.threadIdentifier = categoryIdentifier
      content.userInfo = ["date": date]
      content.sound = nil
      let trigger = UNCalendarNotificationTrigger(
        dateMatching: DateComponents(
          year: parts[0], month: parts[1], day: parts[2], hour: hour, minute: minute),
        repeats: false)
      try await center.add(
        UNNotificationRequest(
          identifier: requestPrefix + date, content: content, trigger: trigger))
    }
  }

  /// Records an answer given on a check-in reminder. Tapping the banner
  /// itself (no answer) or dismissing it records nothing.
  fileprivate static func record(_ response: UNNotificationResponse) {
    guard let status = answers.first(where: { $0.status == response.actionIdentifier })?.status,
      let date = response.notification.request.content.userInfo["date"] as? String
    else { return }
    let answeredAt = Int(Date().timeIntervalSince1970 * 1000)
    savePending(
      pending().filter { $0["date"] as? String != date } + [
        ["date": date, "status": status, "answeredAt": answeredAt]
      ])
    DispatchQueue.main.async { channel?.invokeMethod("answersArrived", arguments: nil) }
  }

  private static func pending() -> [[String: Any]] {
    UserDefaults.standard.array(forKey: pendingKey) as? [[String: Any]] ?? []
  }

  private static func savePending(_ entries: [[String: Any]]) {
    UserDefaults.standard.set(entries, forKey: pendingKey)
  }
}

/// Handles check-in reminders and passes anything else to the delegate
/// that was there before (none today).
private final class CheckInReminderNotificationDelegate: NSObject,
  UNUserNotificationCenterDelegate
{
  weak var previous: UNUserNotificationCenterDelegate?

  private func isReminder(_ notification: UNNotification) -> Bool {
    [
      SteadyCheckInReminder.categoryIdentifier,
      SteadyCheckInReminder.promiseCategoryIdentifier,
    ].contains(notification.request.content.categoryIdentifier)
  }

  func userNotificationCenter(
    _ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
    withCompletionHandler completionHandler: @escaping () -> Void
  ) {
    if isReminder(response.notification) {
      SteadyCheckInReminder.record(response)
      SteadyNotificationOpens.record(response, kind: "checkIn")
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

  /// A reminder that arrives while Steady is open shows as a banner too:
  /// answering it is still one tap.
  func userNotificationCenter(
    _ center: UNUserNotificationCenter, willPresent notification: UNNotification,
    withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
  ) {
    if isReminder(notification) {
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
