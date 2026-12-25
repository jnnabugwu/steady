import 'package:failures/failures.dart';
import 'package:flutter/services.dart';
import 'package:groups_domain/groups_domain.dart';

/// One item in the iPhone's Keychain, over the `steady/groups_keychain`
/// channel (`app/ios/Runner/GroupsKeychainChannel.swift`; change both
/// together).
///
/// The item is marked synchronizable: iCloud Keychain carries it to the
/// person's other iPhones when they use it, and it stays on this one when
/// they don't. It outlives deleting the app. **Never in a file,
/// `UserDefaults` or CloudKit.**
///
/// Read every time, never cached: another iPhone may have changed it.
///
/// The channel, all with `{account}`:
/// - `read` answers the stored string, or `null` when there's none;
/// - `write`, also with `{value}`, adds or replaces it;
/// - `delete` removes it, and is fine with none.
class GroupsKeychainItem {
  /// The item called [account]. [what] names it in a failure's message.
  GroupsKeychainItem({
    required this.account,
    required this.what,
    MethodChannel? channel,
  }) : _channel = channel ?? const MethodChannel(channelName);

  /// The channel's name.
  static const String channelName = 'steady/groups_keychain';

  /// Which Keychain item this is.
  final String account;

  /// What it holds, for a failure's message: "your group membership".
  final String what;

  final MethodChannel _channel;

  /// The stored string, or `null` when there's none.
  ResultFuture<String?> read() => _call(
    "Couldn't read $what from the Keychain",
    () => _channel.invokeMethod<String>('read', {'account': account}),
  );

  /// Stores [value] in place of any other.
  ResultFuture<Unit> write(String value) =>
      _call("Couldn't save $what to the Keychain", () async {
        await _channel.invokeMethod<void>('write', {
          'account': account,
          'value': value,
        });
        return unit;
      });

  /// Removes the item.
  ResultFuture<Unit> delete() =>
      _call("Couldn't remove $what from the Keychain", () async {
        await _channel.invokeMethod<void>('delete', {'account': account});
        return unit;
      });

  static Future<Result<T>> _call<T>(
    String message,
    Future<T> Function() invoke,
  ) async {
    try {
      return Ok(await invoke());
    } on Object catch (error) {
      return Err(GroupsStorageFailure(message, cause: error));
    }
  }
}
