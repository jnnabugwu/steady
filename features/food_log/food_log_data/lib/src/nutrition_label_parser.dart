import 'package:food_log_domain/food_log_domain.dart';

/// One piece of text Vision recognised in the photo, with its box: 0 to 1
/// across the photo, from its top-left corner. The `steady/label_reader`
/// channel's shape (`label_reader_channel.dart`).
final class RecognizedText {
  /// Creates a piece of text.
  const RecognizedText(
    this.text, {
    required this.x,
    required this.y,
    required this.width,
    required this.height,
  });

  /// From the channel's map, or `null` for a malformed one.
  static RecognizedText? fromWire(Object? value) {
    if (value is! Map) return null;
    final text = value['text'];
    double? number(Object? key) => switch (value[key]) {
      final num n when n.isFinite => n.toDouble(),
      _ => null,
    };
    final x = number('x');
    final y = number('y');
    final w = number('w');
    final h = number('h');
    if (text is! String || x == null || y == null || w == null || h == null) {
      return null;
    }
    return RecognizedText(text, x: x, y: y, width: w, height: h);
  }

  /// What was read.
  final String text;

  /// The box's left edge.
  final double x;

  /// The box's top edge.
  final double y;

  /// The box's width.
  final double width;

  /// The box's height.
  final double height;

  double get _centerY => y + height / 2;
}

/// The photo's text as lines, top to bottom: pieces whose boxes share most
/// of their height are one line, joined left to right. A panel's name and
/// its number ("Calories" … "230") are often read as separate pieces.
List<String> labelLines(List<RecognizedText> pieces) {
  final sorted = [...pieces.where((p) => p.text.trim().isNotEmpty)]
    ..sort((a, b) => a._centerY.compareTo(b._centerY));
  final rows = <List<RecognizedText>>[];
  for (final piece in sorted) {
    List<RecognizedText>? home;
    for (final row in rows.reversed.take(3)) {
      if (row.any((other) => _sameLine(piece, other))) {
        home = row;
        break;
      }
    }
    if (home == null) {
      rows.add([piece]);
    } else {
      home.add(piece);
    }
  }
  return [
    for (final row in rows)
      ([...row]..sort((a, b) => a.x.compareTo(b.x)))
          .map((p) => p.text.trim())
          .join(' '),
  ];
}

/// Whether [a] and [b] sit on one line: their boxes overlap by at least
/// half the smaller one's height, and don't overlap sideways.
bool _sameLine(RecognizedText a, RecognizedText b) {
  final top = a.y > b.y ? a.y : b.y;
  final bottomA = a.y + a.height;
  final bottomB = b.y + b.height;
  final bottom = bottomA < bottomB ? bottomA : bottomB;
  final smaller = a.height < b.height ? a.height : b.height;
  if (smaller <= 0 || bottom - top < smaller / 2) return false;
  final overlapX =
      (a.x + a.width < b.x + b.width ? a.x + a.width : b.x + b.width) -
      (a.x > b.x ? a.x : b.x);
  return overlapX <= 0.01;
}

/// Reads a US Nutrition Facts panel from the [pieces] of text Vision found
/// (#239): calories, total fat, total carbohydrate and protein per serving,
/// the serving size and the servings per container.
///
/// **A value it can't read is left `null`, never guessed.** Each number has
/// to sit right after its name, with its unit for grams ("Total Fat 8g");
/// "<1g", a missing unit or a number out of range leaves it empty for the
/// person to type. Where a panel has two columns (per serving and per
/// container) the first is taken. Nothing below the footnote's "2,000
/// calories" is read, so the old footer table ("Total Fat Less than 65g")
/// is never mistaken for the food's values.
NutritionLabel parseNutritionLabel(List<RecognizedText> pieces) =>
    parseNutritionLabelLines(labelLines(pieces));

