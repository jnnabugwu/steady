import 'dart:convert';

import 'package:checkin_domain/checkin_domain.dart';
import 'package:coach_domain/coach_domain.dart';
import 'package:daily_metrics_domain/daily_metrics_domain.dart';
import 'package:data_export_domain/src/export_file.dart';
import 'package:data_export_domain/src/export_format.dart';
import 'package:failures/failures.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'export_bundle.freezed.dart';

/// Why a JSON export left out the coach history.
enum CoachHistoryLeftOut {
  /// The stored history isn't in the format Steady writes
  /// (`CoachHistoryUnreadableFailure`). It stays that way until the person
  /// deletes it in Settings → Coach.
  unreadable,

  /// Any other read failure, such as a file-system error
  /// (`CoachHistoryStorageFailure`). The history may be fine, so exporting
  /// again may include it.
  readFailed,
}

/// Everything one export holds, and how it's written as CSV or JSON.
///
/// That's the user's [dailyMetrics] rows, which carry both the metrics
/// (calories, steps) and the check-in `loggingStatus` (there is no separate
/// check-in table), and on the iPhone their [coachSessions]. The JSON shape
/// is versioned ([schemaVersion]).
///
/// **Coach sessions: date, kind and summary only** (decided 2026-10-24),
/// never the transcript. They're in the JSON only, as `coachSessions`; the
/// CSV stays one row per day. A summary may mention Health numbers the
/// coach discussed; that's accepted, since the export is a file the person
/// chooses to share, not iCloud storage (CLAUDE.md §7).
///
/// **Coach history that can't be read is left out, not fatal** (decided
/// 2026-10-25): [coachHistoryFailure] holds why, [coachSessions] is
/// `null`, and the JSON writes `"coachSessions": null`. So `coachSessions`
/// has three states: an array (the sessions, possibly `[]`), `null` (this
/// device has a coach, but its history couldn't be read, so it isn't in
/// this file), and absent (no coach on this device, the Mac). It's the one
/// part of an export that may be missing; the daily rows never are.
/// [coachHistoryLeftOut] says which kind of read failure it was, so the
/// screen can say what to do about it.
///
/// **Saved foods** (iPhone, #237) are in the JSON only, as `savedFoods`:
/// each one's name, amount, calories and macros, as the person saved them.
/// The CSV stays one row per day. Absent where there are no saved foods
/// to read (the Mac).
///
/// **Meals** (My meals, #371) are in the JSON only too, as `meals`: each
/// one's name, when it was saved and its items (name, amount, calories,
/// macros, `estimated`), never its id. Absent where there are no meals to
/// read (the Mac).
///
/// **Weekly promises** (iPhone, #401) are in the JSON only, as `promises`:
/// each one's first day (a Friday) and its words. Absent where there are
/// none to read (the Mac).
///
/// **Null is not zero.** A missing field is written as an empty CSV cell
/// and a JSON `null`, never `0`: "logged zero" and "nothing recorded" mean
/// different things (see `DailyMetric`).
@freezed
abstract class ExportBundle with _$ExportBundle {
  /// Creates an export bundle.
  @Assert(
    'coachHistoryFailure == null || coachSessions == null',
    'unreadable coach history has no sessions to export',
  )
  const factory ExportBundle({
    /// When the export was made. Written to the JSON as UTC ISO 8601, and
    /// its local calendar date names the file.
    required DateTime exportedAt,

    /// The rows to export, in any order: both encoders sort by date.
    required List<DailyMetric> dailyMetrics,

    /// The coach sessions to export, in any order: the JSON lists them
    /// oldest first. An empty list is a coach with no sessions yet. Only
    /// each session's date, kind and summary are written.
    ///
    /// `null` in two cases, told apart by [coachHistoryFailure]:
    /// - no coach on this device (the Mac; [coachHistoryFailure] is
    ///   `null`): the JSON leaves the `coachSessions` key out;
    /// - the coach history couldn't be read ([coachHistoryFailure] is
    ///   set): the JSON writes `"coachSessions": null`.
    List<CoachSession>? coachSessions,

    /// Why this device's coach history couldn't be read, or `null` if it
    /// was read (or there's no coach). When set, [coachSessions] is `null`
    /// and the JSON's `coachSessions` is `null` (left out) rather than
    /// absent or an array. Never written to the file.
    Failure? coachHistoryFailure,

    /// The saved foods to export (iPhone, #237), in any order: the JSON
    /// lists them by name. `null` where this device has none to read (the
    /// Mac): the JSON leaves the `savedFoods` key out.
    List<SavedFood>? savedFoods,

    /// The saved meals to export (iPhone, #371), in any order: the JSON
    /// lists them by name. `null` where this device has none to read (the
    /// Mac): the JSON leaves the `meals` key out.
    List<Meal>? meals,

    /// The weekly promises to export (iPhone, #401), in any order: the JSON
    /// lists them oldest first. `null` where this device has none to read
    /// (the Mac): the JSON leaves the `promises` key out.
    List<WeekPromise>? promises,
  }) = _ExportBundle;

