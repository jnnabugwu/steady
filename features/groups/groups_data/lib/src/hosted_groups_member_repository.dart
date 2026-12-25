import 'dart:async';

import 'package:failures/failures.dart';
import 'package:groups_data/src/group_invite_store.dart';
import 'package:groups_data/src/groups_client.dart';
import 'package:groups_data/src/groups_credentials.dart';
import 'package:groups_data/src/groups_wire.dart';
import 'package:groups_domain/groups_domain.dart';

/// [GroupsMemberRepository] over Steady's server ([GroupsClient]) and the
/// Keychain ([GroupsCredentialsStore]).
///
/// Creating, renaming and deleting run one at a time, in call order, so two
/// taps can't make two members.
class HostedGroupsMemberRepository implements GroupsMemberRepository {
  /// Creates the repository.
  ///
  /// `invites` are the group codes this iPhone keeps: deleting the member
  /// forgets them too.
  HostedGroupsMemberRepository({
    required this._client,
    required this._store,
    required this._invites,
  });

  final GroupsClient _client;
  final GroupsCredentialsStore _store;
  final GroupInviteStore _invites;

  Future<void> _queue = Future<void>.value();

  @override
  ResultFuture<String?> memberId() async => switch (await _store.read()) {
    Ok(:final value) => Ok(value?.memberId),
    Err(:final failure) => Err(failure),
  };

  @override
  ResultFuture<Unit> createMember(String name) =>
      _naming(name, (trimmed, stored) async {
        if (stored != null) {
          // Try the member already here first: a banned one must stay, and the
          // server is the only one who knows.
          final renamed = await _rename(stored, trimmed);
          if (renamed case Err(failure: GroupsNotAMemberFailure())) {
            // The server doesn't know them any more: make a new one below. The
            // old secret is replaced only once there's a new one.
          } else {
            return renamed;
          }
        }
        switch (await _client.createMember(trimmed)) {
          case Err(:final failure):
            return Err(failure);
          case Ok(value: final made):
            final saved = await _store.write(made);
            if (saved is Err<Unit>) {
              // Nobody could ever use or delete this member: take the name back
              // off the server. Best effort; unused members go after 6 months.
              await _delete(made);
            }
            return saved;
        }
      });

  @override
  ResultFuture<Unit> renameMember(String name) => _naming(
    name,
    (trimmed, stored) async => stored == null
        ? const Err(GroupsNotAMemberFailure())
        : await _rename(stored, trimmed),
  );

  @override
  ResultFuture<Unit> deleteMember() => _run(() async {
    final GroupsCredentials? stored;
    switch (await _store.read()) {
      case Ok(:final value):
        stored = value;
      case Err(:final failure):
        return Err(failure);
    }
    if (stored == null) return await _invites.clear();
    return switch (await _delete(stored)) {
      // "No such member" is what a delete whose answer got lost says the
      // second time: their data is gone either way.
      Ok() || Err(failure: GroupsNotAMemberFailure()) => await _forget(),
      Err(:final failure) => Err(failure),
    };
  });

  /// The codes first: if either can't be forgotten, the member is still here
  /// and the delete can be tried again.
  ResultFuture<Unit> _forget() async => switch (await _invites.clear()) {
    Ok() => await _store.clear(),
    Err(:final failure) => Err(failure),
  };

  /// Runs [op] with a usable [name] and the stored member, once consent is
  /// given. Without it, not even the Keychain is read.
  ResultFuture<Unit> _naming(
    String name,
    ResultFuture<Unit> Function(String name, GroupsCredentials? stored) op,
  ) => _run(() async {
    if (!_client.hasConsent) return const Err(GroupsConsentNotGivenFailure());
    final stored = await _store.read();
    switch (stored) {
      case Err(:final failure):
        return Err(failure);
      case Ok(:final value):
        final trimmed = name.trim();
        if (trimmed.isEmpty) return const Err(GroupsInvalidNameFailure());
        return await op(trimmed, value);
    }
  });

  ResultFuture<Unit> _rename(GroupsCredentials member, String name) async =>
      _unit(
        await _client.send(
          'PATCH',
          GroupsWire.mePath,
          credentials: member,
          needsConsent: true,
          json: {'name': name},
        ),
      );

  ResultFuture<Unit> _delete(GroupsCredentials member) async => _unit(
    await _client.send(
      'DELETE',
      GroupsWire.mePath,
      credentials: member,
      needsConsent: false,
    ),
  );

  static Result<Unit> _unit(Result<Object?> result) => switch (result) {
    Ok() => const Ok(unit),
    Err(:final failure) => Err(failure),
  };

  Future<Result<Unit>> _run(Future<Result<Unit>> Function() op) {
    final next = _queue.then((_) => op());
    _queue = next.then<void>((_) {}, onError: (Object _) {});
    return next;
  }
}
