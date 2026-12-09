import 'package:food_log_domain/food_log_domain.dart';

/// What a food screen says when an estimate hits one of the day's limits
/// ([FoodEstimateRateLimitedFailure]): which limit, when it resets in the
/// person's local time, and whatever still works. Word for word from
/// docs/technical_decisions.md, "Voice food logging writes to Apple Health,
/// and is paid", item 6:
///
/// - photos: "You've used today's 5 photo estimates. You can snap a photo
///   again after 6:00 PM. Describing it or adding by hand still works."
/// - described: "You've used today's 15 described meals. You can describe
///   one again after 6:00 PM. Snapping a photo or adding by hand still
///   works."
///
/// [otherLimitReached] is whether the *other* kind's limit is used up today
/// too (the screen knows from an earlier answer): then only adding by hand
/// is named ("Adding by hand still works."). The time is "after 6:00 PM",
/// or "later" when the proxy didn't say when it resets
/// ([foodEstimateResetLabel]).
///
/// [FoodEstimateLimit.overall] (the service's own limit, which only a debug
/// build reaches, or a proxy that didn't say which) has no line in the
/// decision; it names no kind and leaves adding by hand.
String foodEstimateLimitReachedCopy(
  FoodEstimateRateLimitedFailure failure, {
  bool otherLimitReached = false,
}) {
  final after = foodEstimateResetLabel(failure.resetsAt);
  const byHandOnly = 'Adding by hand still works.';
  return switch (failure.limit) {
    FoodEstimateLimit.photos =>
      "You've used today's $foodPhotoDailyLimit photo estimates. You can "
          'snap a photo again $after. '
          '${otherLimitReached ? byHandOnly : _describingStillWorks}',
    FoodEstimateLimit.described =>
      "You've used today's $foodDescribedDailyLimit described meals. You "
          'can describe one again $after. '
          '${otherLimitReached ? byHandOnly : _photoStillWorks}',
    FoodEstimateLimit.overall =>
      "Estimates have reached today's limit. You can try again $after. "
          '$byHandOnly',
  };
}

const _describingStillWorks = 'Describing it or adding by hand still works.';
const _photoStillWorks = 'Snapping a photo or adding by hand still works.';

/// When a limit resets, in the person's local time: "after 6:00 PM", or
/// "later" when the proxy didn't say. The same form as the coach's reset
/// line, so the two read alike.
String foodEstimateResetLabel(DateTime? resetsAt) {
  if (resetsAt == null) return 'later';
  final local = resetsAt.toLocal();
  final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
  final minute = local.minute.toString().padLeft(2, '0');
  return 'after $hour:$minute ${local.hour < 12 ? 'AM' : 'PM'}';
}
