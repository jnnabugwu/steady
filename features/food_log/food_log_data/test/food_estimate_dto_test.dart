import 'package:flutter_test/flutter_test.dart';
import 'package:food_log_data/food_log_data.dart';
import 'package:food_log_domain/food_log_domain.dart';

FoodEstimate? _read(Map<String, Object?> json) =>
    FoodEstimateResponseDto.fromJson(json).toDomain();

EstimatedItem? _item(Map<String, Object?> json) =>
    FoodEstimateItemDto.fromJson(json).toDomain();

const Map<String, Object?> _base = {
  'name': 'Rice',
  'kcal': 200,
  'confidence': 'high',
};

void main() {
  group('an item', () {
    test('everything given', () {
      expect(
        _item({
          'name': ' Rice ',
          'amount': ' 1 cup ',
          'kcal': 205,
          'proteinG': 4,
          'carbsG': 45,
          'fatG': 0,
          'confidence': 'medium',
        }),
        const EstimatedItem(
          name: 'Rice',
          amount: '1 cup',
          kcal: 205,
          proteinGrams: 4,
          carbsGrams: 45,
          fatGrams: 0,
          confidence: EstimateConfidence.medium,
        ),
      );
    });

    test('decimals are rounded to whole numbers', () {
      final item = _item({
        ..._base,
        'kcal': 204.5,
        'proteinG': 4.49,
        'carbsG': 44.5,
        'fatG': 0.4,
      })!;
      expect(
        (item.kcal, item.proteinGrams, item.carbsGrams, item.fatGrams),
        (205, 4, 45, 0),
      );
    });

    for (final (name, json) in <(String, Map<String, Object?>)>[
      ('no name', {'kcal': 100, 'confidence': 'high'}),
      ('a blank name', {..._base, 'name': '  '}),
      ('no kcal', {'name': 'Rice', 'confidence': 'high'}),
      ('negative kcal', {..._base, 'kcal': -1}),
      ('a tiny negative kcal', {..._base, 'kcal': -0.2}),
      ('over 5,000 kcal', {..._base, 'kcal': 5001}),
      ('over 5,000 kcal once rounded', {..._base, 'kcal': 5000.5}),
    ]) {
      test('$name: dropped', () => expect(_item(json), isNull));
    }

    test('5,000 kcal and zero kcal are kept', () {
      expect(_item({..._base, 'kcal': 5000})?.kcal, 5000);
      expect(_item({..._base, 'kcal': 0.3})?.kcal, 0);
    });

    test('a macro out of range is dropped (none given), not clamped, and '
        'the item stays', () {
      final item = _item({
        ..._base,
        'proteinG': -3,
        'carbsG': 1000.5,
        'fatG': 1000.4,
      })!;
      expect(item.proteinGrams, isNull);
      expect(item.carbsGrams, isNull);
      expect(item.fatGrams, 1000);
    });

    test('a missing macro is none', () {
      expect(_item(_base)?.proteinGrams, isNull);
    });

    test('a blank amount is none', () {
      expect(_item({..._base, 'amount': ' '})?.amount, isNull);
    });

    for (final confidence in [null, 'certain', 3]) {
      test('confidence $confidence reads as low', () {
        expect(
          _item({..._base, 'confidence': confidence})?.confidence,
          EstimateConfidence.low,
        );
      });
    }
  });

  group('the answer', () {
    test('notFood wins, with no items', () {
      expect(
        _read({
          'items': [_base],
          'notFood': true,
        }),
        FoodEstimate.nothingToLog,
      );
    });

    test('only the usable items are kept, in order', () {
      expect(
        _read({
          'items': [
            _base,
            {'name': 'Air', 'kcal': -5, 'confidence': 'high'},
            'not an item',
            {'name': 42, 'kcal': 10, 'confidence': 'high'},
            {'name': 'Beans', 'kcal': 120, 'confidence': 'low'},
          ],
          'notFood': false,
        })?.items.map((i) => i.name),
        ['Rice', 'Beans'],
      );
    });

    test('nothing usable, and not notFood: null', () {
      expect(_read({'items': <Object>[], 'notFood': false}), isNull);
      expect(_read({}), isNull);
    });

    test('the wrong shape at the top throws', () {
      expect(
        () => FoodEstimateResponseDto.fromJson({'items': 'rice'}),
        throwsA(isA<TypeError>()),
      );
    });
  });
}