  const ExportBundle._();

  /// Whether this device has a coach whose history couldn't be read, so
  /// it was left out of the export.
  bool get coachHistoryUnreadable => coachHistoryFailure != null;

  /// What kind of failure left the coach history out, or `null` if
  /// nothing was left out.
  CoachHistoryLeftOut? get coachHistoryLeftOut => switch (coachHistoryFailure) {
    null => null,
    CoachHistoryUnreadableFailure() => CoachHistoryLeftOut.unreadable,
    _ => CoachHistoryLeftOut.readFailed,
  };

  /// The JSON export's format version. Bump it when the JSON shape changes
  /// in a way an importer has to know about.
  ///
  /// - 1: `exportedAt` and `dailyMetrics`.
  /// - 2: adds `coachSessions` ([coachSessionColumns]), present only in an
  ///   export made on a device with the coach (the iPhone): an array of
  ///   sessions, or `null` when the coach history couldn't be read and was
  ///   left out ([coachHistoryUnreadable]).
  /// - 3: adds `savedFoods` ([savedFoodColumns], #237), present only in an
  ///   export made on a device with food logging (the iPhone): an array,
  ///   `[]` for none.
  /// - 4: adds `meals` ([mealColumns], [mealItemColumns], #371), present
  ///   only in an export made on a device with food logging (the iPhone):
  ///   an array, `[]` for none. Each meal has its `items`.
  /// - 5: adds `promises` ([promiseColumns], #401), present only in an
  ///   export made on a device with weekly promises (the iPhone): an array,
  ///   `[]` for none.
  static const int schemaVersion = 5;

  /// CSV header and JSON object keys for one day, in their stable order.
  /// Named after the `DailyMetric` fields.
  static List<String> get columns => [for (final (name, _) in _fields) name];

  /// JSON object keys for one coach session, in their stable order. No
  /// transcript.
  static List<String> get coachSessionColumns => [
    for (final (name, _) in _coachFields) name,
  ];

  /// JSON object keys for one saved food, in their stable order.
  static List<String> get savedFoodColumns => [
    for (final (name, _) in _savedFoodFields) name,
  ];

  /// JSON object keys for one meal, in their stable order.
  static List<String> get mealColumns => [
    for (final (name, _) in _mealFields) name,
  ];

  /// JSON object keys for one item of a meal, in their stable order.
  static List<String> get mealItemColumns => [
    for (final (name, _) in _mealItemFields) name,
  ];

  /// JSON object keys for one weekly promise, in their stable order.
  static List<String> get promiseColumns => [
    for (final (name, _) in _promiseFields) name,
  ];

  /// The file to hand to the share sheet for [format]:
  /// `steady-export-<yyyy-MM-dd>.<ext>`, dated by [exportedAt]'s local
  /// calendar date.
  ExportFile toFile(ExportFormat format) => ExportFile(
    fileName:
        'steady-export-${formatIsoDate(exportedAt)}.${format.fileExtension}',
    mimeType: format.mimeType,
    contents: switch (format) {
      ExportFormat.csv => encodeCsv(),
      ExportFormat.json => encodeJson(),
    },
  );

  /// One header line, then one line per day sorted by date. Lines end with
  /// CRLF (RFC 4180), cells are escaped with [encodeCsvField], and a null
  /// field is an empty cell.
  String encodeCsv() {
    final buffer = StringBuffer()..write(_csvLine(columns));
    for (final metric in _sortedMetrics) {
      buffer.write(
        _csvLine([for (final (_, read) in _fields) read(metric)?.toString()]),
      );
    }
    return buffer.toString();
  }

  /// `{"schemaVersion": 5, "exportedAt": ..., "dailyMetrics": [...],
  /// "coachSessions": [...], "savedFoods": [...], "meals": [...],
  /// "promises": [...]}`, indented, with one object per day sorted by date
  /// and every key present. A null field stays `null`.
  ///
  /// `coachSessions` is an array when [coachSessions] isn't `null`: one
  /// object per session (`date`, `kind`, `summary`), oldest first. It's
  /// `null` when [coachHistoryUnreadable], and absent otherwise (no coach
  /// on this device).
  String encodeJson() => const JsonEncoder.withIndent('  ').convert({
    'schemaVersion': schemaVersion,
    'exportedAt': exportedAt.toUtc().toIso8601String(),
    'dailyMetrics': [
      for (final metric in _sortedMetrics)
        {for (final (name, read) in _fields) name: read(metric)},
    ],
    if (coachSessions case final sessions?)
      'coachSessions': [
        for (final session in [...sessions]..sort(_oldestFirst))
          {for (final (name, read) in _coachFields) name: read(session)},
      ]
    else if (coachHistoryUnreadable)
      'coachSessions': null,
    if (savedFoods case final foods?)
      'savedFoods': [
        for (final food in sortSavedFoods(foods))
          {for (final (name, read) in _savedFoodFields) name: read(food)},
      ],
    if (meals case final saved?)
      'meals': [
        for (final meal in sortMeals(saved))
          {for (final (name, read) in _mealFields) name: read(meal)},
      ],
    if (promises case final made?)
      'promises': [
        for (final promise in [
          ...made,
        ]..sort((a, b) => a.weekStart.compareTo(b.weekStart)))
          {for (final (name, read) in _promiseFields) name: read(promise)},
      ],
  });

