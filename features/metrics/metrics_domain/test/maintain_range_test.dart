import 'package:flutter_test/flutter_test.dart';
import 'package:metrics_domain/metrics_domain.dart';

void main() {
  group('restingCalories is the published equation', () {
    // Worked by hand from the 1990 abstract: 10w + 6.25h - 5a, +5 or -161.
    test('for men', () {
      expect(
        restingCalories(
          weightKg: 80,
          heightCm: 180,
          age: 40,
          sex: FormulaSex.male,
        ),
        1730, // 800 + 1125 - 200 + 5
      );
    });

    test('for women', () {
      expect(
        restingCalories(
          weightKg: 60,
          heightCm: 164,
          age: 30,
          sex: FormulaSex.female,
        ),
        1314, // 600 + 1025 - 150 - 161
      );
    });
  });

  group('maintainRange', () {
    test('is 10% either side, to the nearest 50', () {
      // 1730 x 1.2 = 2076: 1868.4 and 2283.6.
      expect(
        maintainRange(
          weightKg: 80,
          heightCm: 180,
          age: 40,
          sex: FormulaSex.male,
          week: UsualWeek.mostlySitting,
        ),
        (low: 1850, high: 2300),
      );
    });

    test('goes up with how active the week is', () {
      final lows = [
        for (final week in UsualWeek.values)
          maintainRange(
            weightKg: 60,
            heightCm: 164,
            age: 30,
            sex: FormulaSex.female,
            week: week,
          ).low,
      ];
      expect(lows, [1400, 1650, 1850, 2050]);
    });
  });

  group('whyNoRange', () {
    NoRangeReason? why({
      double kg = 70,
      double cm = 170,
      int age = 30,
      bool pregnant = false,
    }) => whyNoRange(
      weightKg: kg,
      heightCm: cm,
      age: age,
      pregnantOrBreastfeeding: pregnant,
    );

    test('an adult gets one', () {
      expect(why(), isNull);
      expect(why(age: 18), isNull);
    });

    test('nobody under 18', () {
      expect(why(age: 17), NoRangeReason.notAnAdult);
      expect(why(age: 17, pregnant: true), NoRangeReason.notAnAdult);
    });

    test('nobody pregnant or breastfeeding', () {
      expect(why(pregnant: true), NoRangeReason.pregnantOrBreastfeeding);
    });

    test('nobody under a BMI of 18.5', () {
      // 2 m tall: 74 kg is exactly 18.5.
      expect(why(kg: 74, cm: 200), isNull);
      expect(why(kg: 73.9, cm: 200), NoRangeReason.lowWeight);
    });
  });
}
