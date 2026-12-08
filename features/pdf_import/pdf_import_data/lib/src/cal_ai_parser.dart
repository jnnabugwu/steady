import 'dart:io';
import 'dart:typed_data';

import 'package:meta/meta.dart';
import 'package:pdf_import_domain/pdf_import_domain.dart';
import 'package:pdfrx_engine/pdfrx_engine.dart';

/// Parses Cal AI PDF exports into per-day food data, using pdfrx_engine
/// (on-device, no backend) and the token-lookahead algorithm from
/// CLAUDE.md §6: split each extracted line on whitespace, check whether the
/// last 8 tokens match the expected pattern (bare int, 5x grams, 1x mg,
/// 1x time) -- everything before that tail is the food name.
///
/// A day's total is read directly from its `TOTAL ... Calories eaten: N`
/// line rather than summed from individual food entries -- Cal AI already
/// computes it, and reading it directly avoids any risk of the parser's own
/// sum silently drifting from Cal AI's.
///
/// `currentDate`/the pending-name buffer reset per PDF page, matching the
/// already-validated algorithm this ports (see docs/cal_ai_parser_tradeoffs.md).
/// Known residual risk, not yet observed: a day's food list spilling across
/// a page boundary without Cal AI re-printing the date header on the
/// continuation page would silently drop the entries after the break.
class CalAIParser {
  static final _dateHeaderPattern = RegExp(
    r'^([A-Z][a-z]+) (\d{1,2}), (\d{4})$',
  );
  static final _totalCaloriesPattern = RegExp(r'Calories eaten:\s*(\d+)');
  static final _gramsPattern = RegExp(r'^\d+g$');
  static final _milligramsPattern = RegExp(r'^\d+mg$');
  static final _timePattern = RegExp(r'^\d{1,2}:\d{2}(am|pm)$');
  static final _intPattern = RegExp(r'^\d+$');

  /// Lines that repeat on every page/table and carry no data of their own --
  /// must be skipped outright, not absorbed into the pending-name buffer,
  /// or they get prepended to the next real food entry's name.
  static const _boilerplateLines = {
    'Foods Calories Protein Carbs Fat Fiber Sugar Sodium Time',
  };

  /// The per-page report title, `<name>'s Report`, where the name is the
  /// exporting user's (letters, spaces, hyphens, periods, apostrophes;
  /// straight or curly apostrophe before the `s`). Matched against the
  /// whole trimmed line, and the name may not contain digits, so a food row
  /// (which always ends in the numeric 8-token tail) can never match even
  /// if the food's name itself ends in "Report".
  ///
  /// Skipped only where a title can be: the page's first non-empty line
  /// (where Cal AI prints it), or a line followed by boilerplate, a date
  /// header, or the end of the page. A wrapped food-name fragment (e.g.
  /// `Grandma's Report` above its numeric row) is always followed by its
  /// row or another fragment, so it reaches the pending-name buffer.
  static final _reportTitlePattern = RegExp(
    r"^\p{L}[\p{L}\p{M} .'\u2019-]*['\u2019]s Report$",
    unicode: true,
  );

  static const _monthNames = {
    'January': 1,
    'February': 2,
    'March': 3,
    'April': 4,
    'May': 5,
    'June': 6,
    'July': 7,
    'August': 8,
    'September': 9,
    'October': 10,
    'November': 11,
    'December': 12,
  };

  /// Parses [pdfBytes] into a list of `ParsedDay`s. [onProgress] hears
  /// `(0, pageCount)` once the PDF is open, then `(n, pageCount)` after each
  /// page.
  Future<List<ParsedDay>> parse(
    Uint8List pdfBytes, {
    PdfParseProgress? onProgress,
  }) async {
    // An explicit cache dir: pdfrx's default reads `$HOME`, which the iOS
    // app process doesn't have, and would throw before any parse.
    await pdfrxInitialize(
      tmpPath:
          Pdfrx.cacheDirectoryPath ??
          '${Directory.systemTemp.path}/pdfrx.cache',
    );
    final document = await PdfDocument.openData(pdfBytes);
    try {
      final days = <ParsedDay>[];
      final pages = document.pages;
      onProgress?.call(0, pages.length);
      for (final (i, page) in pages.indexed) {
        final rawText = await page.loadText();
        days.addAll(parsePageLines((rawText?.fullText ?? '').split('\n')));
        onProgress?.call(i + 1, pages.length);
      }
      return days;
    } finally {
      await document.dispose();
    }
  }

