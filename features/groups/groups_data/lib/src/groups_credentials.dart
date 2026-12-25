import 'package:failures/failures.dart';
import 'package:flutter/foundation.dart';

/// What proves a groups request is this member's: their random ID and the
/// 256-bit secret the server sent once and keeps only a hash of.
///
/// Stays in this package. [toString] leaves the secret out, so it can't
/// reach a log by accident.
@immutable
class GroupsCredentials {
  const GroupsCredentials._(this.memberId, this.secret);

  /// The credentials, or `null` when either part isn't the shape the server
  /// makes: a UUID, and 32 bytes as unpadded base64url.
  static GroupsCredentials? tryParse(Object? memberId, Object? secret) =>
      memberId is String &&
          secret is String &&
          _memberIdShape.hasMatch(memberId) &&
          _secretShape.hasMatch(secret)
      ? GroupsCredentials._(memberId, secret)
      : null;

  static final RegExp _memberIdShape = RegExp(
    r'^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$',
    caseSensitive: false,
  );
  static final RegExp _secretShape = RegExp(r'^[A-Za-z0-9_-]{43}$');

  /// The member's ID, as the server made it.
  final String memberId;

  /// The member's secret. Only ever put in a request header or the Keychain.
  final String secret;

  @override
  bool operator ==(Object other) =>
      other is GroupsCredentials &&
      other.memberId == memberId &&
      other.secret == secret;

  @override
  int get hashCode => Object.hash(memberId, secret);

  @override
  String toString() => 'GroupsCredentials(secret hidden)';
}

/// Where the member's [GroupsCredentials] are kept. Failures are
/// `GroupsStorageFailure`s.
abstract interface class GroupsCredentialsStore {
  /// The stored credentials, or `null` when there are none. An error is not
  /// "none": treating it so would make a second member.
  ResultFuture<GroupsCredentials?> read();

  /// Stores [credentials] in place of any others.
  ResultFuture<Unit> write(GroupsCredentials credentials);

  /// Forgets them. Nothing stored is fine.
  ResultFuture<Unit> clear();
}
