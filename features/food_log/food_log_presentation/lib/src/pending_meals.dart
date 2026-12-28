import 'dart:async';

import 'package:analytics/analytics.dart';
import 'package:failures/failures.dart';
import 'package:flutter/foundation.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_presentation/src/food_log_copy.dart';
import 'package:food_log_presentation/src/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'pending_meals.g.dart';

/// Where a waiting meal is, as its row on Today shows it.
enum PendingMealStatus {
  /// Being estimated, or waiting to be sent again: the progress bar over a
  /// skeleton.
  estimating,

  /// The estimate is back with items: "About 640 · not counted until you
  /// check it", and Review.
  ready,

  /// The estimate is back with nothing to log (`notFood`).
  nothingFound,

  /// The estimate failed while Steady was on screen: why, then Try again,
  /// Add by hand or Discard.
  failed,
}

/// One meal waiting in Today's food (#231): the stored meal, and what this
/// run of the app knows about it.
@immutable
final class PendingMeal {
  /// Creates the row's meal.
  const PendingMeal({required this.meal, this.failure, this.sending = false});

  /// The meal as `pending_estimates.json` has it.
  final PendingEstimate meal;

  /// Why its last estimate failed, while it's still estimating. Kept in
  /// memory only: on the next launch the meal is sent again.
  final FoodEstimateFailure? failure;

  /// Whether its request is in flight.
  final bool sending;

  /// The meal's id.
  String get id => meal.id;

  /// Where it is.
  PendingMealStatus get status => switch (meal) {
    PendingEstimate(estimate: final estimate?)
        when estimate.notFood || estimate.items.isEmpty =>
      PendingMealStatus.nothingFound,
    PendingEstimate(estimate: _?) => PendingMealStatus.ready,
    _ when failure != null && !sending => PendingMealStatus.failed,
    _ => PendingMealStatus.estimating,
  };

  @override
  bool operator ==(Object other) =>
      other is PendingMeal &&
      other.meal == meal &&
      other.failure == failure &&
      other.sending == sending;

  @override
  int get hashCode => Object.hash(meal, failure, sending);
}

/// A [Failure] was already mapped at the `_data` boundary: surface it at
/// once instead of retrying (CLAUDE.md §4).
Duration? _retryUnlessFailure(int retryCount, Object error) =>
    error is Failure ? null : ProviderContainer.defaultRetry(retryCount, error);

/// The meals waiting in Today's food (#231; docs/technical_decisions.md,
/// "Steady is the food log", item 11): saved at once on this iPhone
/// (`pending_estimates.json`), estimated in the background, and counted
/// nowhere until the person reviews them and Log it saves them to Apple
/// Health.
///
/// - **Sent under a background task** ([foodBackgroundWorkProvider]), so an
///   estimate already sent can come back after Steady leaves the screen.
///   The request is always the meal's own ([PendingEstimate.estimateRequest],
///   its id as the `requestId`), so sending it again is never counted twice.
/// - **When it's back:** on screen, the in-app banner
///   ([readyEstimateBannerProvider]); off screen, a local notification
///   ([foodEstimateNotificationsProvider]). Only for an estimate with
///   items: one with nothing to log just says so in its row.
/// - **A failure** shows in the row, except a dropped connection or a
///   server error while Steady is off screen (iOS may have stopped the
///   request when it suspended Steady): that meal stays estimating and is
///   sent again when Steady comes back ([resumePendingEstimates]).
/// - **Resumed at launch and on every return to the foreground**
///   ([resumePendingEstimates]): every meal still estimating that isn't
///   being sent and hasn't failed this run is sent again.
///
/// One public method per domain event (CLAUDE.md §4). `keepAlive`: the
/// requests outlive every screen, and the app reads it from launch to the
/// last result.
@Riverpod(keepAlive: true, retry: _retryUnlessFailure)
class PendingMeals extends _$PendingMeals {
  final _failures = <String, FoodEstimateFailure>{};
  final _sending = <String, Future<void>>{};
  final _spoken = <String>{};