  List<DailyMetric> get _sortedMetrics =>
      [...dailyMetrics]..sort((a, b) => a.date.compareTo(b.date));

  static int _oldestFirst(CoachSession a, CoachSession b) =>
      compareCoachSessionsNewestFirst(b, a);

  static String _csvLine(List<String?> cells) =>
      '${cells.map(encodeCsvField).join(',')}\r\n';
}

/// One day's fields, in column order: the shared source of truth for the
/// CSV header, CSV cells and JSON keys, so the two formats can't drift.
final List<(String, Object? Function(DailyMetric))> _fields = [
  ('date', (m) => formatIsoDate(m.date)),
  ('caloriesEaten', (m) => m.caloriesEaten),
  ('caloriesBurnedActive', (m) => m.caloriesBurnedActive),
  ('caloriesBurnedBasal', (m) => m.caloriesBurnedBasal),
  ('steps', (m) => m.steps),
  ('loggingStatus', (m) => m.loggingStatus?.name),
];

/// One coach session's exported fields, in key order: its local calendar
/// date (like a day's `date`), kind and summary. Never its messages.
final List<(String, Object? Function(CoachSession))> _coachFields = [
  ('date', (s) => formatIsoDate(s.startedAt)),
  ('kind', (s) => s.kind.name),
  ('summary', (s) => s.summary),
];

/// One saved food's exported fields, in key order: what the person saved,
/// and when (UTC). Never anything from Apple Health.
final List<(String, Object? Function(SavedFood))> _savedFoodFields = [
  ('name', (f) => f.name),
  ('amount', (f) => f.amount),
  ('kcal', (f) => f.kcal),
  ('proteinGrams', (f) => f.proteinGrams),
  ('carbsGrams', (f) => f.carbsGrams),
  ('fatGrams', (f) => f.fatGrams),
  ('estimated', (f) => f.estimated),
  ('savedAt', (f) => f.savedAt.toUtc().toIso8601String()),
];

/// One saved meal's exported fields, in key order. Never its id.
final List<(String, Object? Function(Meal))> _mealFields = [
  ('name', (m) => m.name),
  ('savedAt', (m) => m.savedAt.toUtc().toIso8601String()),
  (
    'items',
    (m) => [
      for (final item in m.items)
        {for (final (name, read) in _mealItemFields) name: read(item)},
    ],
  ),
];

/// One weekly promise's exported fields, in key order.
final List<(String, Object? Function(WeekPromise))> _promiseFields = [
  ('weekStart', (p) => formatIsoDate(p.weekStart)),
  ('text', (p) => p.text),
];

/// One item of a meal, in key order.
final List<(String, Object? Function(FoodItemDraft))> _mealItemFields = [
  ('name', (i) => i.name),
  ('amount', (i) => i.amount),
  ('kcal', (i) => i.kcal),
  ('proteinGrams', (i) => i.proteinGrams),
  ('carbsGrams', (i) => i.carbsGrams),
  ('fatGrams', (i) => i.fatGrams),
  ('estimated', (i) => i.estimated),
];

/// [date]'s calendar date as `yyyy-MM-dd`, ignoring any time of day.
///
/// The year is at least four digits, with a leading `-` before the year
/// zero (ISO 8601's astronomical numbering, as `DateTime` uses): year -5
/// is `-0005`, year 10000 is `10000`. The export reads every day a
/// `DateTime` can hold, so a year like -5 must not come out as `00-5`.
String formatIsoDate(DateTime date) {
  final sign = date.year < 0 ? '-' : '';
  final y = '$sign${date.year.abs().toString().padLeft(4, '0')}';
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

/// One RFC 4180 CSV cell: `null` becomes an empty cell, and a value
/// containing a comma, double quote, CR or LF is wrapped in double quotes
/// with any double quote inside doubled.
String encodeCsvField(String? value) {
  if (value == null) return '';
  if (!value.contains(RegExp('[",\r\n]'))) return value;
  return '"${value.replaceAll('"', '""')}"';
}
