import Flutter
import UIKit
import UserNotifications

/// The workout reminders (#295), iOS only: the `steady/workout_reminder`
/// platform channel, and the notification-center delegate that catches an
/// answer given on the evening question. The Dart side is
/// `MethodChannelWorkoutReminderScheduler` in
/// `features/workout_reminder/workout_reminder_data`; change both together.
///
/// It is separate from the check-in reminder (`CheckInReminderChannel.swift`,
/// #211, whose three lock-screen actions are used) and from the food
/// estimates (`FoodEstimateChannel.swift`, #231): its own channel, its own
/// two notification categories, its own pending-answer key and its own
/// request-identifier prefix. **It changes nothing of theirs.**
///
/// **Delegate chain.** `AppDelegate` installs the food estimates' delegate,
/// then the check-in reminder's, then this one. Each handles only its own
/// category and passes everything else to the delegate that was there
/// before, so this delegate sees every notification first, answers for the
/// two workout categories and hands the rest down the chain unchanged.
///
/// **Categories.** `setNotificationCategories` replaces the whole set, and
/// the check-in reminder registers its own at launch, so this file adds its
/// two to whatever is registered (`registerCategories`) instead of setting
/// them outright, again before every schedule.
///
/// **Why answers are kept here.** Tapping "Yes, I did" launches Steady in the
/// background if it isn't running, and with the UIScene setup that starts no
/// Flutter engine. So the delegate writes the answer to `UserDefaults` and
/// calls iOS back. Dart saves it as a "yes" for each item the question named
/// the next time it runs (`WorkoutReminderSync`), then clears it. If the
/// engine is running, `answersArrived` tells it at once. "Not today" is never
/// kept: it saves nothing. Thin on purpose: which days, the copy and what a
/// "yes" means are all Dart's.
///
/// Methods:
/// - `permission` returns `notDetermined`, `denied` or `allowed`
///   (`provisional` and `ephemeral` count as `allowed`). Never asks.
/// - `requestPermission` shows the sheet if it never has (alerts only, no
///   sound or badge), then returns the same.
/// - `schedule` with `{notices: [{id, kind: "morning" | "evening", date:
///   "yyyy-MM-dd", hour, minute, title, body, itemIds: [String]}]}` removes
///   every pending workout notification and adds one per entry: a one-off
///   calendar trigger at that local date and time, silent. The evening's
///   category has the two actions; the morning's has none.
/// - `pendingAnswers` returns `[{date, status: "yes", itemIds, answeredAt}]`,
///   at most one per date (the latest), oldest first. `answeredAt` is ms
///   since epoch.
/// - `clearAnswers` with `{answers: [{date, answeredAt}]}` removes each entry
///   still holding that `answeredAt`, so one given again meanwhile is kept.
/// - `openSettings` opens Steady's notification settings.
///
/// iOS → Dart: `answersArrived`, no arguments.
enum SteadyWorkoutReminder {
  static let morningCategory = "steady.workoutReminder.morning"
  static let eveningCategory = "steady.workoutReminder.evening"
  private static let requestPrefix = "steady.workoutReminder."
  private static let pendingKey = "steady.workoutReminder.pendingAnswers"

  /// The evening's two actions. Registered at launch, before Dart runs, so
  /// the titles live here (they are `WorkoutReminderCopy.yesAction` and
  /// `notTodayAction` in Dart).
  private static let yesAction = "yes"
  private static let notTodayAction = "notToday"

  private static let delegate = WorkoutReminderNotificationDelegate()
  private static var channel: FlutterMethodChannel?

  private static var categories: Set<UNNotificationCategory> {
    let yes = UNNotificationAction(
      identifier: yesAction, title: "Yes, I did", options: [],
      icon: UNNotificationActionIcon(systemImageName: "checkmark.circle"))
    let notToday = UNNotificationAction(
      identifier: notTodayAction, title: "Not today", options: [],
      icon: UNNotificationActionIcon(systemImageName: "minus.circle"))
    return [
      UNNotificationCategory(
        identifier: morningCategory, actions: [], intentIdentifiers: [], options: []),
      UNNotificationCategory(
        identifier: eveningCategory, actions: [yes, notToday], intentIdentifiers: [],
        options: []),
    ]
  }

  /// Sets the notification-center delegate and adds the categories. Called
  /// from `application(_:didFinishLaunchingWithOptions:)` after the check-in
  /// reminder's `install()`, before it returns: iOS delivers an answer given
  /// while Steady wasn't running to the delegate set by then.
  static func install() {
    let center = UNUserNotificationCenter.current()
    delegate.previous = center.delegate
    center.delegate = delegate
    registerCategories()
  }

