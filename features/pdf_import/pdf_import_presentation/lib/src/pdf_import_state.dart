import 'package:failures/failures.dart';
import 'package:pdf_import_domain/pdf_import_domain.dart';

/// Where the PDF import flow is: one subclass per screen state.
///
/// A hand-written sealed class rather than `AsyncValue<List<ParsedDay>?>`.
/// The flow has two separate async operations (parse, then commit) whose
/// failures recover differently: a parse failure sends the user back to
/// pick another file, while a commit failure must keep the parsed days on
/// screen so "Import" can be retried. `AsyncValue` could only tell those
/// apart through `hasValue` combinations (loading-with-value = committing,
/// error-with-value = commit failed), which a reader has to decode. Here
/// each state is named. Failures are still the repository's typed
/// [Failure], translated from `Result` at the Notifier boundary
/// (CLAUDE.md §4, §9).
sealed class PdfImportState {
  const PdfImportState();
}

/// Nothing chosen yet. The screen offers the file picker.
final class PdfImportEmpty extends PdfImportState {
  /// Creates the initial state.
  const PdfImportEmpty();
}

/// A PDF was chosen and is being parsed: [pagesRead] of [pageCount] pages
/// so far, once the PDF is open.
final class PdfImportParsing extends PdfImportState {
  /// Creates the parsing state; [pageCount] is `null` until the PDF is
  /// open.
  const PdfImportParsing({this.pagesRead = 0, this.pageCount});

  /// Pages read so far.
  final int pagesRead;

  /// The PDF's pages, or `null` before it's open.
  final int? pageCount;

  /// How far along, 0 to 1, by pages read; `null` until the page count is
  /// known (an indeterminate bar, never a made-up percentage).
  double? get progress => switch (pageCount) {
    final count? when count > 0 => (pagesRead / count).clamp(0, 1),
    _ => null,
  };
}

/// Opening or parsing the PDF failed. The user can pick another file.
final class PdfImportParseFailed extends PdfImportState {
  /// Creates a parse-failure state carrying [failure].
  const PdfImportParseFailed(this.failure);

  /// Why opening or parsing failed.
  final Failure failure;
}

/// The PDF parsed; [days] are shown for review before committing.
///
/// [days] may be empty (the PDF had no Cal AI day sections). While
/// [isCommitting] the import is in flight. [commitFailure] is set when the
/// last commit attempt failed, and the user can retry. [isSample] is true
/// when the days came from the bundled sample export rather than a chosen
/// file.
final class PdfImportPreview extends PdfImportState {
  /// Creates a preview of [days].
  ///
  /// [isCommitting] and [commitFailure] are mutually exclusive: a retry
  /// clears the previous failure when it starts.
  const PdfImportPreview(
    this.days, {
    this.isCommitting = false,
    this.commitFailure,
    this.isSample = false,
  }) : assert(
         !isCommitting || commitFailure == null,
         'A commit in flight has no failure yet',
       );

  /// The parsed days, in the order the PDF listed them.
  final List<ParsedDay> days;

  /// Whether `commitDailyTotals` is in flight.
  final bool isCommitting;

  /// The failure from the last commit attempt, if it failed.
  final Failure? commitFailure;

  /// Whether [days] came from the bundled sample export
  /// (`PdfImportController.chooseSamplePdf`).
  final bool isSample;
}

/// The parsed days' totals were committed. Terminal for this flow.
final class PdfImportCommitted extends PdfImportState {
  /// Creates the committed state for [days].
  const PdfImportCommitted(this.days, {this.isSample = false});

  /// The days that were committed.
  final List<ParsedDay> days;

  /// Whether [days] came from the bundled sample export. The screen then
  /// says how to remove them (Settings → Sample data).
  final bool isSample;
}
