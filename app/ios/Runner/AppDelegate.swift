import CloudKit
import Flutter
import StoreKit
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Before returning: an answer given on a check-in reminder while Steady
    // wasn't running is delivered to the delegate set by then (#211), and so
    // is a tap on a ready food estimate (#231). The reminder's delegate is
    // installed last and passes everything else to the food estimates'.
    SteadyFoodEstimates.install()
    SteadyCheckInReminder.install()
    // The workout reminders' (#295), after both: it handles only its own two
    // categories and passes everything else down to them.
    SteadyWorkoutReminder.install()
    // Waves from friends (#414), last: only its own category, and everything
    // else goes down to the three above.
    SteadyWaveNotifications.install()
    SteadyNotificationCategories.register()
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  /// This iPhone's push token (#414). `super` still hands it to the plugins.
  override func application(
    _ application: UIApplication,
    didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data
  ) {
    super.application(
      application, didRegisterForRemoteNotificationsWithDeviceToken: deviceToken)
    SteadyWaveNotifications.didRegister(deviceToken: deviceToken)
  }

  override func application(
    _ application: UIApplication,
    didFailToRegisterForRemoteNotificationsWithError error: Error
  ) {
    super.application(application, didFailToRegisterForRemoteNotificationsWithError: error)
    SteadyWaveNotifications.didFailToRegister(error)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "SteadyAccountChannel") {
      SteadyAccountChannel.register(messenger: registrar.messenger())
    }
    SteadyHealthKitChannel.register(with: engineBridge.pluginRegistry)
    SteadyAppAttestChannel.register(with: engineBridge.pluginRegistry)
    SteadyGroupsKeychainChannel.register(with: engineBridge.pluginRegistry)
    SteadyCheckInReminder.register(with: engineBridge.pluginRegistry)
    SteadyWorkoutReminder.register(with: engineBridge.pluginRegistry)
    SteadyWaveNotifications.register(with: engineBridge.pluginRegistry)
    SteadySpeechChannel.register(with: engineBridge.pluginRegistry)
    SteadyLabelReaderChannel.register(with: engineBridge.pluginRegistry)
    SteadyBarcodeChannel.register(with: engineBridge.pluginRegistry)
    SteadyFoodEstimates.register(with: engineBridge.pluginRegistry)
    SteadyFoodPhoto.register(with: engineBridge.pluginRegistry)
    SteadySticker.register(with: engineBridge.pluginRegistry)
    SteadyReview.register(with: engineBridge.pluginRegistry)
    SteadyNotificationOpens.register(with: engineBridge.pluginRegistry)
    SteadyDanceVideo.register(with: engineBridge.pluginRegistry)
    SteadyStoryVideo.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "SteadyInstallChannel") {
      SteadyInstallChannel.register(messenger: registrar.messenger())
    }
    if let registrar = engineBridge.pluginRegistry.registrar(
      forPlugin: "SteadyCoachSubscriptionChannel")
    {
      SteadyCoachSubscriptionChannel.register(messenger: registrar.messenger())
    }
  }
}

