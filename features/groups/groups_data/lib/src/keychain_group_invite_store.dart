import 'dart:convert';

import 'package:failures/failures.dart';
import 'package:flutter/services.dart';
import 'package:groups_data/src/group_invite_store.dart';
import 'package:groups_data/src/groups_keychain.dart';
import 'package:groups_data/src/groups_wire.dart';
import 'package:groups_domain/groups_domain.dart';

/// [GroupInviteStore] in the iPhone's Keychain ([GroupsKeychainItem]), in an
/// item of its own next to the member's. A code lets anyone into a group, so
/// it's kept like the secret, and iCloud Keychain gives the person's other
/// iPhones the same one.
///
/// The string is `[{"groupId", "code", "expiresAt"}, ...]`. An entry that
/// isn't that is left out, and contents that can't be read are none: the
/// person is then asked before a new code replaces one that works.
class KeychainGroupInviteStore implements GroupInviteStore {
  /// Creates the store. [account] is as in `KeychainGroupsCredentialsStore`.
  KeychainGroupInviteStore({this.account = 'invites', MethodChannel? channel})
    : _item = GroupsKeychainItem(
        account: account,
        what: "your groups' invite codes",
        channel: channel,
      );

  /// Which Keychain item this is.
  final String account;

  final GroupsKeychainItem _item;

  @override
  ResultFuture<List<GroupInvite>> read() async => switch (await _item.read()) {
    Ok(:final value) => Ok(value == null ? const [] : _decode(value)),
    Err(:final failure) => Err(failure),
  };

  @override
  ResultFuture<Unit> write(List<GroupInvite> invites) => _item.write(
    jsonEncode([
      for (final invite in invites)
        {
          'groupId': invite.groupId,
          'code': invite.code,
          'expiresAt': invite.expiresAt.toUtc().toIso8601String(),
        },
    ]),
  );

  @override
  ResultFuture<Unit> clear() => _item.delete();

  static List<GroupInvite> _decode(String stored) {
    try {
      return switch (jsonDecode(stored)) {
        final List<Object?> entries => [
          for (final entry in entries)
            if (entry case {'groupId': final String groupId})
              ?groupInviteFromJson(groupId, entry),
        ],
        _ => const [],
      };
    } on FormatException {
      return const [];
    }
  }
}
