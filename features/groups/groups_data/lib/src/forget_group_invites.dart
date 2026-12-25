import 'package:failures/failures.dart';
import 'package:groups_data/src/group_invite_store.dart';
import 'package:groups_domain/groups_domain.dart';

/// Forgets the codes in [store] that [ended] says can't work any more, and
/// keeps the rest.
///
/// Best effort: a copy that can't be forgotten now is never shown (the
/// server's expiry doesn't match it), and the next look at the groups tries
/// again.
Future<void> forgetGroupInvites(
  GroupInviteStore store,
  bool Function(GroupInvite invite) ended,
) async {
  if (await store.read() case Ok(value: final kept)) {
    final working = [
      for (final invite in kept)
        if (!ended(invite)) invite,
    ];
    if (working.length == kept.length) return;
    // An empty list is no item at all.
    working.isEmpty ? await store.clear() : await store.write(working);
  }
}