/// The `steady/coach_subscription` platform channel, iOS only (#182): the
/// signed transaction that proves the coach's subscription to Steady's
/// proxy, which verifies Apple's signature itself. The Dart side is
/// `MethodChannelProxySubscriptionProof` in `packages/shared/steady_proxy`;
/// change both together.
///
/// Methods:
/// - `signedTransaction`, with `{"products": [String]}`: among StoreKit 2's
///   `Transaction.currentEntitlements`, the verified, unrevoked transaction
///   for one of those products that expires last, as its
///   `jwsRepresentation`, or `nil` when there's none. Thin: StoreKit reads
///   its own local copy; nothing is fetched or stored here.
private enum SteadyCoachSubscriptionChannel {
  static func register(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(
      name: "steady/coach_subscription", binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "signedTransaction":
        let arguments = call.arguments as? [String: Any]
        let products = Set(arguments?["products"] as? [String] ?? [])
        Task { @MainActor in result(await signedTransaction(products: products)) }
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private static func signedTransaction(products: Set<String>) async -> String? {
    var latest: (jws: String, expires: Date)?
    for await entitlement in Transaction.currentEntitlements {
      guard case .verified(let transaction) = entitlement,
        products.contains(transaction.productID),
        transaction.revocationDate == nil
      else { continue }
      let expires = transaction.expirationDate ?? .distantFuture
      if latest == nil || expires > latest!.expires {
        latest = (entitlement.jwsRepresentation, expires)
      }
    }
    return latest?.jws
  }
}

/// The `steady/install` platform channel, iOS only: where this copy of
/// Steady was installed from. Usage events go to PostHog from App Store and
/// TestFlight installs (and a debug build given a PostHog key), and never
/// when the source can't be read; the same binary can be either, so this is
/// asked at runtime. The Dart side is `MethodChannelInstallSource` in
/// `lib/usage_sharing.dart`; change both together.
///
/// Methods:
/// - `source` returns `testFlight`, `appStore`, `development` or `unknown`.
///   Debug builds are `development`. Otherwise StoreKit's `AppTransaction`
///   says: its `sandbox` environment is TestFlight. If that isn't
///   available or isn't verified, a `sandboxReceipt` App Store receipt still
///   marks a TestFlight install, and anything else is `unknown`, which
///   sends nothing.
/// - `appTransaction` returns a sandbox install's signed `AppTransaction`
///   (its JWS), or `nil`. The Dart side is `MethodChannelProxyInstallProof`
///   in `packages/shared/steady_proxy`.
private enum SteadyInstallChannel {
  static func register(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "steady/install", binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "source":
        Task { @MainActor in result(await source()) }
      case "appTransaction":
        Task { @MainActor in result(await sandboxAppTransaction()) }
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  /// The signed `AppTransaction` of a sandbox (TestFlight or App Review)
  /// install, which the proxy accepts in place of a subscription; `nil` on
  /// an App Store install, so it sends nothing.
  private static func sandboxAppTransaction() async -> String? {
    guard let verification = try? await AppTransaction.shared,
      case .verified(let transaction) = verification,
      transaction.environment == .sandbox
    else { return nil }
    return verification.jwsRepresentation
  }

  private static func source() async -> String {
    #if DEBUG
      return "development"
    #else
      if case .verified(let transaction)? = try? await AppTransaction.shared {
        switch transaction.environment {
        case .sandbox: return "testFlight"
        case .production: return "appStore"
        case .xcode: return "development"
        default: break
        }
      }
      return Bundle.main.appStoreReceiptURL?.lastPathComponent == "sandboxReceipt"
        ? "testFlight" : "unknown"
    #endif
  }
}

/// The `steady/account` platform channel (#53), iOS side. The Dart side is
/// `MethodChannelAccountStatusRepository` in `features/account/account_data`;
/// change both together. The macOS twin lives in
/// `macos/Runner/MainFlutterWindow.swift`.
///
/// Methods:
/// - `accountStatus` returns one of `available`, `noAccount`, `restricted`,
///   `temporarilyUnavailable`, `couldNotDetermine`, `notConfigured`.
/// - `openAccountSettings` opens Settings. iOS has no public URL for the Apple
///   Account screen, so this is `UIApplication.openSettingsURLString` (Steady's
///   own page in Settings), reached from the home screen's iCloud banner. The
///   Apple Account is at the top of Settings' main list from there.
///
/// **`SteadyCloudKitEnabled` (Info.plist, Bool).** `CKContainer.default()`
/// crashes the app when there's no iCloud/CloudKit entitlement and container,
/// and this build has neither yet. So unless `SteadyCloudKitEnabled` is `true`,
/// `accountStatus` answers `notConfigured` without touching CloudKit, and the
/// app never blocks on it. It's `false` in `Runner/Info.plist` today; #43 adds
/// the container and entitlement and flips it to `true` in the same change.
private enum SteadyAccountChannel {
  static func register(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "steady/account", binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "accountStatus":
        readAccountStatus(result)
      case "openAccountSettings":
        openAccountSettings(result)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private static var cloudKitEnabled: Bool {
    Bundle.main.object(forInfoDictionaryKey: "SteadyCloudKitEnabled") as? Bool ?? false
  }

  private static func readAccountStatus(_ result: @escaping FlutterResult) {
    guard cloudKitEnabled else {
      result("notConfigured")
      return
    }
    CKContainer.default().accountStatus { status, error in
      DispatchQueue.main.async {
        if let error = error {
          result(
            FlutterError(
              code: "accountStatusFailed", message: error.localizedDescription, details: nil))
          return
        }
        result(wireString(status))
      }
    }
  }

  private static func wireString(_ status: CKAccountStatus) -> String {
    switch status {
    case .available: return "available"
    case .noAccount: return "noAccount"
    case .restricted: return "restricted"
    case .couldNotDetermine: return "couldNotDetermine"
    default:
      // `.temporarilyUnavailable` is iOS 15+, newer than the deployment
      // target. Anything unknown is `couldNotDetermine`, which never blocks.
      if #available(iOS 15.0, *), status == .temporarilyUnavailable {
        return "temporarilyUnavailable"
      }
      return "couldNotDetermine"
    }
  }

  private static func openAccountSettings(_ result: @escaping FlutterResult) {
    guard let url = URL(string: UIApplication.openSettingsURLString) else {
      result(FlutterError(code: "openSettingsFailed", message: "No Settings URL", details: nil))
      return
    }
    UIApplication.shared.open(url) { opened in
      if opened {
        result(nil)
      } else {
        result(
          FlutterError(code: "openSettingsFailed", message: "Could not open Settings", details: nil))
      }
    }
  }
}

/// Which kinds of notification were tapped, for usage events: the
/// `steady/notification_opens` platform channel, iOS only. The Dart side is
/// `lib/notification_opens.dart`; change both together. Each notification
/// channel's delegate records its own kind.
///
/// Methods:
/// - `takeOpened` returns the kinds tapped since the last call, as
///   `[String]` (`NotificationKind`'s names in `packages/shared/analytics`),
///   and forgets them.
///
/// iOS → Dart: `opened`, no arguments.
///
/// Only the kind is kept, never what the notification said.
enum SteadyNotificationOpens {
  private static let openedKey = "steady.notificationOpens"
  private static var channel: FlutterMethodChannel?

  static func register(with registry: FlutterPluginRegistry) {
    guard let registrar = registry.registrar(forPlugin: "SteadyNotificationOpens") else {
      return
    }
    let channel = FlutterMethodChannel(
      name: "steady/notification_opens", binaryMessenger: registrar.messenger())
    self.channel = channel
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "takeOpened":
        let opened = UserDefaults.standard.stringArray(forKey: openedKey) ?? []
        UserDefaults.standard.removeObject(forKey: openedKey)
        result(opened)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  /// Records a tap on the notification itself; its buttons and dismissing it
  /// don't open Steady. Kept in `UserDefaults`, since a tap can launch Steady
  /// before the Flutter engine runs.
  static func record(_ response: UNNotificationResponse, kind: String) {
    guard response.actionIdentifier == UNNotificationDefaultActionIdentifier else { return }
    let opened = UserDefaults.standard.stringArray(forKey: openedKey) ?? []
    UserDefaults.standard.set(opened + [kind], forKey: openedKey)
    DispatchQueue.main.async { channel?.invokeMethod("opened", arguments: nil) }
  }
}

/// Every notification category with actions, registered in one call.
/// `setNotificationCategories` replaces the whole set, so no channel calls it
/// on its own: a second call could drop the first's categories, and the
/// check-in reminder's lock-screen answers (#211) with them. Called at launch
/// and before the workout reminders schedule (#295). The food estimates'
/// category has no actions, so it isn't registered.
enum SteadyNotificationCategories {
  static func register() {
    UNUserNotificationCenter.current().setNotificationCategories(
      SteadyWorkoutReminder.categories.union([
        SteadyCheckInReminder.category, SteadyCheckInReminder.promiseCategory,
        SteadyWaveNotifications.category,
      ]))
  }
}
