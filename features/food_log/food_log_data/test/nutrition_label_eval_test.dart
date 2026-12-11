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
// photo can be of an older or newer label than the values, the values can be
// per bottle or per can where the label is per serving, or rounded from
// per-100 g. So every "wrong" was checked against its photo by eye (#239):
// `_printed` holds what the label in the photo says where it differs from
// Open Food Facts, and a reading that matches the photo is counted apart, as
// "matches the label". What's left in "wrong" is the parser's.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:food_log_data/food_log_data.dart';
import 'package:food_log_domain/food_log_domain.dart';

enum _Outcome { correct, empty, matchesLabel, wrong }

/// What the photo's label prints, per serving, where Open Food Facts'
/// recorded value differs from it. Read by eye from each photo (#239).
/// Serving size is its gram or mL amount.
const _printed = <String, Map<String, num>>{
  // Per serving 160 cal, 10 g fat, 15 g carbs, 2 g protein; the record's
  // values are another product's. Fat and protein aren't here: the parser
  // read those wrong (see "Wrong" in the report).
  '0028400012096': {'carbs': 15},
  // 1 cup (244 g); the record's 524 is the can.
  '0041196404821': {'serving size': 244},
  // 100 cal, 23 g carbs, 2 g protein, 13 pieces (30 g).
  '0042238846012': {
    'calories': 100,
    'carbs': 23,
    'protein': 2,
    'serving size': 30,
  },
  // Total Fat 13 g.
  '0043695033007': {'fat': 13},
  // 70 cal; the record's 67.2 is worked out from per-100 g.
  '0051000025494': {'calories': 70},
  // 130 cal, 19 g carbs.
  '0051000134592': {'calories': 130, 'carbs': 19},
  // Per 8 fl oz (240 mL): 50 cal, 14 g carbs; the record is the bottle.
  '0052000207835': {'calories': 50, 'carbs': 14, 'serving size': 240},
  // Total Fat 9 g, 3 oz (85 g).
  '0080000495273': {'fat': 9, 'serving size': 85},
  // 180 cal.
  '0602652177514': {'calories': 180},
  // Protein 15 g.
  '0705599013027': {'protein': 15},
  // Total Fat 3.5 g, 2/3 cup (89 g).
  '0858089003142': {'fat': 3.5, 'serving size': 89},
};

void main() {
  final fixture = jsonDecode(
    File('test/fixtures/nutrition_panels.json').readAsStringSync(),
  ) as Map<String, dynamic>;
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
    final amount = RegExp(r'(\d+(?:\.\d+)?)\s*(?:g|ml|mL|ML|G)\b')
        .firstMatch(read);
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
  final matchesLabel = <String>[];

  for (final panel in panels) {
    final text = [
      for (final piece in panel['text'] as List)
        ?RecognizedText.fromWire(piece),
    ];
    final label = parseNutritionLabel(text);
    final recorded = panel['recorded'] as Map<String, dynamic>;
    void score(
      String field,
      Object? recordedValue,
      _Outcome Function(Object? reference) outcomeOf,
    ) {
      Object? read() => switch (field) {
        'calories' => label.kcal,
        'fat' => label.fatGrams,
        'carbs' => label.carbsGrams,
        'protein' => label.proteinGrams,
        _ => label.servingSize,
      };
      if (recordedValue == null) return;
      var outcome = outcomeOf(recordedValue);
      final printed = _printed[panel['code']]?[field];
      if (outcome == _Outcome.wrong &&
          printed != null &&
          outcomeOf(printed) == _Outcome.correct) {
        outcome = _Outcome.matchesLabel;
        matchesLabel.add(
          '${panel['code']} $field: read ${read()}, recorded $recordedValue',
        );
      }
      results[field]!.add(outcome);
      if (outcome == _Outcome.wrong) {
        wrongs.add(
          '${panel['code']} $field: read ${read()}, recorded $recordedValue',
        );
      }
    }

    score(
      'calories',
      recorded['kcal'],
      (reference) => kcal(label.kcal, reference),
    );
    score(
      'fat',
      recorded['fat'],
      (reference) => grams(label.fatGrams, reference),
    );
    score(
      'carbs',
      recorded['carbs'],
      (reference) => grams(label.carbsGrams, reference),
    );
    score(
      'protein',
      recorded['protein'],
      (reference) => grams(label.proteinGrams, reference),
    );
    score(
      'serving size',
      recorded['servingQuantity'],
      (reference) => serving(label.servingSize, reference),
    );
  }

  int count(String field, _Outcome outcome) =>
      results[field]!.where((o) => o == outcome).length;

  test('reports the share read correctly per field', () {
    final report = StringBuffer(
      'Label reader on ${panels.length} Open Food Facts panels\n'
      'field         panels  correct  empty  label  wrong\n',
    );
    for (final field in results.keys) {
      final n = results[field]!.length;
      String share(_Outcome o) =>
          '${count(field, o)} (${(100 * count(field, o) / n).round()}%)';
      report.writeln(
        '${field.padRight(13)} ${'$n'.padLeft(6)}  '
        '${share(_Outcome.correct).padLeft(7)}  '
        '${share(_Outcome.empty).padLeft(5)}  '
        '${share(_Outcome.matchesLabel).padLeft(5)}  '
        '${share(_Outcome.wrong).padLeft(5)}',
      );
    }
    report
      ..writeln('"label": matches the photo, not the record (audited):')
      ..writeAll(matchesLabel, '\n')
      ..writeln()
      ..writeln('Wrong (the parser):');
    wrongs.forEach(report.writeln);
    // The report is the point of this test: it's how the PR's numbers were
    // made, and how a change to the parser shows what it did.
    // ignore: avoid_print
    print(report);
    expect(panels, hasLength(52));
  });

  // Floors at today's numbers, so a change that reads fewer panels, or
  // reads more of them wrong, fails here and has to say why. "Read" is
  // correct against the record or against the photo.
  int read(String field) =>
      count(field, _Outcome.correct) + count(field, _Outcome.matchesLabel);

  test('reads at least as many as when it was written', () {
    expect(count('calories', _Outcome.correct), greaterThanOrEqualTo(22));
    expect(count('fat', _Outcome.correct), greaterThanOrEqualTo(30));
    expect(count('carbs', _Outcome.correct), greaterThanOrEqualTo(28));
    expect(count('protein', _Outcome.correct), greaterThanOrEqualTo(30));
    expect(count('serving size', _Outcome.correct), greaterThanOrEqualTo(26));
    expect(read('calories'), greaterThanOrEqualTo(27));
    expect(read('fat'), greaterThanOrEqualTo(33));
    expect(read('carbs'), greaterThanOrEqualTo(32));
    expect(read('protein'), greaterThanOrEqualTo(32));
    expect(read('serving size'), greaterThanOrEqualTo(31));
  });

  // Both are 0028400012096, a faded two-column label: Vision read Total
  // Fat's "10g" as "og", and missed protein's per-serving "2g", so the
  // per-package "4g" was taken.
  test('reads no more wrong than when it was written', () {
    expect(wrongs, hasLength(lessThanOrEqualTo(2)));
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
