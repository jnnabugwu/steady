import Flutter
import Foundation
import Security

/// The `steady/groups_keychain` platform channel (#409), iOS only: one small
/// string per account in the Keychain, for the Groups member's ID and
/// secret. The Dart side, which owns what the string means, is
/// `KeychainGroupsCredentialsStore` in `groups_data`; change both together.
///
/// The item is **synchronizable**: iCloud Keychain carries it to the
/// person's other iPhones when they use it, and with it off the item just
/// stays on this iPhone. It outlives deleting the app. Readable after the
/// first unlock since a restart, because Steady can run in the background
/// while the phone is locked (a check-in answered on the lock screen).
///
/// Methods, all with `{account}`:
/// - `read` returns the string, or `nil` when there's none.
/// - `write`, also with `{value}`, adds it or replaces it.
/// - `delete` removes it. None there is fine.
///
/// Errors are `FlutterError`s: `invalidInput` for missing arguments, and
/// `keychain` with the `OSStatus` in `details`. The value is never in one.
enum SteadyGroupsKeychainChannel {
  private static let service = "com.jmagic.steady.groups"

  /// The Keychain can block, so it's never called on the main thread. Serial,
  /// so calls run in order.
  private static let queue = DispatchQueue(label: "steady.groups_keychain")

  /// Registers the channel. Called once from `AppDelegate`.
  static func register(with registry: FlutterPluginRegistry) {
    guard let registrar = registry.registrar(forPlugin: "SteadyGroupsKeychainChannel") else {
      return
    }
    let channel = FlutterMethodChannel(
      name: "steady/groups_keychain", binaryMessenger: registrar.messenger())
    channel.setMethodCallHandler { call, result in
      guard let args = call.arguments as? [String: Any],
        let account = args["account"] as? String, !account.isEmpty
      else {
        result(FlutterError(code: "invalidInput", message: "Expected {account}", details: nil))
        return
      }
      switch call.method {
      case "read":
        run(result) { try read(account) }
      case "write":
        guard let value = args["value"] as? String else {
          result(
            FlutterError(code: "invalidInput", message: "Expected {account, value}", details: nil))
          return
        }
        run(result) {
          try write(account, Data(value.utf8))
          return nil
        }
      case "delete":
        run(result) {
          try delete(account)
          return nil
        }
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private struct KeychainError: Error {
    let status: OSStatus
  }

  private static func run(_ result: @escaping FlutterResult, _ work: @escaping () throws -> String?)
  {
    queue.async {
      let answer: Any?
      do {
        answer = try work()
      } catch {
        let status = (error as? KeychainError)?.status
        answer = FlutterError(
          code: "keychain", message: "The Keychain refused", details: status.map { Int($0) })
      }
      DispatchQueue.main.async { result(answer) }
    }
  }

  private static func item(_ account: String) -> [String: Any] {
    [
      kSecClass as String: kSecClassGenericPassword,
      kSecAttrService as String: service,
      kSecAttrAccount as String: account,
      kSecAttrSynchronizable as String: true,
    ]
  }

  private static func read(_ account: String) throws -> String? {
    var query = item(account)
    query[kSecReturnData as String] = true
    query[kSecMatchLimit as String] = kSecMatchLimitOne
    var found: CFTypeRef?
    let status = SecItemCopyMatching(query as CFDictionary, &found)
    if status == errSecItemNotFound { return nil }
    guard status == errSecSuccess else { throw KeychainError(status: status) }
    guard let data = found as? Data else { return nil }
    return String(data: data, encoding: .utf8)
  }

  private static func write(_ account: String, _ value: Data) throws {
    let attributes: [String: Any] = [
      kSecValueData as String: value,
      kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlock,
    ]
    func update() -> OSStatus {
      SecItemUpdate(item(account) as CFDictionary, attributes as CFDictionary)
    }
    var status = update()
    if status == errSecItemNotFound {
      status = SecItemAdd(
        item(account).merging(attributes) { _, new in new } as CFDictionary, nil)
      // iCloud Keychain delivered one in between.
      if status == errSecDuplicateItem { status = update() }
    }
    guard status == errSecSuccess else { throw KeychainError(status: status) }
  }

  private static func delete(_ account: String) throws {
    let status = SecItemDelete(item(account) as CFDictionary)
    guard status == errSecSuccess || status == errSecItemNotFound else {
      throw KeychainError(status: status)
    }
  }
}
