import 'dart:typed_data';

import 'package:failures/failures.dart';
import 'package:food_log_domain/src/pending_estimate.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'food_estimate_request.freezed.dart';

/// The most characters a meal's text may have, counted as Unicode code
/// points (Dart runes), with or without a photo. The proxy's own limit
/// (`FOOD_TEXT_MAX_CHARS` in steady-backend); change both together.
const int foodEstimateMaxTextChars = 1000;

/// The most bytes a photo may have: the shrunk JPEG the caller sends
/// (shrinking is #230). The proxy's own limit (`PHOTO_MAX_BYTES`).
const int foodEstimateMaxPhotoBytes = 2 * 1024 * 1024;

/// How many photo estimates a subscription gets a day: the paywall's "up
/// to 5 photos". The proxy enforces it (`FOOD_PHOTO_DAILY_LIMIT`); change
/// both together.
const int foodPhotoDailyLimit = 5;

/// How many described estimates (typed or spoken) a subscription gets a
/// day: the paywall's "and 15 descriptions". The proxy enforces it
/// (`FOOD_DESCRIBED_DAILY_LIMIT`); change both together.
const int foodDescribedDailyLimit = 15;

/// Whether [id] can be an estimate's `requestId`: a UUID in its 8-4-4-4-12
/// hex form, with an RFC 9562 version (1–8) and variant (`8`, `9`, `a`, `b`),
/// either case. The proxy's own rule (zod's `uuid`; it also takes the nil
/// and max UUIDs, which no meal is given). `PendingEstimateRepository` makes
/// them (a random version 4 UUID).
bool isFoodEstimateRequestId(String id) => _requestIdPattern.hasMatch(id);

final RegExp _requestIdPattern = RegExp(
  '^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[1-8][0-9a-fA-F]{3}-[89abAB][0-9a-fA-F]{3}-'
  r'[0-9a-fA-F]{12}$',
);

/// Which kind of estimate a request is. The two are counted separately
/// against the day's limits ([foodPhotoDailyLimit],
/// [foodDescribedDailyLimit]).
enum FoodEstimateKind {
  /// A photo, with or without a line of text. A photo with text counts as
  /// a photo.
  photo,

  /// Words only, typed or spoken (the proxy sees text either way).
  described,
}

/// One meal to estimate: words ([FoodEstimateRequest.described]) or a photo
/// plus optional words ([FoodEstimateRequest.photo]), the locale the amounts
/// should come back in, and the estimate's `requestId`.
///
/// **The `requestId` is the meal's [PendingEstimate.id]**, the same on every
/// retry of it, after a relaunch too: the proxy answers a retry it already
/// counted without counting it again, even once the day's limit is used up
/// (its README, "Retries: the `requestId`"). Build a meal's request with
/// [PendingEstimate.estimateRequest] so it always is.
///
/// Nothing else is ever sent for an estimate: no Apple Health data, no
/// check-ins, no About me (docs/technical_decisions.md, "Steady is the
/// food log", item 6). [validateFoodEstimateRequest] checks the proxy's
/// limits before anything is sent.
@freezed
sealed class FoodEstimateRequest with _$FoodEstimateRequest {
  /// A meal described in words. [text] must not be blank, and has at most
  /// [foodEstimateMaxTextChars] code points.
  const factory FoodEstimateRequest.described({
    /// The meal's [PendingEstimate.id], a UUID ([isFoodEstimateRequestId]):
    /// the same on every retry.
    required String requestId,

    /// What the person typed or said.
    required String text,

    /// The phone's locale, as a BCP 47 tag (`en-US`; Dart's `en_US` works
    /// too), so amounts come back in the units people there use.
    required String locale,
  }) = DescribedFoodEstimateRequest;

  /// A photo of a meal, already shrunk and re-encoded as JPEG by the
  /// caller (#230: at most about 1.15 megapixels, EXIF dropped), plus an
  /// optional line of text ("I ate half").
  const factory FoodEstimateRequest.photo({
    /// The meal's [PendingEstimate.id], as for a described meal.
    required String requestId,

    /// The JPEG's bytes, at most [foodEstimateMaxPhotoBytes].
    required Uint8List jpeg,

    /// The phone's locale, as for a described meal.
    required String locale,

    /// An optional line of text, at most [foodEstimateMaxTextChars] code
    /// points.
    String? text,
  }) = PhotoFoodEstimateRequest;

  const FoodEstimateRequest._();

  /// Which limit this request counts against.
  FoodEstimateKind get kind => switch (this) {
    DescribedFoodEstimateRequest() => FoodEstimateKind.described,
    PhotoFoodEstimateRequest() => FoodEstimateKind.photo,
  };
}

/// Why [request] can't be sent, or `null` when it can. The proxy's own
/// rules (its README, "POST /api/food/estimate"), checked before anything
/// is sent:
///
/// - text at most [foodEstimateMaxTextChars] code points, counted before
///   trimming (as the proxy counts it), and not blank for a described meal;
/// - a photo that isn't empty, starts like a JPEG (`FF D8 FF`) and has at
///   most [foodEstimateMaxPhotoBytes] bytes;
/// - a locale that isn't blank (`food_log_data` checks its shape);
/// - a `requestId` that's a UUID ([isFoodEstimateRequestId]).
ValidationFailure? validateFoodEstimateRequest(FoodEstimateRequest request) {
  if (request.locale.trim().isEmpty) {
    return const ValidationFailure('An estimate needs the phone’s locale');
  }
  if (!isFoodEstimateRequestId(request.requestId)) {
    return const ValidationFailure('An estimate’s request id must be a UUID');
  }
  final text = switch (request) {
    DescribedFoodEstimateRequest(:final text) => text,
    PhotoFoodEstimateRequest(:final text) => text,
  };
  if (text != null && text.runes.length > foodEstimateMaxTextChars) {
    return const ValidationFailure(
      'A meal’s text is at most $foodEstimateMaxTextChars characters',
    );
  }
  switch (request) {
    case DescribedFoodEstimateRequest(:final text) when text.trim().isEmpty:
      return const ValidationFailure('Describe the meal to estimate it');
    case PhotoFoodEstimateRequest(:final jpeg):
      if (jpeg.length < 3 ||
          jpeg[0] != 0xFF ||
          jpeg[1] != 0xD8 ||
          jpeg[2] != 0xFF) {
        return const ValidationFailure('The photo must be a JPEG');
      }
      if (jpeg.length > foodEstimateMaxPhotoBytes) {
        return const ValidationFailure('The photo is too large to send');
      }
    case DescribedFoodEstimateRequest():
      break;
  }
  return null;
}
