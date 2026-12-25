import 'dart:async';

import 'package:failures/failures.dart';
import 'package:groups_domain/groups_domain.dart';

/// A [GroupsMemberRepository] with its server in memory, for tests of
/// anything built on it. `groups_data` runs the shared contract against it,
/// so it answers as the real one does.
class InMemoryGroupsMemberRepository implements GroupsMemberRepository {
  /// Creates it with consent already given, unless [consentGiven] is
  /// `false`.
  InMemoryGroupsMemberRepository({this.consentGiven = true});

  /// Whether the person has agreed. Without it nothing reaches [names].
  bool consentGiven;

  /// Every request's failure while set, as when offline or switched off.
  GroupsFailure? requestFailure;

  /// The member IDs that are banned.
  final Set<String> banned = {};

  /// The server's members: ID to name.
  final Map<String, String> names = {};

  /// How many requests reached the server.
  int requests = 0;

  /// Held by every create until completed, when set: lets a test look at a
  /// screen while its request is in flight.
  Completer<void>? holdCreates;

  /// Holds every delete until completed, when set.
  Completer<void>? holdDeletes;

  String? _memberId;
  var _made = 0;

  @override
  ResultFuture<String?> memberId() async => Ok(_memberId);

  @override
  ResultFuture<Unit> createMember(String name) async {
    if (holdCreates case final hold?) await hold.future;
    if (_memberId != null) {
      final renamed = await renameMember(name);
      if (renamed case Err(failure: GroupsNotAMemberFailure())) {
        // Gone from the server: a new one below.
      } else {
        return renamed;
      }
    }
    final refused = _refusal(name);
    if (refused != null) return Err(refused);
    final id = 'member-${++_made}';
    names[id] = name.trim();
    _memberId = id;
    return const Ok(unit);
  }

  @override
  ResultFuture<Unit> renameMember(String name) async {
    if (!consentGiven) return const Err(GroupsConsentNotGivenFailure());
    if (name.trim().isEmpty) return const Err(GroupsInvalidNameFailure());
    final id = _memberId;
    if (id == null) return const Err(GroupsNotAMemberFailure());
    final refused = _refusal(name, member: id);
    if (refused != null) return Err(refused);
    names[id] = name.trim();
    return const Ok(unit);
  }

  @override
  ResultFuture<Unit> deleteMember() async {
    final id = _memberId;
    if (id == null) return const Ok(unit);
    requests++;
    if (holdDeletes case final hold?) await hold.future;
    final failure = requestFailure;
    // Deleting works while Groups are switched off.
    if (failure != null && failure is! GroupsTurnedOffFailure) {
      return Err(failure);
    }
    if (banned.contains(id)) return const Err(_banned);
    names.remove(id);
    _memberId = null;
    return const Ok(unit);
  }

  static const _banned = GroupsBannedFailure(appealCode: 'K7QM-2XRD');

  GroupsFailure? _refusal(String name, {String? member}) {
    if (!consentGiven) return const GroupsConsentNotGivenFailure();
    final trimmed = name.trim();
    if (trimmed.isEmpty) return const GroupsInvalidNameFailure();
    requests++;
    if (requestFailure case final failure?) return failure;
    if (banned.contains(member)) return _banned;
    if (member != null && !names.containsKey(member)) {
      return const GroupsNotAMemberFailure();
    }
    return trimmed.runes.length > groupsMemberNameMaxLength
        ? const GroupsInvalidNameFailure()
        : null;
  }
}
