import 'dart:typed_data';

import 'package:failures/failures.dart';
import 'package:food_log_domain/src/food_estimate.dart';
import 'package:food_log_domain/src/food_estimate_request.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'pending_estimate.freezed.dart';

/// How long a meal waits for its estimate and its review before it's
/// dropped (docs/technical_decisions.md, "Steady is the food log", item
/// 11): 24 hours from when it was taken or described. Its photo goes then
/// too (#231).
const Duration pendingEstimateLifetime = Duration(hours: 24);

/// Where a meal waiting in Today's food is.
///
/// ```text
/// estimating ──► ready ──► reviewed
///      │           │
///      └───────────┴─────► discarded
/// ```
///
/// Only [estimating] and [ready] meals are kept: a meal leaves the store
/// when it's [reviewed], [discarded] or [pendingEstimateLifetime] old.
enum PendingEstimateState {
  /// Sent, or waiting to be sent again, for an estimate. The row shows the
  /// progress bar over a skeleton.
  estimating,

  /// The estimate is back ([PendingEstimate.estimate]) and waits for the
  /// review tap. Counts nowhere until reviewed.
  ready,

  /// The person checked it on the review screen and Log it saved it to
  /// Apple Health. Terminal.
  reviewed,

  /// The person cancelled it or threw the estimate away. Terminal.
  discarded;

  /// Whether a meal in this state may move to [next].
  bool canMoveTo(PendingEstimateState next) => switch ((this, next)) {
    (estimating, ready) => true,
    (ready, reviewed) => true,
    (estimating || ready, discarded) => true,
    _ => false,
  };

  /// Whether this state ends the meal's wait (it then leaves the store).
  bool get isTerminal => this == reviewed || this == discarded;
}

/// A meal logged by photo or description whose estimate runs in the
/// background (#231): saved at once, on this iPhone only, so the person
/// doesn't wait for the estimate. It holds what's needed to send it again
/// (the kind, the text and the locale; a photo waits in the app's caches
/// directory under [id], #231) and the estimate once it's back.
///
/// Device-only (`pending_estimates.json`, CLAUDE.md §7), never CloudKit.
/// Never counted anywhere: Today's totals, the cairn and the coach count
/// only what's in Apple Health.
@freezed
abstract class PendingEstimate with _$PendingEstimate {
  /// Creates a pending meal.
  const factory PendingEstimate({
    /// Unique, made by the store: a random UUID. Also names the photo
    /// waiting in caches, and is the estimate's `requestId`
    /// ([estimateRequest]), so every retry of it is one estimate to the
    /// proxy.
    required String id,

    /// When the meal was taken or described, in UTC (stores keep it so;
    /// show it with `toLocal()`): the row's time, and the start of its
    /// [pendingEstimateLifetime].
    required DateTime createdAt,

    /// A photo or a description: which limit it counts against.
    required FoodEstimateKind kind,

    /// The phone's locale when it was logged, for sending it again.
    required String locale,

    /// Where it is.
    required PendingEstimateState state,

    /// The text the person typed or said (with a photo, the optional line),
    /// or `null`.
    String? text,

    /// The estimate, once [state] is `ready` or later.
    FoodEstimate? estimate,
  }) = _PendingEstimate;

  const PendingEstimate._();

  /// When it's dropped: [createdAt] plus [pendingEstimateLifetime].
  DateTime get expiresAt => createdAt.add(pendingEstimateLifetime);

  /// Whether it's dropped as of [now].
  bool isExpiredAt(DateTime now) => !now.isBefore(expiresAt);

  /// The request that estimates this meal, with [id] as its `requestId`:
  /// the same on every retry, after a relaunch too, so the proxy counts it
  /// once against the day's limit however often it's sent.
  ///
  /// A photo meal needs its [jpeg] (waiting in caches under [id], #231);
  /// a described one needs its [text]. `ValidationFailure` without them.
  /// The request still goes through `validateFoodEstimateRequest` when it's
  /// sent.
  Result<FoodEstimateRequest> estimateRequest({Uint8List? jpeg}) =>
      switch (kind) {
        FoodEstimateKind.described => switch (text) {
          final text? => Ok(
            FoodEstimateRequest.described(
              requestId: id,
              text: text,
              locale: locale,
            ),
          ),
          null => const Err(
            ValidationFailure('A described meal needs its text'),
          ),
        },
        FoodEstimateKind.photo => switch (jpeg) {
          final jpeg? => Ok(
            FoodEstimateRequest.photo(
              requestId: id,
              jpeg: jpeg,
              locale: locale,
              text: text,
            ),
          ),
          null => const Err(ValidationFailure('A photo meal needs its photo')),
        },
      };
}
