import 'dart:async';

import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_domain/testing.dart';
import 'package:groups_presentation/groups_presentation.dart';

void main() {
  late InMemoryGroupsConsentRepository consent;
  late ProviderContainer container;

  ProviderContainer make() => container = ProviderContainer.test(
    overrides: [groupsConsentRepositoryProvider.overrideWithValue(consent)],
  );

  Future<bool> given() => container.read(groupsConsentGivenProvider.future);

  GroupsConsentGiven notifier() =>
      container.read(groupsConsentGivenProvider.notifier);

  AsyncValue<bool> state() => container.read(groupsConsentGivenProvider);

  setUp(() => consent = InMemoryGroupsConsentRepository());

  group('reading', () {
    test('nothing stored: not given', () async {
      make();
      expect(await given(), isFalse);
    });

    test('the current version: given', () async {
      consent.agreed = GroupsConsent.currentVersion;
      make();
      expect(await given(), isTrue);
      expect(isGroupsConsentGiven(state()), isTrue);
    });

    test('an earlier version (the text changed since): not given, so it '
        'asks again', () async {
      consent.agreed = GroupsConsent.currentVersion - 1;
      make();
      expect(await given(), isFalse);
    });

    test('a later version than this build knows: not given', () async {
      consent.agreed = GroupsConsent.currentVersion + 1;
      make();
      expect(await given(), isFalse);
    });

    test('no store bound (the Mac, a test): not given, and nothing read', () {
      final unbound = ProviderContainer.test();
      expect(
        unbound.read(groupsConsentGivenProvider.future),
        completion(isFalse),
      );
    });

    test('a store that fails to read: an error at once (no retry), which '
        'reads as not given', () async {
      consent.failNextRead = const GroupsStorageFailure('disk');
      make();
      await expectLater(given(), throwsA(isA<GroupsStorageFailure>()));
      expect(consent.calls, ['read']);
      expect(isGroupsConsentGiven(state()), isFalse);
      expect(
        await readGroupsConsent(
          container.read(groupsConsentGivenProvider.future),
        ),
        isFalse,
      );
    });

    test('while loading, not given', () {
      consent.agreed = GroupsConsent.currentVersion;
      make();
      expect(isGroupsConsentGiven(state()), isFalse);
    });

    test('kept alive: one read for the app', () async {
      consent.agreed = GroupsConsent.currentVersion;
      make();
      await given();
      await Future<void>.delayed(Duration.zero);
      await given();
      expect(consent.calls, ['read']);
    });
  });

  group('giveGroupsConsent (GroupsConsentGiven)', () {
    test('stores the current version, and reads as given', () async {
      make();
      await given();
      await notifier().giveGroupsConsent();
      expect(consent.agreed, GroupsConsent.currentVersion);
      expect(state(), const AsyncData(true));
    });

    test('after a bumped version, agreeing again stores the new one', () async {
      consent.agreed = GroupsConsent.currentVersion - 1;
      make();
      expect(await given(), isFalse);
      await notifier().giveGroupsConsent();
      expect(consent.agreed, GroupsConsent.currentVersion);
      expect(await given(), isTrue);
    });

    test("a save that fails is a typed error, and isn't given", () async {
      make();
      await given();
      consent.failNext = const GroupsStorageFailure('disk');
      await notifier().giveGroupsConsent();
      expect(state().error, isA<GroupsStorageFailure>());
      expect(isGroupsConsentGiven(state()), isFalse);
    });

    test(
      'ignored while loading: the first read, or a write in flight',
      () async {
        make();
        await notifier().giveGroupsConsent();
        expect(consent.calls, ['read']);

        await given();
        consent.holdWrites = Completer<void>();
        final first = notifier().giveGroupsConsent();
        await notifier().giveGroupsConsent();
        await notifier().withdrawGroupsConsent();
        consent.holdWrites!.complete();
        await first;
        expect(consent.calls, ['read', 'give ${GroupsConsent.currentVersion}']);
      },
    );

    test("with no store bound (the Mac), says it couldn't save", () async {
      final unbound = ProviderContainer.test();
      await unbound.read(groupsConsentGivenProvider.future);
      await unbound
          .read(groupsConsentGivenProvider.notifier)
          .giveGroupsConsent();
      expect(
        unbound.read(groupsConsentGivenProvider).error,
        isA<GroupsStorageFailure>(),
      );
    });
  });

  group('withdrawGroupsConsent (GroupsConsentWithdrawn)', () {
    test('forgets the agreement', () async {
      consent.agreed = GroupsConsent.currentVersion;
      make();
      await given();
      await notifier().withdrawGroupsConsent();
      expect(consent.agreed, isNull);
      expect(state(), const AsyncData(false));
    });

    test('reads as not given from its first line, before the store is '
        'written', () async {
      consent.agreed = GroupsConsent.currentVersion;
      make();
      await given();
      consent.holdWrites = Completer<void>();
      final withdrawing = notifier().withdrawGroupsConsent();
      expect(isGroupsConsentGiven(state()), isFalse);
      expect(consent.agreed, GroupsConsent.currentVersion);
      consent.holdWrites!.complete();
      await withdrawing;
      expect(consent.agreed, isNull);
    });

    test('a save that fails says so, and stays not given here', () async {
      consent.agreed = GroupsConsent.currentVersion;
      make();
      await given();
      consent.failNext = const GroupsStorageFailure('disk');
      await notifier().withdrawGroupsConsent();
      expect(state().error, isA<GroupsStorageFailure>());
      expect(isGroupsConsentGiven(state()), isFalse);
    });
  });

  test('a failure is a Failure, so the UI can switch on it', () {
    expect(const GroupsStorageFailure('disk'), isA<Failure>());
  });
}