  /// Parses the text [lines] of a single PDF page into that page's
  /// `ParsedDay`s. This is the per-page seam of [parse], carrying all the
  /// fragile text-shape logic — token lookahead, boilerplate skipping,
  /// multi-line name reassembly, reading the `TOTAL` line — with no PDF I/O,
  /// so it can be exercised in CI without the gitignored reference export.
  /// `currentDate`/the pending-name buffer are page-scoped, matching the
  /// ported algorithm (see the class doc).
  @visibleForTesting
  List<ParsedDay> parsePageLines(List<String> lines) {
    final days = <ParsedDay>[];
    DateTime? currentDate;
    var pendingName = '';
    var currentEntries = <ParsedFoodEntry>[];

    final trimmed = [
      for (final rawLine in lines)
        if (rawLine.trim() case final line when line.isNotEmpty) line,
    ];

    for (final (index, line) in trimmed.indexed) {
      if (_isPageTitle(trimmed, index) || _isBoilerplate(line)) continue;

      final dateMatch = _dateHeaderPattern.firstMatch(line);
      if (dateMatch != null) {
        final month = _monthNames[dateMatch.group(1)];
        if (month != null) {
          currentDate = DateTime(
            int.parse(dateMatch.group(3)!),
            month,
            int.parse(dateMatch.group(2)!),
          );
          pendingName = '';
        }
        continue;
      }

      if (line.startsWith('TOTAL')) {
        final totalMatch = _totalCaloriesPattern.firstMatch(line);
        if (totalMatch != null && currentDate != null) {
          days.add(
            ParsedDay(
              date: currentDate,
              caloriesEaten: int.parse(totalMatch.group(1)!),
              foodEntries: List.of(currentEntries),
            ),
          );
        }
        currentEntries = [];
        pendingName = '';
        continue;
      }

      final tokens = line.split(RegExp(r'\s+'));
      final entry = _tryParseFoodRow(tokens, pendingName);
      if (entry != null) {
        currentEntries.add(entry);
        pendingName = '';
      } else {
        pendingName = pendingName.isEmpty ? line : '$pendingName $line';
      }
    }

    return days;
  }

  ParsedFoodEntry? _tryParseFoodRow(List<String> tokens, String pendingName) {
    if (tokens.length < 8) return null;
    final tail = tokens.sublist(tokens.length - 8);
    final calories = tail[0];
    final grams = tail.sublist(1, 6);
    final milligrams = tail[6];
    final time = tail[7];

    if (!_intPattern.hasMatch(calories)) return null;
    if (!grams.every(_gramsPattern.hasMatch)) return null;
    if (!_milligramsPattern.hasMatch(milligrams)) return null;
    if (!_timePattern.hasMatch(time)) return null;

    final nameTokens = tokens.sublist(0, tokens.length - 8);
    final name = [
      pendingName,
      ...nameTokens,
    ].where((s) => s.isNotEmpty).join(' ').trim();
    if (name.isEmpty) return null;

    return ParsedFoodEntry(
      name: name,
      calories: int.parse(calories),
      proteinG: _stripUnit(grams[0]),
      carbsG: _stripUnit(grams[1]),
      fatG: _stripUnit(grams[2]),
      fiberG: _stripUnit(grams[3]),
      sugarG: _stripUnit(grams[4]),
      sodiumMg: _stripUnit(milligrams),
      loggedAtTime: time,
    );
  }

  int _stripUnit(String token) =>
      int.parse(token.replaceAll(RegExp(r'[a-z]+$'), ''));

  /// Whether `lines[index]` is the report title rather than a wrapped
  /// food-name fragment that happens to look like one. See
  /// [_reportTitlePattern].
  bool _isPageTitle(List<String> lines, int index) {
    if (!_reportTitlePattern.hasMatch(lines[index])) return false;
    if (index == 0 || index == lines.length - 1) return true;
    final next = lines[index + 1];
    return _isBoilerplate(next) || _dateHeaderPattern.hasMatch(next);
  }

  bool _isBoilerplate(String line) =>
      _boilerplateLines.contains(line) || line.startsWith('Start:');
}