  /// Meals the person reviewed or discarded whose store write failed: no
  /// longer shown or reviewable (so one can't be saved to Health twice),
  /// and written again on the next resume until the store takes it.
  final _leaving = <String, PendingEstimateState>{};

  @override
  Future<List<PendingMeal>> build() async {
    final result = await ref.watch(pendingEstimateRepositoryProvider).pending();
    return switch (result) {
      Ok(:final value) => _view(value),
      Err(:final failure) => throw failure,
    };
  }

  /// Every request in flight, done: for tests.
  @visibleForTesting
  Future<void> get settled => Future.wait([..._sending.values]);

  /// Whether the meal [id] was described by voice (for `food_logged`'s
  /// method). Known for this run of the app only; a meal from before a
  /// relaunch counts as typed.
  bool wasSpoken(String id) => _spoken.contains(id);

  /// Whether the meal [id] was reviewed or discarded this run, though the
  /// store hasn't taken it yet: it isn't shown, and can't be reviewed again.
  bool hasLeft(String id) => _leaving.containsKey(id);

  /// Domain event: MealEstimateStarted. Saves a meal of [kind], with
  /// [text] ([spoken] if it was said) in [locale], on this iPhone, and
  /// sends it for an estimate in the background. A photo meal's [jpeg]
  /// (already shrunk) waits in `FoodPhotoStore` until its estimate is
  /// back. Returns the meal at once, or the store's failure (nothing was
  /// sent).
  Future<Result<PendingEstimate>> estimateMealInBackground({
    required FoodEstimateKind kind,
    required String locale,
    String? text,
    bool spoken = false,
    Uint8List? jpeg,
  }) async {
    final photos = ref.read(foodPhotoStoreProvider);
    if (kind == FoodEstimateKind.photo && (jpeg == null || photos == null)) {
      return const Err(FoodPhotoGoneFailure());
    }
    final repository = ref.read(pendingEstimateRepositoryProvider);
    var started = await repository.start(
      kind: kind,
      locale: locale,
      text: text,
    );
    if (!ref.mounted) return started;
    if ((started, jpeg, photos) case (
      Ok(value: final meal),
      final jpeg?,
      final photos?,
    )) {
      final kept = await photos.keep(meal.id, jpeg);
      if (!ref.mounted) return started;
      if (kept case Err(:final failure)) {
        // No photo, no estimate: the meal doesn't wait for one. If the
        // store can't take the discard either, the meal is hidden and
        // written again on resume, like any other that left.
        final discarded = await _write(meal.id, PendingEstimateState.discarded);
        if (!ref.mounted) return Err(failure);
        if (discarded is Err) {
          _leaving[meal.id] = PendingEstimateState.discarded;
        }
        started = Err(failure);
      }
    }
    if (started case Ok(value: final meal)) {
      if (spoken) _spoken.add(meal.id);
      ref
          .read(analyticsProvider)
          .record(AnalyticsEvent.foodEstimateStarted(photo: _isPhoto(meal)));
      unawaited(_send(meal));
      // Its row shows before the screen closes.
      await _refresh();
    }
    return started;
  }

  /// Domain event: PendingEstimatesResumed. Reads the waiting meals again
  /// (expired ones leave) and sends every one still estimating that isn't
  /// in flight and hasn't failed this run. Called at launch and on every
  /// return to the foreground.
  Future<void> resumePendingEstimates() async {
    await _writeLeaving();
    if (!ref.mounted) return;
    final meals = await _refresh();
    if (!ref.mounted || meals == null) return;
    // A photo goes once its meal stops waiting, or after a day, even if
    // Steady wasn't running when that happened.
    await ref
        .read(foodPhotoStoreProvider)
        ?.sweep(
          waiting: {
            for (final meal in meals)
              if (meal.estimate == null && !_leaving.containsKey(meal.id))
                meal.id,
          },
        );
    if (!ref.mounted) return;
    for (final meal in meals) {
      if (meal.estimate == null &&
          !_sending.containsKey(meal.id) &&
          !_failures.containsKey(meal.id) &&
          !_leaving.containsKey(meal.id)) {
        unawaited(_send(meal));
      }
    }
  }

