import 'package:freezed_annotation/freezed_annotation.dart';

part 'group_invite.freezed.dart';

/// How many characters an invite code has.
const int groupInviteCodeLength = 8;

/// A group's working invite code: anyone who has it can join until it
/// expires or the group is full. Never logged, never in a URL or an event.
@freezed
abstract class GroupInvite with _$GroupInvite {
  /// Creates an invite.
  const factory GroupInvite({
    /// The group it opens.
    required String groupId,

    /// The code as the server made it, like `K7QM4XRD`.
    required String code,

    /// When it stops working.
    required DateTime expiresAt,
  }) = _GroupInvite;

  const GroupInvite._();

  /// The code as people read it: `K7QM-4XRD`.
  String get displayCode => code.length == groupInviteCodeLength
      ? '${code.substring(0, 4)}-${code.substring(4)}'
      : code;
}

/// What someone typed or pasted as a code to send: upper case, without
/// spaces or dashes. `null` when it can't be a code, so nothing is sent and
/// none of the day's tries is used. Which characters a code can have is the
/// server's to say, so any letter or digit passes.
String? readGroupInviteCode(String typed) {
  final code = typed
      .replaceAll(RegExp(r'[\s\p{Pd}\p{Cf}]', unicode: true), '')
      .toUpperCase();
  return RegExp('^[0-9A-Z]{$groupInviteCodeLength}\$').hasMatch(code)
      ? code
      : null;
}
