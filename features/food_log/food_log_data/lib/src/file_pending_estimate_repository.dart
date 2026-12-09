import 'dart:convert';
import 'dart:io';

import 'package:failures/failures.dart';
import 'package:food_log_data/src/health_food_log_repository.dart';
import 'package:food_log_data/src/pending_estimates_json.dart';
import 'package:food_log_domain/food_log_domain.dart';

/// A [PendingEstimateRepository] kept in one small JSON file on this
/// iPhone, `pending_estimates.json` (shape in [encodePendingEstimatesFile]).
///
/// **Device-only, by design** (CLAUDE.md §7): the app keeps it in the
/// application support directory, next to `onboarding.json`. Never
/// SwiftData or CloudKit, never synced: what someone ate is health
/// information (App Store 5.1.3(ii)). Like any local file it's in the
/// person's own iOS device backup. It holds a meal's time, kind, text,
/// locale and estimate, never a photo (that waits in the caches directory,
/// #231).
///
/// - **Lazy.** The constructor does no I/O; the file is located on first
///   use.
/// - **Serialized.** Operations run one at a time in call order, so a
///   write's read-modify-write can't interleave with another's.
/// - **No cache.** Every call reads the file (a few meals at most).
/// - **Missing or unreadable reads as empty** (not UTF-8, not JSON, not the
///   shape Steady writes, or another version): a waiting meal is worth a
///   day at most, so the next write replaces the file rather than refusing.
/// - **Expired meals are dropped** on every read, and written out on the
///   next write ([livePendingEstimates]).
/// - **Atomic writes.** A write goes to `<file>.tmp` and is renamed over the
///   file. Parent directories are created if missing.
/// - **File-system errors** (and a `locate` that throws) are
///   `Err(PendingEstimateStorageFailure)`; nothing is written.
class FilePendingEstimateRepository implements PendingEstimateRepository {
  /// Creates a store backed by [file]. Does no I/O until first use.
  FilePendingEstimateRepository(
    File file, {
    DateTime Function()? clock,
    String Function()? newId,
  }) : this.locatedBy(() async => file, clock: clock, newId: newId);

  /// Creates a store whose file is found by [locate] on first use (e.g.
  /// under `getApplicationSupportDirectory()`). [clock] is "now" for new
  /// meals and expiry; [newId] makes a meal's id (a random UUID by
  /// default).
  FilePendingEstimateRepository.locatedBy(
    Future<File> Function() locate, {
    DateTime Function()? clock,
    String Function()? newId,
  }) : _locate = locate,
       _clock = clock ?? DateTime.now,
       _newId = newId ?? randomFoodLogId;

  final Future<File> Function() _locate;
  final DateTime Function() _clock;
  final String Function() _newId;

  File? _file;

  Future<void> _queue = Future<void>.value();

  @override
  ResultFuture<List<PendingEstimate>> pending() => _run(_read);

  @override
  ResultFuture<PendingEstimate> start({
    required FoodEstimateKind kind,
    required String locale,
    String? text,
  }) => _run((file) async {
    switch (await _read(file)) {
      case Err(:final failure):
        return Err(failure);
      case Ok(value: final live):
        final meal = PendingEstimate(
          id: _newId(),
          createdAt: _clock().toUtc(),
          kind: kind,
          locale: locale,
          text: text,
          state: PendingEstimateState.estimating,
        );
        final written = await _write(file, [...live, meal]);
        return written is Err<Unit> ? Err(written.failure) : Ok(meal);
    }
  });

  @override
  ResultFuture<PendingEstimate> markReady(String id, FoodEstimate estimate) =>
      _move(id, PendingEstimateState.ready, estimate: estimate);

  @override
  ResultFuture<PendingEstimate> markReviewed(String id) =>
      _move(id, PendingEstimateState.reviewed);

  @override
  ResultFuture<PendingEstimate> discard(String id) =>
      _move(id, PendingEstimateState.discarded);

  ResultFuture<PendingEstimate> _move(
    String id,
    PendingEstimateState next, {
    FoodEstimate? estimate,
  }) => _run((file) async {
    switch (await _read(file)) {
      case Err(:final failure):
        return Err(failure);
      case Ok(value: final live):
        switch (movePendingEstimate(live, id, next, estimate: estimate)) {
          case Err(:final failure):
            return Err(failure);
          case Ok(value: (:final kept, :final moved)):
            final written = await _write(file, kept);
            return written is Err<Unit> ? Err(written.failure) : Ok(moved);
        }
    }
  });

  /// The waiting meals in [file]: missing or unreadable is none.
  Future<Result<List<PendingEstimate>>> _read(File file) async {
    final List<int> bytes;
    try {
      bytes = await file.readAsBytes();
    } on PathNotFoundException {
      return const Ok([]);
    } on FileSystemException catch (e) {
      return Err(
        PendingEstimateStorageFailure(
          'Could not read the pending estimates file ${file.path}',
          cause: e,
        ),
      );
    }
    try {
      final meals = decodePendingEstimatesFile(jsonDecode(utf8.decode(bytes)));
      return Ok(livePendingEstimates(meals, now: _clock()));
    } on FormatException {
      return const Ok([]);
    }
  }

  Future<Result<Unit>> _write(File file, List<PendingEstimate> meals) async {
    final tmp = File('${file.path}.tmp');
    try {
      await file.parent.create(recursive: true);
      await tmp.writeAsString(
        jsonEncode(
          encodePendingEstimatesFile(
            livePendingEstimates(meals, now: _clock()),
          ),
        ),
        flush: true,
      );
      await tmp.rename(file.path);
      return const Ok(unit);
    } on FileSystemException catch (e) {
      return Err(
        PendingEstimateStorageFailure(
          'Could not write the pending estimates file ${file.path}',
          cause: e,
        ),
      );
    }
  }

  /// Runs [op] with the located file, after every earlier operation.
  Future<Result<T>> _run<T>(Future<Result<T>> Function(File file) op) {
    final next = _queue.then((_) async {
      final File file;
      try {
        file = _file ??= await _locate();
      } on Object catch (e) {
        return Err<T>(
          PendingEstimateStorageFailure(
            'Could not find the pending estimates file',
            cause: e,
          ),
        );
      }
      return await op(file);
    });
    _queue = next.then<void>((_) {}, onError: (Object _) {});
    return next;
  }
}