  /// Domain event: MealEstimateRetried. Sends the failed meal [id] again
  /// (the same request, so it's counted once).
  Future<void> retryMealEstimate(String id) async {
    final meal = _find(id);
    if (meal == null || meal.status != PendingMealStatus.failed) return;
    await _send(meal.meal);
  }

  /// Domain event: PendingMealDiscarded. The person threw the meal [id]
  /// away (or added it by hand instead): it leaves the store, and its
  /// notification and banner go. If the store can't take it, the meal is
  /// still gone from Today ([hasLeft]) and written again on resume; the
  /// store's failure is returned.
  Future<Result<Unit>> discardPendingMeal(String id) =>
      _leave(id, PendingEstimateState.discarded);

  /// Domain event: PendingMealReviewed. The meal [id] was checked and Log
  /// it saved it to Apple Health: it leaves the store, and its notification
  /// and banner go. Health is now the only place it counts. If the store
  /// can't take it, the meal is still gone from Today and can't be reviewed
  /// again ([hasLeft]), so it's never saved twice; it's written again on
  /// resume, and the store's failure is returned.
  Future<Result<Unit>> markMealReviewed(String id) =>
      _leave(id, PendingEstimateState.reviewed);

  Future<Result<Unit>> _leave(String id, PendingEstimateState next) async {
    final result = await _write(id, next);
    if (!ref.mounted) return result;
    if (result is Err) _leaving[id] = next;
    // The person has acted on it either way: its banner and notification
    // go, and Today stops showing it.
    await _forget(id);
    if (!ref.mounted) return result;
    if (result is Ok) {
      await _refresh();
    } else {
      _show();
    }
    return result;
  }

  Future<Result<Unit>> _write(String id, PendingEstimateState next) async {
    final repository = ref.read(pendingEstimateRepositoryProvider);
    final result = next == PendingEstimateState.reviewed
        ? await repository.markReviewed(id)
        : await repository.discard(id);
    return switch (result) {
      Ok() => const Ok(unit),
      Err(:final failure) => Err(failure),
    };
  }

  /// Writes again every meal that left this run but the store didn't take.
  Future<void> _writeLeaving() async {
    for (final entry in [..._leaving.entries]) {
      final id = entry.key;
      final result = await _write(id, entry.value);
      if (!ref.mounted) return;
      if (result is Ok) _leaving.remove(id);
    }
  }

  /// Sends [meal] under a background task, unless it's already in flight.
  Future<void> _send(PendingEstimate meal) {
    final id = meal.id;
    if (_sending[id] case final inFlight?) return inFlight;
    _failures.remove(id);
    final done = _sendNow(meal).whenComplete(() {
      _sending.removeWhere((key, _) => key == id);
    });
    _sending[id] = done;
    _show();
    return done;
  }

  Future<void> _sendNow(PendingEstimate meal) async {
    Future<void> attempt() async {
      final request = await _requestOf(meal);
      if (!ref.mounted) return;
      final result = switch (request) {
        Ok(value: final request) =>
          await ref.read(foodEstimatorProvider).estimate(request),
        Err(:final failure) => Err<FoodEstimate>(failure),
      };
      if (!ref.mounted) return;
      switch (result) {
        case Ok(value: final estimate):
          final ready = await ref
              .read(pendingEstimateRepositoryProvider)
              .markReady(meal.id, estimate);
          if (!ref.mounted) return;
          switch (ready) {
            case Ok(value: final readyMeal):
              _finished(
                meal,
                estimate.notFood || estimate.items.isEmpty
                    ? FoodEstimateResult.nothingFound
                    : FoodEstimateResult.ready,
              );
              // Back: the photo has done its job.
              await _deletePhoto(meal);
              await _announce(readyMeal);
            case Err(:final failure):
              // Back, but this iPhone couldn't keep it: the row says so,
              // with Try again (the same request, counted once).
              _finished(meal, FoodEstimateResult.notSaved);
              _failures[meal.id] = FoodEstimateServerFailure(
                message: FoodLogCopy.couldntKeepEstimate,
                cause: failure is PendingEstimateStorageFailure
                    ? failure
                    : PendingEstimateStorageFailure(
                        failure.message,
                        cause: failure,
                      ),
              );
          }
        case Err(:final failure):
          final typed = failure is FoodEstimateFailure
              ? failure
              : FoodEstimateServerFailure(cause: failure);
          // An answer Try again can't change: the photo goes now.
          if (typed is FoodEstimateBadRequestFailure ||
              typed is FoodEstimateRefusalFailure) {
            await _deletePhoto(meal);
          }
          final mayHaveBeenStopped =
              typed is FoodEstimateOfflineFailure ||
              typed is FoodEstimateServerFailure;
          if (ref.read(foodAppOnScreenProvider)() || !mayHaveBeenStopped) {
            _failures[meal.id] = typed;
            _finished(meal, _resultOf(typed));
          }
      }
    }

    final work = ref.read(foodBackgroundWorkProvider);
    await (work == null ? attempt() : work.run('Food estimate', attempt));
    if (!ref.mounted) return;
    // Done: its row stops showing it in flight.
    _sending.removeWhere((key, _) => key == meal.id);
    await _refresh();
  }

