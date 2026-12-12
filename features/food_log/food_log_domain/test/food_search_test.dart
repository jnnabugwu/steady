import 'package:flutter_test/flutter_test.dart';
import 'package:food_log_domain/food_log_domain.dart';

void main() {
  group('foodSearchQuery', () {
    test('trims and makes runs of spaces one', () {
      expect(foodSearchQuery('  greek   yogurt \n'), 'greek yogurt');
    });

    test('nothing under 2 characters is sent', () {
      expect(foodSearchQuery(''), isNull);
      expect(foodSearchQuery('   '), isNull);
      expect(foodSearchQuery(' a '), isNull);
      expect(foodSearchQuery('ab'), 'ab');
    });

    test('nothing over 100 characters is sent, counted in characters', () {
      expect(foodSearchQuery('a' * 100), 'a' * 100);
      expect(foodSearchQuery('a' * 101), isNull);
      // Two-unit characters count once each.
      expect(foodSearchQuery('🍌' * 100), '🍌' * 100);
    });
  });

  group('foodNameMatches', () {
    test('every word, in any order, ignoring case', () {
      expect(
        foodNameMatches('Greek yogurt with honey', 'YOGURT greek'),
        isTrue,
      );
      expect(foodNameMatches('Greek yogurt', 'greek oats'), isFalse);
      expect(foodNameMatches('Banana bread', 'ban'), isTrue);
    });

    test('a food with no name never matches', () {
      expect(foodNameMatches(null, 'banana'), isFalse);
      expect(foodNameMatches('', 'banana'), isFalse);
      expect(foodNameMatches('Banana', '   '), isFalse);
    });
  });

  test('a hit shows its name, else its brand', () {
    expect(
      const FoodSearchHit(
        code: '1',
        name: ' Bananas ',
        brand: 'Tesco',
      ).displayName,
      'Bananas',
    );
    expect(
      const FoodSearchHit(code: '1', name: ' ', brand: 'Tesco').displayName,
      'Tesco',
    );
    expect(const FoodSearchHit(code: '1').displayName, isNull);
  });
}