/// [parseNutritionLabel] over lines already joined ([labelLines]).
NutritionLabel parseNutritionLabelLines(List<String> rawLines) {
  final lines = <String>[];
  for (final raw in rawLines) {
    final line = _clean(raw);
    if (_footer.hasMatch(line)) break;
    lines.add(line);
  }

  int? kcal;
  double? fat;
  double? carbs;
  double? protein;
  String? servingSize;
  double? servingsPerContainer;

  for (var i = 0; i < lines.length; i++) {
    final line = lines[i];
    final lower = line.toLowerCase();
    final next = i + 1 < lines.length ? lines[i + 1] : null;

    if (kcal == null && _caloriesName.hasMatch(lower)) {
      kcal = _calories(lower, next?.toLowerCase());
    }
    fat ??= _grams(lower, _totalFat) ?? _plainFat(lower);
    carbs ??= _grams(lower, _totalCarbs) ?? _grams(lower, _carbs);
    protein ??= _grams(lower, _protein);
    servingsPerContainer ??= _servingsPerContainer(lower);
    if (servingSize == null && _servingSizeName.hasMatch(lower)) {
      servingSize = _servingSize(line, next);
    }
  }

  return NutritionLabel(
    kcal: kcal,
    fatGrams: fat,
    carbsGrams: carbs,
    proteinGrams: protein,
    servingSize: servingSize,
    servingsPerContainer: servingsPerContainer,
  );
}

/// Where the footnote starts ("2,000 calories a day", or the old footer's
/// "Calories: 2,000 2,500").
final _footer = RegExp(
  r'2,?000\s*calories|calories\s*:?\s*2,?000|calories per gram',
  caseSensitive: false,
);

final _caloriesName = RegExp(r'\bcalories\b(?!\s*from)');

/// What may sit between a name and its number: a translation after a slash
/// ("Total Fat/Grasa Total 9g", "Calories/Calorías 370"), never "less than"
/// or "<", then a colon.
const _gap = r'(?:\s*/\s*(?:(?!less|than|menos)[^\d/%<]){1,30}?)?\s*:?\s*';

/// "Calories 230", "Calories: 230", "Calories/Calorías 370", "Calories per
/// serving 30", "Calories Amount per serving 110". Not a percentage, a
/// weight, kilojoules or a thousands figure.
final _caloriesValue = RegExp(
  r'\bcalories\b(?!\s*from)'
  '$_gap'
  r'(?:(?:amount\s*)?per\s*serving\s*:?\s*)?'
  r'(\d{1,4})\b(?![.,]\d)(?!\s?(?:%|m?g\b|kj))',
);

int? _calories(String line, String? next) {
  if (_caloriesValue.firstMatch(line) case final match?) {
    // "Calories 110 Calories from Fat 20": the first number is the one.
    return _kcalIn(match.group(1)!);
  }
  // The big number on a line of its own, under "Calories".
  if (RegExp(r'\bcalories\s*$').hasMatch(line) && next != null) {
    if (RegExp(r'^(\d{1,4})(\s|$)').firstMatch(next.trim()) case final m?) {
      return _kcalIn(m.group(1)!);
    }
  }
  return null;
}

int? _kcalIn(String digits) {
  final value = int.tryParse(digits);
  return value == null || value > foodItemMaxKcal ? null : value;
}

final RegExp _totalFat = _named(r'\btotal\s*fat\b');
final RegExp _totalCarbs = _named(r'\btotal\s*carb[a-z]*\b\.?');
final RegExp _carbs = _named(r'\bcarbohydrates?\b\.?');
final RegExp _protein = _named(r'\bproteins?\b');

/// [name], then [_gap], then a grams value: "8g", "1.5 g", "0g".
RegExp _named(String name) => RegExp(
  '$name$_gap'
  r'(\d{1,4}(?:\.\d+)?)\s?g\b',
);

/// The grams value [pattern] (from [_named]) finds in [line], or `null`:
/// for "<1g", "less than 1g", a number with no "g" after it, or one over
/// [foodItemMaxGrams].
double? _grams(String line, RegExp pattern) {
  final match = pattern.firstMatch(line);
  if (match == null) return null;
  final grams = double.tryParse(match.group(1)!);
  if (grams == null || grams > foodItemMaxGrams) return null;
  return grams;
}

