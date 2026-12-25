import 'dart:convert';

import 'package:failures/failures.dart';
import 'package:flutter/services.dart';
import 'package:groups_data/src/groups_credentials.dart';
import 'package:groups_data/src/groups_keychain.dart';

/// [GroupsCredentialsStore] in the iPhone's Keychain ([GroupsKeychainItem]):
/// a reinstall, or another iPhone on iCloud Keychain, is still the same
/// member.
///
/// The string is `{"memberId": ..., "secret": ...}`, one item for both so
/// they can never disagree. Contents that aren't that read as none.
class KeychainGroupsCredentialsStore implements GroupsCredentialsStore {
  /// Creates the store. [account] names the Keychain item: only a check on a
  /// real device passes another, so it can't touch the person's own.
  KeychainGroupsCredentialsStore({
    this.account = 'member',
    MethodChannel? channel,
  }) : _item = GroupsKeychainItem(
         account: account,
         what: 'your group membership',
         channel: channel,
       );

  /// The channel's name.
  static const String channelName = GroupsKeychainItem.channelName;

  /// Which Keychain item this is.
  final String account;

  final GroupsKeychainItem _item;

  @override
  ResultFuture<GroupsCredentials?> read() async => switch (await _item.read()) {
    Ok(:final value) => Ok(value == null ? null : _decode(value)),
    Err(:final failure) => Err(failure),
  };

  @override
  ResultFuture<Unit> write(GroupsCredentials credentials) => _item.write(
    jsonEncode({
      'memberId': credentials.memberId,
      'secret': credentials.secret,
    }),
  );

  @override
  ResultFuture<Unit> clear() => _item.delete();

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
}
