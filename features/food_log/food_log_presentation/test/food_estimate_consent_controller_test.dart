import 'dart:async';

import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_domain/testing.dart';
import 'package:food_log_presentation/food_log_presentation.dart';

void main() {
  late InMemoryFoodEstimateConsentRepository consent;
  late ProviderContainer container;

  ProviderContainer make() => container = ProviderContainer.test(
    overrides: [
      foodEstimateConsentRepositoryProvider.overrideWithValue(consent),
    ],
  );

  Future<bool> given() =>
      container.read(foodEstimateConsentGivenProvider.future);

  FoodEstimateConsentGiven notifier() =>
      container.read(foodEstimateConsentGivenProvider.notifier);

  AsyncValue<bool> state() => container.read(foodEstimateConsentGivenProvider);

  setUp(() => consent = InMemoryFoodEstimateConsentRepository());

  group('reading', () {
    test('nothing stored: not given', () async {
      make();
      expect(await given(), isFalse);
    });

    test('the current version: given', () async {
      consent.agreed = FoodEstimateConsent.currentVersion;
      make();
      expect(await given(), isTrue);
      expect(isFoodEstimateConsentGiven(state()), isTrue);
    });

    test('an earlier version (the text changed since): not given, so it '
        'asks again', () async {
      consent.agreed = FoodEstimateConsent.currentVersion - 1;
      make();
      expect(await given(), isFalse);
    });

    test('a later version than this build knows: not given', () async {
      consent.agreed = FoodEstimateConsent.currentVersion + 1;
      make();
      expect(await given(), isFalse);
    });

    test('no store bound (the Mac, a test): not given, and nothing read', () {
      final unbound = ProviderContainer.test();
      expect(
        unbound.read(foodEstimateConsentGivenProvider.future),
        completion(isFalse),
      );
    });

    test('a store that fails to read: an error at once (no retry), which '
        'reads as not given', () async {
      consent.failNextRead = const FoodEstimateConsentStorageFailure('disk');
      make();
      await expectLater(
        given(),
        throwsA(isA<FoodEstimateConsentStorageFailure>()),
      );
      expect(consent.calls, ['read']);
      expect(isFoodEstimateConsentGiven(state()), isFalse);
      expect(
        await readFoodEstimateConsent(
          container.read(foodEstimateConsentGivenProvider.future),
        ),
        isFalse,
      );
    });

    test('while loading, not given', () {
      consent.agreed = FoodEstimateConsent.currentVersion;
      make();
      expect(isFoodEstimateConsentGiven(state()), isFalse);
    });

    test('kept alive: one read for the app', () async {
      consent.agreed = FoodEstimateConsent.currentVersion;
      make();
      await given();
      await Future<void>.delayed(Duration.zero);
      await given();
      expect(consent.calls, ['read']);
    });
  });

  group('giveFoodEstimateConsent (FoodEstimateConsentGiven)', () {
    test('stores the current version, and reads as given', () async {
      make();
      await given();
      await notifier().giveFoodEstimateConsent();
      expect(consent.agreed, FoodEstimateConsent.currentVersion);
      expect(state(), const AsyncData(true));
    });

    test('after a bumped version, agreeing again stores the new one', () async {
      consent.agreed = FoodEstimateConsent.currentVersion - 1;
      make();
      expect(await given(), isFalse);
      await notifier().giveFoodEstimateConsent();
      expect(consent.agreed, FoodEstimateConsent.currentVersion);
      expect(await given(), isTrue);
    });

    test("a save that fails is a typed error, and isn't given", () async {
      make();
      await given();
      consent.failNext = const FoodEstimateConsentStorageFailure('disk');
      await notifier().giveFoodEstimateConsent();
      expect(state().error, isA<FoodEstimateConsentStorageFailure>());
      expect(isFoodEstimateConsentGiven(state()), isFalse);
    });

    test(
      'ignored while loading: the first read, or a write in flight',
      () async {
        make();
        await notifier().giveFoodEstimateConsent();
        expect(consent.calls, ['read']);

        await given();
        consent.holdWrites = Completer<void>();
        final first = notifier().giveFoodEstimateConsent();
        await notifier().giveFoodEstimateConsent();
        await notifier().withdrawFoodEstimateConsent();
        consent.holdWrites!.complete();
        await first;
        expect(consent.calls, [
          'read',
          'give ${FoodEstimateConsent.currentVersion}',
        ]);
      },
    );

    test("with no store bound (the Mac), says it couldn't save", () async {
      final unbound = ProviderContainer.test();
      await unbound.read(foodEstimateConsentGivenProvider.future);
      await unbound
          .read(foodEstimateConsentGivenProvider.notifier)
          .giveFoodEstimateConsent();
      expect(
        unbound.read(foodEstimateConsentGivenProvider).error,
        isA<FoodEstimateConsentStorageFailure>(),
      );
    });
  });

  group('withdrawFoodEstimateConsent (FoodEstimateConsentWithdrawn)', () {
    test('forgets the agreement', () async {
      consent.agreed = FoodEstimateConsent.currentVersion;
      make();
      await given();
      await notifier().withdrawFoodEstimateConsent();
      expect(consent.agreed, isNull);
      expect(state(), const AsyncData(false));
    });

    test('reads as not given from its first line, before the store is '
        'written', () async {
      consent.agreed = FoodEstimateConsent.currentVersion;
      make();
      await given();
      consent.holdWrites = Completer<void>();
      final withdrawing = notifier().withdrawFoodEstimateConsent();
      expect(isFoodEstimateConsentGiven(state()), isFalse);
      expect(consent.agreed, FoodEstimateConsent.currentVersion);
      consent.holdWrites!.complete();
      await withdrawing;
      expect(consent.agreed, isNull);
    });

    test('a save that fails says so, and stays not given here', () async {
      consent.agreed = FoodEstimateConsent.currentVersion;
      make();
      await given();
      consent.failNext = const FoodEstimateConsentStorageFailure('disk');
      await notifier().withdrawFoodEstimateConsent();
      expect(state().error, isA<FoodEstimateConsentStorageFailure>());
      expect(isFoodEstimateConsentGiven(state()), isFalse);
    });
  });

  test('a failure is a Failure, so the UI can switch on it', () {
    expect(const FoodEstimateConsentStorageFailure('disk'), isA<Failure>());
  });
}
