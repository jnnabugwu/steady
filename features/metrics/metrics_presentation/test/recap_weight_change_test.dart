import 'package:flutter_test/flutter_test.dart';
import 'package:metrics_presentation/metrics_presentation.dart';

/// Last week's picture shows the recap's weight change (#458): the same
/// weigh-ins the recap compares, as a percentage.
void main() {
  // Friday 25 December 2026: the recap runs from Fri 18 to Fri 25.
  final friday = DateTime(2026, 12, 25);
  WeightReading on(int day, double kg) =>
      (day: DateTime(2026, 12, day), kg: kg);

  WeightChanged changed(List<WeightReading> readings, [DateTime? today]) =>
      recapWeightChange(readings, today ?? friday) as WeightChanged;

  test('from one Friday to the next, with the days between as the line', () {
    final change = changed([on(18, 100), on(21, 99.6), on(25, 99.3)]);
    expect(change.label, '−0.7%');
    expect(change.period, 'Friday to Friday');
    expect(change.readingsKg, [100, null, null, 99.6, null, null, null, 99.3]);
  });

  test('names the date it starts from when either is not a Friday', () {
    expect(changed([on(19, 100), on(25, 101)]).period, 'since Dec 19');
    expect(changed([on(18, 100), on(23, 101)]).period, 'since Dec 18');
    expect(changed([on(19, 100), on(25, 101)]).label, '+1.0%');
  });

  test('agrees with the recap on every day of the week', () {
    final readings = [on(16, 101), on(20, 100), on(24, 99), on(26, 98)];
    for (var d = 25; d <= 31; d++) {
      final today = DateTime(2026, 12, d);
      expect(
        changed(readings, today).percent,
        recapWeightPercent(recapWeight(readings, today)!),
        reason: 'Dec $d',
      );
    }
  });

  test('under 0.2% reads as holding steady', () {
    final change = recapWeightChange([on(18, 100), on(25, 100.1)], friday);
    expect(change, isA<WeightHoldingSteady>());
    expect((change as WeightHoldingSteady).period, 'Friday to Friday');
  });

  test('nothing to compare: no weigh-in, one, or only this week\'s', () {
    for (final readings in <List<WeightReading>>[
      [],
      [on(18, 100)],
      [on(25, 100)],
    ]) {
      expect(
        recapWeightChange(readings, friday),
        isA<WeightChangeUnavailable>(),
        reason: '$readings',
      );
    }
    expect(
      recapWeightChange([on(25, 100), on(26, 99)], DateTime(2026, 12, 26)),
      isA<WeightChangeUnavailable>(),
    );
  });
}
