import 'dart:typed_data';

import 'package:failures/failures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_domain/testing.dart';

final Uint8List _jpeg = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xDB]);

/// A meal's request id, as `PendingEstimateRepository` makes them.
const String _id = '3f2b8c1e-7d4a-4c9b-9e21-5a6f0d8b7c43';

void main() {
  group('FoodEstimateRequest', () {
    test('a photo with text counts as a photo', () {
      expect(
        FoodEstimateRequest.photo(
          requestId: _id,
          jpeg: _jpeg,
          text: 'half',
          locale: 'en',
        ).kind,
        FoodEstimateKind.photo,
      );
      expect(
        const FoodEstimateRequest.described(
          requestId: _id,
          text: 'toast',
          locale: 'en',
        ).kind,
        FoodEstimateKind.described,
      );
    });

    group('validateFoodEstimateRequest', () {
      test('accepts what the proxy accepts', () {
        expect(
          validateFoodEstimateRequest(
            FoodEstimateRequest.described(
              requestId: _id,
              text: 'é' * foodEstimateMaxTextChars,
              locale: 'en_US',
            ),
          ),
          isNull,
        );
        expect(
          validateFoodEstimateRequest(
            FoodEstimateRequest.photo(
              requestId: _id,
              jpeg: _jpeg,
              locale: 'en',
            ),
          ),
          isNull,
        );
      });

      for (final (name, request) in [
        (
          'blank text',
          const FoodEstimateRequest.described(
            requestId: _id,
            text: ' ',
            locale: 'en',
          ),
        ),
        (
          'text over the limit, counted before trimming',
          FoodEstimateRequest.described(
            requestId: _id,
            text: '${'a' * foodEstimateMaxTextChars} ',
            locale: 'en',
          ),
        ),
        (
          'a request id that is not a UUID',
          const FoodEstimateRequest.described(
            requestId: 'pending-1',
            text: 'toast',
            locale: 'en',
          ),
        ),
        (
          'an empty request id',
          const FoodEstimateRequest.described(
            requestId: '',
            text: 'toast',
            locale: 'en',
          ),
        ),
        (
          'a blank locale',
          const FoodEstimateRequest.described(
            requestId: _id,
            text: 'toast',
            locale: ' ',
          ),
        ),
        (
          'an empty photo',
          FoodEstimateRequest.photo(
            requestId: _id,
            jpeg: Uint8List(0),
            locale: 'en',
          ),
        ),
        (
          'a PNG',
          FoodEstimateRequest.photo(
            requestId: _id,
            jpeg: Uint8List.fromList([0x89, 0x50, 0x4E, 0x47]),
            locale: 'en',
          ),
        ),
        (
          'a photo over 2 MB',
          FoodEstimateRequest.photo(
            requestId: _id,
            jpeg: Uint8List(foodEstimateMaxPhotoBytes + 1)
              ..setAll(0, [0xFF, 0xD8, 0xFF]),
            locale: 'en',
          ),
        ),
      ]) {
        test('rejects $name', () {
          expect(
            validateFoodEstimateRequest(request),
            isA<ValidationFailure>(),
          );
        });
      }
    });
  });

  group('isFoodEstimateRequestId: the proxy’s UUID rule', () {
    for (final id in [
      _id,
      _id.toUpperCase(),
      '00000000-0000-4000-8000-000000000001',
      '018f3a2b-7c4d-7e5f-a123-456789abcdef', // version 7
    ]) {
      test('accepts $id', () => expect(isFoodEstimateRequestId(id), isTrue));
    }
    for (final id in [
      '',
      'pending-1',
      '3f2b8c1e7d4a4c9b9e215a6f0d8b7c43',
      '{3f2b8c1e-7d4a-4c9b-9e21-5a6f0d8b7c43}',
      '3f2b8c1e-7d4a-4c9b-9e21-5a6f0d8b7c43 ',
      '3f2b8c1e-7d4a-4c9b-7e21-5a6f0d8b7c43', // not an RFC 9562 variant
      '3f2b8c1e-7d4a-0c9b-9e21-5a6f0d8b7c43', // version 0
    ]) {
      test('rejects "$id"', () => expect(isFoodEstimateRequestId(id), isFalse));
    }
  });

  group('PendingEstimate.estimateRequest: the meal’s id is the request '
      'id', () {
    final createdAt = DateTime.utc(2026, 12, 8, 18);

    test('a described meal: its text and locale, with its id', () {
      final meal = PendingEstimate(
        id: _id,
        createdAt: createdAt,
        kind: FoodEstimateKind.described,
        locale: 'en_US',
        text: 'a bagel',
        state: PendingEstimateState.estimating,
      );
      expect(
        switch (meal.estimateRequest()) {
          Ok(:final value) => value,
          Err(:final failure) => fail('$failure'),
        },
        const FoodEstimateRequest.described(
          requestId: _id,
          text: 'a bagel',
          locale: 'en_US',
        ),
      );
    });

    test('the same meal gives the same id every time it is sent', () {
      final meal = PendingEstimate(
        id: _id,
        createdAt: createdAt,
        kind: FoodEstimateKind.photo,
        locale: 'en',
        text: 'I ate half',
        state: PendingEstimateState.estimating,
      );
      final requests = [
        for (var i = 0; i < 3; i++)
          switch (meal.estimateRequest(jpeg: _jpeg)) {
            Ok(:final value) => value,
            Err(:final failure) => fail('$failure'),
          },
      ];
      expect(requests.map((r) => r.requestId), everyElement(_id));
      expect(requests.first, isA<PhotoFoodEstimateRequest>());
      expect(requests.first.kind, FoodEstimateKind.photo);
      expect((requests.first as PhotoFoodEstimateRequest).text, 'I ate half');
    });

    test('a photo meal without its photo, or a described one without its '
        'text, is a ValidationFailure', () {
      PendingEstimate meal(FoodEstimateKind kind) => PendingEstimate(
        id: _id,
        createdAt: createdAt,
        kind: kind,
        locale: 'en',
        state: PendingEstimateState.estimating,
      );
      for (final result in [
        meal(FoodEstimateKind.photo).estimateRequest(),
        meal(FoodEstimateKind.described).estimateRequest(),
      ]) {
        expect(
          result,
          isA<Err<FoodEstimateRequest>>().having(
            (e) => e.failure,
            'failure',
            isA<ValidationFailure>(),
          ),
        );
      }
    });

    test('the in-memory store makes ids that are valid request ids', () async {
      final store = InMemoryPendingEstimateRepository(clock: () => createdAt);
      for (var i = 0; i < 2; i++) {
        final result = await store.start(
          kind: FoodEstimateKind.described,
          locale: 'en',
          text: 'toast',
        );
        final meal = switch (result) {
          Ok(:final value) => value,
          Err(:final failure) => fail('$failure'),
        };
        expect(isFoodEstimateRequestId(meal.id), isTrue);
        expect(
          validateFoodEstimateRequest(switch (meal.estimateRequest()) {
            Ok(:final value) => value,
            Err(:final failure) => fail('$failure'),
          }),
          isNull,
        );
      }
    });
  });

  group('FoodEstimate', () {
    const eggs = EstimatedItem(
      name: 'Eggs',
      amount: '2 large',
      kcal: 180,
      proteinGrams: 12,
      carbsGrams: 2,
      fatGrams: 14,
      confidence: EstimateConfidence.high,
    );

    test('totalKcal sums the items', () {
      expect(
        const FoodEstimate(
          items: [
            eggs,
            EstimatedItem(
              name: 'Toast',
              kcal: 120,
              confidence: EstimateConfidence.low,
            ),
          ],
        ).totalKcal,
        300,
      );
      expect(FoodEstimate.nothingToLog.totalKcal, 0);
    });

    test('an item becomes a draft marked as an estimate', () {
      expect(
        eggs.toDraft(),
        const FoodItemDraft(
          name: 'Eggs',
          amount: '2 large',
          kcal: 180,
          proteinGrams: 12,
          carbsGrams: 2,
          fatGrams: 14,
          estimated: true,
        ),
      );
    });
  });

  group('validateFoodMeal', () {
    final now = DateTime(2026, 12, 8, 12);
    const toast = FoodItemDraft(kcal: 120);

    test('from the start of yesterday to now', () {
      expect(
        validateFoodMeal([toast], eatenAt: DateTime(2026, 12, 7), now: now),
        isNull,
      );
      expect(validateFoodMeal([toast], eatenAt: now, now: now), isNull);
      expect(
        validateFoodMeal(
          [toast],
          eatenAt: DateTime(2026, 12, 6, 23, 59, 59),
          now: now,
        ),
        isA<ValidationFailure>(),
      );
    });

    test('macros from 0 to 1,000 g', () {
      expect(
        validateFoodMeal(
          [const FoodItemDraft(kcal: 1, proteinGrams: 0, fatGrams: 1000)],
          eatenAt: now,
          now: now,
        ),
        isNull,
      );
      expect(
        validateFoodMeal(
          [const FoodItemDraft(kcal: 1, fatGrams: double.infinity)],
          eatenAt: now,
          now: now,
        ),
        isA<ValidationFailure>(),
      );
    });
  });

  group('PendingEstimateState', () {
    const allowed = {
      (PendingEstimateState.estimating, PendingEstimateState.ready),
      (PendingEstimateState.ready, PendingEstimateState.reviewed),
      (PendingEstimateState.estimating, PendingEstimateState.discarded),
      (PendingEstimateState.ready, PendingEstimateState.discarded),
    };
    for (final from in PendingEstimateState.values) {
      for (final to in PendingEstimateState.values) {
        final ok = allowed.contains((from, to));
        test('$from → $to: ${ok ? 'allowed' : 'not allowed'}', () {
          expect(from.canMoveTo(to), ok);
        });
      }
    }

    test('reviewed and discarded end the wait', () {
      expect(PendingEstimateState.values.where((s) => s.isTerminal), [
        PendingEstimateState.reviewed,
        PendingEstimateState.discarded,
      ]);
    });
  });

  test('a pending meal expires 24 hours after it was created', () {
    final meal = PendingEstimate(
      id: 'a',
      createdAt: DateTime.utc(2026, 12, 8, 18),
      kind: FoodEstimateKind.photo,
      locale: 'en',
      state: PendingEstimateState.estimating,
    );
    expect(meal.expiresAt, DateTime.utc(2026, 12, 9, 18));
    expect(meal.isExpiredAt(DateTime.utc(2026, 12, 9, 17, 59)), isFalse);
    expect(meal.isExpiredAt(DateTime.utc(2026, 12, 9, 18)), isTrue);
  });

  group('FakeFoodEstimator', () {
    test('refuses without consent and checks the request, like the real '
        'one', () async {
      final fake = FakeFoodEstimator()..consentGiven = false;
      const request = FoodEstimateRequest.described(
        requestId: _id,
        text: 'x',
        locale: 'en',
      );
      expect(
        await fake.estimate(request),
        isA<Err<FoodEstimate>>().having(
          (e) => e.failure,
          'failure',
          isA<FoodEstimateConsentNotGivenFailure>(),
        ),
      );
      fake.consentGiven = true;
      expect(
        await fake.estimate(
          const FoodEstimateRequest.described(
            requestId: _id,
            text: ' ',
            locale: 'en',
          ),
        ),
        isA<Err<FoodEstimate>>().having(
          (e) => e.failure,
          'failure',
          isA<FoodEstimateBadRequestFailure>(),
        ),
      );
      fake.results.add(const Ok(FoodEstimate.nothingToLog));
      expect(
        await fake.estimate(request),
        isA<Ok<FoodEstimate>>().having(
          (o) => o.value,
          'value',
          FoodEstimate.nothingToLog,
        ),
      );
      expect(fake.sent, [request]);
    });
  });
}
