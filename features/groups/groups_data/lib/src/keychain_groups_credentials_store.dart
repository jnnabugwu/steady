import 'dart:convert';

import 'package:failures/failures.dart';
import 'package:flutter/services.dart';
import 'package:groups_data/src/groups_credentials.dart';
import 'package:groups_domain/groups_domain.dart';

/// [GroupsCredentialsStore] in the iPhone's Keychain, over the
/// `steady/groups_keychain` channel
/// (`app/ios/Runner/GroupsKeychainChannel.swift`; change both together).
///
/// One item, marked synchronizable: iCloud Keychain carries it to the
/// person's other iPhones when they use it, and it stays on this one when
/// they don't. It outlives deleting the app, so a reinstall is still the
/// same member. **Never in a file, `UserDefaults` or CloudKit.**
///
/// Read every time, never cached: another iPhone may have changed it.
///
/// The channel, all with `{account}`:
/// - `read` answers the stored string, or `null` when there's none;
/// - `write`, also with `{value}`, adds or replaces it;
/// - `delete` removes it, and is fine with none.
///
/// The string is `{"memberId": ..., "secret": ...}`, one item for both so
/// they can never disagree. Contents that aren't that read as none.
class KeychainGroupsCredentialsStore implements GroupsCredentialsStore {
  /// Creates the store. [account] names the Keychain item: only a check on a
  /// real device passes another, so it can't touch the person's own.
  KeychainGroupsCredentialsStore({
    this.account = 'member',
    MethodChannel? channel,
  }) : _channel = channel ?? const MethodChannel(channelName);

  /// The channel's name.
  static const String channelName = 'steady/groups_keychain';

  /// Which Keychain item this is.
  final String account;

  final MethodChannel _channel;

  @override
  ResultFuture<GroupsCredentials?> read() =>
      _call("Couldn't read your group membership from the Keychain", () async {
        final stored = await _channel.invokeMethod<String>('read', {
          'account': account,
        });
        return stored == null ? null : _decode(stored);
      });

  @override
  ResultFuture<Unit> write(GroupsCredentials credentials) =>
      _call("Couldn't save your group membership to the Keychain", () async {
        await _channel.invokeMethod<void>('write', {
          'account': account,
          'value': jsonEncode({
            'memberId': credentials.memberId,
            'secret': credentials.secret,
          }),
        });
        return unit;
      });

  @override
  ResultFuture<Unit> clear() => _call(
    "Couldn't remove your group membership from the Keychain",
    () async {
      await _channel.invokeMethod<void>('delete', {'account': account});
      return unit;
    },
  );

  static GroupsCredentials? _decode(String stored) {
    try {
      return switch (jsonDecode(stored)) {
        {'memberId': final Object? id, 'secret': final Object? secret} =>
          GroupsCredentials.tryParse(id, secret),
        _ => null,
      };
    } on FormatException {
      return null;
    }
  }

  static Future<Result<T>> _call<T>(
    String what,
    Future<T> Function() invoke,
  ) async {
    try {
      return Ok(await invoke());
    } on Object catch (error) {
      return Err(GroupsStorageFailure(what, cause: error));
    }
  }
}