/// "Fat 8g" with no "Total": only on a line that isn't about saturated,
/// trans, mono- or polyunsaturated fat.
double? _plainFat(String line) {
  if (RegExp('sat|trans|poly|mono|unsat|calories').hasMatch(line)) {
    return null;
  }
  if (!RegExp(r'^\W*fat\b').hasMatch(line)) return null;
  return _grams(line, _named(r'\bfat\b'));
}

final _servingSizeName = RegExp(r'\bserv(?:ing|\.)?\s*size\b');

/// The serving size as printed, after "Serving size" (or on the next line,
/// when what follows it there isn't one), or `null`. It has to start with
/// an amount ("2/3 cup (55g)", "About 15 chips (28g)", "½ cup"), and stops
/// at its weight in brackets or at the panel's next words, which a photo of
/// a busy package often runs into the same line.
String? _servingSize(String line, String? next) {
  final match = RegExp(
    r'\bserv(?:ing|\.)?\s*size\b'
    '$_gap',
    caseSensitive: false,
  ).firstMatch(line);
  if (match == null) return null;
  return _servingSizeIn(line.substring(match.end)) ??
      (next == null ? null : _servingSizeIn(next));
}

String? _servingSizeIn(String text) {
  var size = text
      .replaceFirst(
        RegExp(
          r'\s*(?:(?:about\s*)?\d*\s*servings?\b|amount\s*per|calories|'
          r'total\s|sodium|cholesterol|protein|saturated|trans\s*fat|'
          r'%\s*d|ingredients).*$',
          caseSensitive: false,
        ),
        '',
      )
      .trim();
  // Up to its weight in brackets: "1 cup (78g) frozen INGREDIENTS…".
  if (RegExp(r'^[^()]*\([^()]*\d[^()]*\)').firstMatch(size) case final m?) {
    size = m.group(0)!;
  }
  if (!RegExp(
    r'^(?:about\s*|approx\.?\s*)?[\d½¼¾⅓⅔⅛]',
    caseSensitive: false,
  ).hasMatch(size)) {
    return null;
  }
  if (!RegExp('[a-zA-Z]').hasMatch(size)) return null;
  return size.length > 60 ? size.substring(0, 60).trim() : size;
}

/// "8 servings per container", "About 8 servings per container",
/// "Servings Per Container about 8", "Servings per container: 8".
double? _servingsPerContainer(String line) {
  final before = RegExp(
    r'(\d+(?:\.\d+)?)\s*servings?\s*per\s*(?:container|package|pack|box|bag)',
  ).firstMatch(line);
  final after = RegExp(
    r'servings?\s*per\s*(?:container|package|pack|box|bag)\s*:?\s*(?:about\s*)?(\d+(?:\.\d+)?)',
  ).firstMatch(line);
  final value = double.tryParse((before ?? after)?.group(1) ?? '');
  if (value == null || value <= 0 || value > 1000) return null;
  return value;
}

/// One line, tidied for matching: Vision's usual slips in numbers fixed
/// ("Og" → "0g", "1O" → "10", "l2g" → "12g"), commas in decimals made
/// points, and spaces collapsed.
String _clean(String line) {
  var text = line.replaceAll(RegExp(r'\s+'), ' ').trim();
  // "O" read for a zero: before a unit, or beside other digits.
  text = text.replaceAllMapped(
    RegExp(r'(?<=^|[\s(])[oO](?=\s?(?:m?g|mcg|%)\b)'),
    (_) => '0',
  );
  // Not the "o" of "oz" ("1oz" stays).
  text = text.replaceAllMapped(
    RegExp(r'(?<=\d)[oO](?![zZ])|[oO](?=\d)'),
    (_) => '0',
  );
  // "l" or "I" read for a one, beside digits.
  text = text.replaceAllMapped(
    RegExp(r'(?<=^|[\s(])[lI](?=\d)|(?<=\d)[lI](?=\d|\s?g\b)'),
    (_) => '1',
  );
  // "1,5g" (a decimal comma) → "1.5g". Thousands ("2,000") stay.
  text = text.replaceAllMapped(
    RegExp(r'(\d),(\d)(?=\s?m?g\b)'),
    (m) => '${m[1]}.${m[2]}',
  );
  return text;
}