  /// Adds this file's categories to the ones already registered (the
  /// check-in reminder's), never replacing them. `completion` runs once the
  /// set is registered.
  private static func registerCategories(completion: (() -> Void)? = nil) {
    let center = UNUserNotificationCenter.current()
    center.getNotificationCategories { existing in
      let mine = categories
      let mineIds = Set(mine.map(\.identifier))
      center.setNotificationCategories(
        existing.filter { !mineIds.contains($0.identifier) }.union(mine))
      completion?()
    }
  }

  /// Registers the channel. Called once from `AppDelegate`, next to the
  /// other runner-adjacent channels.
  static func register(with registry: FlutterPluginRegistry) {
    guard let registrar = registry.registrar(forPlugin: "SteadyWorkoutReminder") else {
      return
    }
    let channel = FlutterMethodChannel(
      name: "steady/workout_reminder", binaryMessenger: registrar.messenger())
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
      let notices = arguments?["notices"] as? [[String: Any]] ?? []
      Task { @MainActor in
        do {
          try await schedule(notices)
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

  private static func schedule(_ notices: [[String: Any]]) async throws {
    let center = UNUserNotificationCenter.current()
    // The categories must be there before a notification that names one.
    await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
      registerCategories { continuation.resume() }
    }
    let stale = await center.pendingNotificationRequests()
      .map(\.identifier)
      .filter { $0.hasPrefix(requestPrefix) }
    center.removePendingNotificationRequests(withIdentifiers: stale)
    for notice in notices {
      guard let id = notice["id"] as? String,
        let kind = notice["kind"] as? String,
        let date = notice["date"] as? String,
        let hour = notice["hour"] as? Int,
        let minute = notice["minute"] as? Int,
        case let parts = date.split(separator: "-").compactMap({ Int($0) }),
        parts.count == 3
      else { continue }
      let content = UNMutableNotificationContent()
      content.title = notice["title"] as? String ?? ""
      content.body = notice["body"] as? String ?? ""
      content.categoryIdentifier = kind == "evening" ? eveningCategory : morningCategory
      content.threadIdentifier = "steady.workoutReminder"
      content.userInfo = [
        "date": date,
        "itemIds": notice["itemIds"] as? [String] ?? [],
      ]
      content.sound = nil
      let trigger = UNCalendarNotificationTrigger(
        dateMatching: DateComponents(
          year: parts[0], month: parts[1], day: parts[2], hour: hour, minute: minute),
        repeats: false)
      try await center.add(
        UNNotificationRequest(
          identifier: requestPrefix + id, content: content, trigger: trigger))
    }
  }

  /// Records "Yes, I did" given on an evening question. "Not today", tapping
  /// the banner itself (it opens Today) or dismissing it records nothing.
  fileprivate static func record(_ response: UNNotificationResponse) {
    guard response.actionIdentifier == yesAction,
      response.notification.request.content.categoryIdentifier == eveningCategory,
      let date = response.notification.request.content.userInfo["date"] as? String,
      let itemIds = response.notification.request.content.userInfo["itemIds"] as? [String],
      !itemIds.isEmpty
    else { return }
    let answeredAt = Int(Date().timeIntervalSince1970 * 1000)
    savePending(
      pending().filter { $0["date"] as? String != date } + [
        ["date": date, "status": "yes", "itemIds": itemIds, "answeredAt": answeredAt]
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

/// Handles the workout reminders' two categories and passes anything else to
/// the delegate that was there before (the check-in reminder's, which passes
/// on to the food estimates').
private final class WorkoutReminderNotificationDelegate: NSObject,
  UNUserNotificationCenterDelegate
{
  weak var previous: UNUserNotificationCenterDelegate?

  private func isWorkoutReminder(_ notification: UNNotification) -> Bool {
    let category = notification.request.content.categoryIdentifier
    return category == SteadyWorkoutReminder.morningCategory
      || category == SteadyWorkoutReminder.eveningCategory
  }

  func userNotificationCenter(
    _ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
    withCompletionHandler completionHandler: @escaping () -> Void
  ) {
    if isWorkoutReminder(response.notification) {
      SteadyWorkoutReminder.record(response)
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

  /// A workout reminder that arrives while Steady is open shows as a banner
  /// too: answering it is still one tap.
  func userNotificationCenter(
    _ center: UNUserNotificationCenter, willPresent notification: UNNotification,
    withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
  ) {
    if isWorkoutReminder(notification) {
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
