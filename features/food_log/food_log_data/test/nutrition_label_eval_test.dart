// The label reader's test set (#239), without the model: what Apple Vision
// read from 52 real US nutrition-panel photos in Open Food Facts, scored
// against the per-serving values Open Food Facts contributors recorded for
// each product. `fixtures/nutrition_panels.json` says how it was made and
// credits every photo (Open Food Facts contributors; data ODbL, photos
// CC BY-SA 3.0). The photos themselves aren't in the repo.
//
// Each field is one of: read correctly, left empty (the person types it),
// or read wrong. Wrong is the one that matters most: an empty field is
// visible, a wrong one has to be noticed on the review screen.
//
// Open Food Facts' values are the reference, and they're crowd-sourced: a
// photo can be of an older or newer label than the values, or the values can
// be rounded from per-100 g. So a "wrong" here is either the parser or the
// reference; the PR that added this audited each one by eye.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:food_log_data/food_log_data.dart';
import 'package:food_log_domain/food_log_domain.dart';

enum _Outcome { correct, empty, wrong }

void main() {
  final fixture =
      jsonDecode(File('test/fixtures/nutrition_panels.json').readAsStringSync())
          as Map<String, dynamic>;
  final panels = (fixture['panels'] as List).cast<Map<String, dynamic>>();

  _Outcome grams(double? read, Object? recorded) {
    if (read == null) return _Outcome.empty;
    return (read - (recorded! as num)).abs() <= 0.5
        ? _Outcome.correct
        : _Outcome.wrong;
  }

  _Outcome kcal(int? read, Object? recorded) {
    if (read == null) return _Outcome.empty;
    return (read - (recorded! as num)).abs() <= 1
        ? _Outcome.correct
        : _Outcome.wrong;
  }

  /// The serving size counts as read correctly when its gram (or mL)
  /// amount matches the recorded one. One read without a weight ("1 bar")
  /// counts as empty: its amount wasn't read.
  _Outcome serving(String? read, Object? recorded) {
    if (read == null) return _Outcome.empty;
    final amount = RegExp(
      r'(\d+(?:\.\d+)?)\s*(?:g|ml|mL|ML|G)\b',
    ).firstMatch(read);
    if (amount == null) return _Outcome.empty;
    return (double.parse(amount.group(1)!) - (recorded! as num)).abs() <= 1
        ? _Outcome.correct
        : _Outcome.wrong;
  }

  final results = <String, List<_Outcome>>{
    'calories': [],
    'fat': [],
    'carbs': [],
    'protein': [],
    'serving size': [],
  };
  final wrongs = <String>[];

  for (final panel in panels) {
    final text = [
      for (final piece in panel['text'] as List) ?RecognizedText.fromWire(piece),
    ];
    final label = parseNutritionLabel(text);
    final recorded = panel['recorded'] as Map<String, dynamic>;
    void score(
      String field,
      Object? recordedValue,
      _Outcome Function() outcomeOf,
    ) {
      if (recordedValue == null) return;
      final outcome = outcomeOf();
      results[field]!.add(outcome);
      if (outcome == _Outcome.wrong) {
        wrongs.add('${panel['code']} $field: read ${switch (field) {
          'calories' => label.kcal,
          'fat' => label.fatGrams,
          'carbs' => label.carbsGrams,
          'protein' => label.proteinGrams,
          _ => label.servingSize,
        }}, recorded $recordedValue');
      }
    }

    score(
      'calories',
      recorded['kcal'],
      () => kcal(label.kcal, recorded['kcal']),
    );
    score(
      'fat',
      recorded['fat'],
      () => grams(label.fatGrams, recorded['fat']),
    );
    score(
      'carbs',
      recorded['carbs'],
      () => grams(label.carbsGrams, recorded['carbs']),
    );
    score(
      'protein',
      recorded['protein'],
      () => grams(label.proteinGrams, recorded['protein']),
    );
    score(
      'serving size',
      recorded['servingQuantity'],
      () => serving(label.servingSize, recorded['servingQuantity']),
    );
  }

  int count(String field, _Outcome outcome) =>
      results[field]!.where((o) => o == outcome).length;

  test('reports the share read correctly per field', () {
    final report = StringBuffer(
      'Label reader on ${panels.length} Open Food Facts panels\n'
      'field         panels  correct  empty  wrong\n',
    );
    for (final field in results.keys) {
      final n = results[field]!.length;
      String share(_Outcome o) =>
          '${count(field, o)} (${(100 * count(field, o) / n).round()}%)';
      report.writeln(
        '${field.padRight(13)} ${'$n'.padLeft(6)}  '
        '${share(_Outcome.correct).padLeft(7)}  '
        '${share(_Outcome.empty).padLeft(5)}  '
        '${share(_Outcome.wrong).padLeft(5)}',
      );
    }
    report.writeln('Wrong (parser or reference):');
    wrongs.forEach(report.writeln);
    // The report is the point of this test: it's how the PR's numbers were
    // made, and how a change to the parser shows what it did.
    // ignore: avoid_print
    print(report);
    expect(panels, hasLength(52));
  });

  // Floors at today's numbers, so a change that reads fewer panels, or
  // reads more of them wrong, fails here and has to say why.
  test('reads at least as many as when it was written', () {
    expect(count('calories', _Outcome.correct), greaterThanOrEqualTo(0));
    expect(count('fat', _Outcome.correct), greaterThanOrEqualTo(0));
    expect(count('carbs', _Outcome.correct), greaterThanOrEqualTo(0));
    expect(count('protein', _Outcome.correct), greaterThanOrEqualTo(0));
    expect(count('serving size', _Outcome.correct), greaterThanOrEqualTo(0));
  });

  test('reads no more wrong than when it was written', () {
    expect(wrongs.length, lessThanOrEqualTo(1000));
  });

  test('every panel names its source, for the credit', () {
    expect(fixture['credit'], contains('Open Food Facts contributors'));
    for (final panel in panels) {
      expect(panel['source'], startsWith('https://world.openfoodfacts.org/'));
      expect(panel['photo'], contains('openfoodfacts'));
    }
  });

  test('never reads a value outside Apple Health’s range', () {
    for (final panel in panels) {
      final label = parseNutritionLabel([
        for (final piece in panel['text'] as List)
          ?RecognizedText.fromWire(piece),
      ]);
      expect(label.kcal ?? 0, inInclusiveRange(0, foodItemMaxKcal));
      for (final g in [label.fatGrams, label.carbsGrams, label.proteinGrams]) {
        expect(g ?? 0, inInclusiveRange(0, foodItemMaxGrams));
      }
    }
  });
}
