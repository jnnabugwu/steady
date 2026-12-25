import 'package:failures/failures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:groups_domain/groups_domain.dart';

/// A [GroupsMemberRepository] and the knobs the contract turns, over
/// whatever server the implementation has.
abstract interface class GroupsMemberHarness {
  /// The repository under test, on a new iPhone: no member yet.
  GroupsMemberRepository get repository;

  /// Whether the person has agreed.
  abstract bool consentGiven;

  /// Whether the server can't be reached.
  abstract bool offline;

  /// Whether Groups are switched off on the server.
  abstract bool turnedOff;

  /// The server's members: ID to name.
  Map<String, String> get names;

  /// How many requests reached the server for a member (App Attest's own
  /// aside).
  int get requests;

  /// The server bans [memberId].
  void ban(String memberId);

  /// The server deletes [memberId], from another iPhone or after 6 months.
  void forget(String memberId);
}

/// Runs the shared `GroupsMemberRepository` contract against what [build]
/// makes: the hosted repository over a stand-in server, and the domain's
/// in-memory one, so presentation tests rely on the same behaviour.
///
/// Test-only: never import it from `lib/src/`.
void runGroupsMemberRepositoryContractTests(
  GroupsMemberHarness Function() build,
) {
  late GroupsMemberHarness h;
  late GroupsMemberRepository repository;

  setUp(() {
    h = build();
    repository = h.repository;
  });

  T ok<T>(Result<T> result) => switch (result) {
    Ok(:final value) => value,
    Err(:final failure) => fail('Expected Ok, got $failure'),
  };
  Matcher failsWith<F extends GroupsFailure>() =>
      isA<Err<Unit>>().having((e) => e.failure, 'failure', isA<F>());

  Future<String> created([String name = 'Maya']) async {
    ok(await repository.createMember(name));
    final id = ok(await repository.memberId());
    return id!;
  }

  group('GroupsMemberRepository contract', () {
    test('a new iPhone has no member, and asking sends nothing', () async {
      expect(ok(await repository.memberId()), isNull);
      expect(h.requests, 0);
    });

    test('creating makes one member, with the name trimmed', () async {
      final id = await created('  Maya ');
      expect(h.names, {id: 'Maya'});
    });

    test('creating again keeps the member and changes the name', () async {
      final id = await created();
      expect(await created('Mina'), id);
      expect(h.names, {id: 'Mina'});
    });

    test('two creates at once make one member', () async {
      await Future.wait([
        repository.createMember('Maya'),
        repository.createMember('Maya'),
      ]);
      expect(h.names, hasLength(1));
    });

    test('renaming changes the name; with no member it never makes '
        'one', () async {
      expect(
        await repository.renameMember('Mina'),
        failsWith<GroupsNotAMemberFailure>(),
      );
      expect(h.names, isEmpty);
      final id = await created();
      ok(await repository.renameMember('Mina'));
      expect(h.names, {id: 'Mina'});
    });

    test('a name of 24 characters is fine, emoji counted once; blank or '
        'longer is refused', () async {
      ok(await repository.createMember('🙂' * groupsMemberNameMaxLength));
      for (final name in ['', '   ', 'a' * (groupsMemberNameMaxLength + 1)]) {
        expect(
          await repository.renameMember(name),
          failsWith<GroupsInvalidNameFailure>(),
          reason: '"$name"',
        );
      }
    });

    test('without consent, nothing is sent: not a create, not a '
        'rename', () async {
      h.consentGiven = false;
      expect(
        await repository.createMember('Maya'),
        failsWith<GroupsConsentNotGivenFailure>(),
      );
      expect(h.requests, 0);

      h.consentGiven = true;
      final id = await created();
      final before = h.requests;
      h.consentGiven = false;
      expect(
        await repository.createMember('Mina'),
        failsWith<GroupsConsentNotGivenFailure>(),
      );
      expect(
        await repository.renameMember('Mina'),
        failsWith<GroupsConsentNotGivenFailure>(),
      );
      expect(h.requests, before);
      expect(h.names, {id: 'Maya'});
    });

    test('deleting works without consent and while Groups are off', () async {
      await created();
      h
        ..consentGiven = false
        ..turnedOff = true;
      ok(await repository.deleteMember());
      expect(h.names, isEmpty);
      expect(ok(await repository.memberId()), isNull);
    });

    test('deleting with no member is fine, and sends nothing', () async {
      ok(await repository.deleteMember());
      expect(h.requests, 0);
    });

    test('a delete that fails keeps the member here, so it can be tried '
        'again', () async {
      final id = await created();
      h.offline = true;
      expect(
        await repository.deleteMember(),
        failsWith<GroupsOfflineFailure>(),
      );
      expect(ok(await repository.memberId()), id);
      h.offline = false;
      ok(await repository.deleteMember());
      expect(h.names, isEmpty);
      expect(ok(await repository.memberId()), isNull);
    });

    test('a member the server already deleted: a delete is done, not '
        'stuck', () async {
      h.forget(await created());
      ok(await repository.deleteMember());
      expect(ok(await repository.memberId()), isNull);
    });

    test('a member the server already deleted: a rename says so, and '
        'creating makes a new one', () async {
      final id = await created();
      h.forget(id);
      expect(
        await repository.renameMember('Mina'),
        failsWith<GroupsNotAMemberFailure>(),
      );
      expect(ok(await repository.memberId()), id);
      final next = await created('Mina');
      expect(next, isNot(id));
      expect(h.names, {next: 'Mina'});
    });

    test("a banned member stays: creating doesn't get around it, and "
        'neither does deleting', () async {
      final id = await created();
      h.ban(id);
      const banned = GroupsBannedFailure(appealCode: 'K7QM-2XRD');
      for (final result in [
        await repository.createMember('Someone else'),
        await repository.renameMember('Someone else'),
        await repository.deleteMember(),
        await repository.createMember('Someone else'),
      ]) {
        expect(
          result,
          isA<Err<Unit>>().having((e) => e.failure, 'failure', banned),
        );
      }
      expect(ok(await repository.memberId()), id);
      expect(h.names.keys.where((other) => other != id), isEmpty);
    });

    test('offline and switched off are their own failures, and make '
        'nobody', () async {
      h.offline = true;
      expect(
        await repository.createMember('Maya'),
        failsWith<GroupsOfflineFailure>(),
      );
      h
        ..offline = false
        ..turnedOff = true;
      expect(
        await repository.createMember('Maya'),
        failsWith<GroupsTurnedOffFailure>(),
      );
      expect(h.names, isEmpty);
      expect(ok(await repository.memberId()), isNull);
    });
  });
}