  static bool _isPhoto(PendingEstimate meal) =>
      meal.kind == FoodEstimateKind.photo;

  /// Records how [meal]'s estimate ended, as its row on Today says it.
  void _finished(PendingEstimate meal, FoodEstimateResult result) => ref
      .read(analyticsProvider)
      .record(
        AnalyticsEvent.foodEstimateFinished(
          photo: _isPhoto(meal),
          result: result,
        ),
      );

  static FoodEstimateResult _resultOf(FoodEstimateFailure failure) =>
      switch (failure) {
        FoodEstimateConsentNotGivenFailure() => FoodEstimateResult.noConsent,
        FoodEstimateTurnedOffFailure() => FoodEstimateResult.turnedOff,
        FoodEstimateDeviceNotVerifiedFailure() =>
          FoodEstimateResult.deviceNotVerified,
        FoodEstimateNotSubscribedFailure() => FoodEstimateResult.notSubscribed,
        FoodEstimateDeviceLimitFailure() => FoodEstimateResult.deviceLimit,
        FoodEstimateOfflineFailure() => FoodEstimateResult.offline,
        FoodEstimateRateLimitedFailure() => FoodEstimateResult.dailyLimit,
        FoodEstimateRefusalFailure() => FoodEstimateResult.refused,
        FoodEstimateBadRequestFailure(cause: FoodPhotoGoneFailure()) =>
          FoodEstimateResult.photoGone,
        FoodEstimateBadRequestFailure() => FoodEstimateResult.badRequest,
        FoodEstimateServerFailure() => FoodEstimateResult.server,
      };

  /// The request for [meal]: its words, or its photo from the store.
  Future<Result<FoodEstimateRequest>> _requestOf(PendingEstimate meal) async {
    Uint8List? jpeg;
    if (meal.kind == FoodEstimateKind.photo) {
      final photos = ref.read(foodPhotoStoreProvider);
      final read = photos == null
          ? const Ok<Uint8List?>(null)
          : await photos.read(meal.id);
      switch (read) {
        case Ok(value: final bytes?):
          jpeg = bytes;
        case Ok(value: null):
          return const Err(
            FoodEstimateBadRequestFailure(
              message: 'The photo isn’t on this iPhone any more.',
              cause: FoodPhotoGoneFailure(),
            ),
          );
        case Err(:final failure):
          return Err(FoodEstimateServerFailure(cause: failure));
      }
    }
    return switch (meal.estimateRequest(jpeg: jpeg)) {
      Ok(:final value) => Ok(value),
      Err(:final failure) => Err(
        FoodEstimateBadRequestFailure(message: failure.message, cause: failure),
      ),
    };
  }

  /// Deletes [meal]'s photo, if it has one. A failure is left to the
  /// sweep at the next launch or resume.
  Future<void> _deletePhoto(PendingEstimate meal) async {
    if (meal.kind != FoodEstimateKind.photo) return;
    await ref.read(foodPhotoStoreProvider)?.delete(meal.id);
  }

  /// Says the estimate for [meal] is back: the banner on screen, the
  /// notification off it. Nothing for one with nothing to log.
  Future<void> _announce(PendingEstimate meal) async {
    final estimate = meal.estimate;
    if (estimate == null || estimate.notFood || estimate.items.isEmpty) return;
    if (ref.read(foodAppOnScreenProvider)()) {
      ref.read(readyEstimateBannerProvider.notifier).showReadyEstimate(meal.id);
      return;
    }
    // Refused when notifications are off: the row still says it's ready.
    await ref
        .read(foodEstimateNotificationsProvider)
        ?.notifyReady(
          meal.id,
          title: FoodLogCopy.readyTitle(meal.createdAt),
          body: FoodLogCopy.readyNotificationBody(estimate),
        );
  }

  /// Drops what this run knows about the meal [id], its notification and
  /// its banner.
  Future<void> _forget(String id) async {
    _failures.remove(id);
    _spoken.remove(id);
    if (!ref.mounted) return;
    await ref.read(foodPhotoStoreProvider)?.delete(id);
    if (!ref.mounted) return;
    ref.read(readyEstimateBannerProvider.notifier).clearFor(id);
    await ref.read(foodEstimateNotificationsProvider)?.withdraw(id);
  }

  PendingMeal? _find(String id) {
    for (final meal in state.value ?? const <PendingMeal>[]) {
      if (meal.id == id) return meal;
    }
    return null;
  }

  /// Reads the store again and shows it. Returns the meals, or `null` when
  /// the read failed (the rows on screen stay; a first read shows the
  /// failure).
  Future<List<PendingEstimate>?> _refresh() async {
    final result = await ref.read(pendingEstimateRepositoryProvider).pending();
    if (!ref.mounted) return null;
    switch (result) {
      case Ok(:final value):
        final live = {for (final meal in value) meal.id};
        // Gone since the last read (expired, or another screen moved it):
        // its notification and banner go too.
        for (final row in state.value ?? const <PendingMeal>[]) {
          if (!live.contains(row.id)) {
            ref.read(readyEstimateBannerProvider.notifier).clearFor(row.id);
            unawaited(ref.read(foodPhotoStoreProvider)?.delete(row.id));
            unawaited(
              ref.read(foodEstimateNotificationsProvider)?.withdraw(row.id),
            );
          }
        }
        _failures.removeWhere((id, _) => !live.contains(id));
        _spoken.removeWhere((id) => !live.contains(id));
        _leaving.removeWhere((id, _) => !live.contains(id));
        state = AsyncData(_view(value));
        return value;
      case Err(:final failure):
        if (!state.hasValue) state = AsyncError(failure, StackTrace.current);
        return null;
    }
  }

  /// Shows the rows again with what's in flight now, without a read.
  void _show() {
    if (state.value case final rows?) {
      state = AsyncData(_view([for (final row in rows) row.meal]));
    }
  }

  List<PendingMeal> _view(List<PendingEstimate> meals) => [
    for (final meal in meals)
      if (!_leaving.containsKey(meal.id))
        PendingMeal(
          meal: meal,
          failure: _failures[meal.id],
          sending: _sending.containsKey(meal.id),
        ),
  ];
}

/// The meal whose estimate came back while Steady was on screen, for the
/// in-app banner (#231), or `null` for no banner. Set by [PendingMeals];
/// cleared by the banner's close, by Review, or when the meal leaves.
///
/// `keepAlive`: the banner sits over every screen.
@Riverpod(keepAlive: true)
class ReadyEstimateBanner extends _$ReadyEstimateBanner {
  @override
  String? build() => null;

  /// Shows the banner for the meal [mealId].
  // A method, not a setter: it's what the estimate's arrival does.
  // ignore: use_setters_to_change_properties
  void showReadyEstimate(String mealId) => state = mealId;

  /// Hides the banner.
  void dismissReadyEstimate() => state = null;

  /// Hides the banner if it's for the meal [mealId].
  void clearFor(String mealId) {
    if (state == mealId) state = null;
  }
}
