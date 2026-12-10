import 'package:flutter_test/flutter_test.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_presentation/food_log_presentation.dart';

void main() {
  // Local times, so the label is what the person's clock says.
  final sixPm = DateTime(2026, 12, 8, 18);

  FoodEstimateRateLimitedFailure hit(
    FoodEstimateLimit limit, {
    DateTime? resetsAt,
  }) => FoodEstimateRateLimitedFailure(limit: limit, resetsAt: resetsAt);

  group('foodEstimateLimitReachedCopy: the decision record, word for word', () {
    test('photos: describing or adding by hand still works', () {
      expect(
        foodEstimateLimitReachedCopy(
          hit(FoodEstimateLimit.photos, resetsAt: sixPm),
        ),
        "You've used today's 5 photo estimates. You can snap a photo again "
        'after 6:00 PM. Describing it or adding by hand still works.',
      );
    });

    test('described: snapping a photo or adding by hand still works', () {
      expect(
        foodEstimateLimitReachedCopy(
          hit(FoodEstimateLimit.described, resetsAt: sixPm),
        ),
        "You've used today's 15 described meals. You can describe one again "
        'after 6:00 PM. Snapping a photo or adding by hand still works.',
      );
    });

    test('both used up: only adding by hand is named', () {
      expect(
        foodEstimateLimitReachedCopy(
          hit(FoodEstimateLimit.photos, resetsAt: sixPm),
          otherLimitReached: true,
        ),
        "You've used today's 5 photo estimates. You can snap a photo again "
        'after 6:00 PM. Adding by hand still works.',
      );
      expect(
        foodEstimateLimitReachedCopy(
          hit(FoodEstimateLimit.described, resetsAt: sixPm),
          otherLimitReached: true,
        ),
        "You've used today's 15 described meals. You can describe one again "
        'after 6:00 PM. Adding by hand still works.',
      );
    });

    test('the counts follow the domain constants', () {
      expect(
        foodEstimateLimitReachedCopy(hit(FoodEstimateLimit.photos)),
        contains('$foodPhotoDailyLimit photo estimates'),
      );
      expect(
        foodEstimateLimitReachedCopy(hit(FoodEstimateLimit.described)),
        contains('$foodDescribedDailyLimit described meals'),
      );
    });

    test('the overall limit names no kind, and leaves adding by hand', () {
      expect(
        foodEstimateLimitReachedCopy(
          hit(FoodEstimateLimit.overall, resetsAt: sixPm),
        ),
        "Estimates have reached today's limit. You can try again after "
        '6:00 PM. Adding by hand still works.',
      );
    });

    test('no reset time from the proxy: "later"', () {
      expect(
        foodEstimateLimitReachedCopy(hit(FoodEstimateLimit.photos)),
        "You've used today's 5 photo estimates. You can snap a photo again "
        'later. Describing it or adding by hand still works.',
      );
    });

    test('never a number eaten, a target or "remaining"', () {
      for (final limit in FoodEstimateLimit.values) {
        for (final other in [false, true]) {
          final copy = foodEstimateLimitReachedCopy(
            hit(limit, resetsAt: sixPm),
            otherLimitReached: other,
          ).toLowerCase();
          for (final banned in ['remaining', 'left', 'target', 'calorie']) {
            expect(copy, isNot(contains(banned)), reason: '$limit: $banned');
          }
        }
      }
    });
  });

  group('foodEstimateResetLabel: local time', () {
    test('formats the hour and minute on a 12-hour clock', () {
      expect(foodEstimateResetLabel(null), 'later');
      expect(
        foodEstimateResetLabel(DateTime(2026, 12, 8, 18)),
        'after 6:00 PM',
      );
      expect(
        foodEstimateResetLabel(DateTime(2026, 12, 8, 9, 5)),
        'after 9:05 AM',
      );
      expect(foodEstimateResetLabel(DateTime(2026, 12, 9)), 'after 12:00 AM');
      expect(
        foodEstimateResetLabel(DateTime(2026, 12, 8, 12, 30)),
        'after 12:30 PM',
      );
    });

    test("the proxy's UTC reset shows in the phone's time zone", () {
      // Midnight UTC, the proxy's reset.
      final reset = DateTime.utc(2026, 12, 9);
      final local = reset.toLocal();
      final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
      // Minutes too: a half-hour zone (India) resets at :30.
      final minute = local.minute.toString().padLeft(2, '0');
      expect(
        foodEstimateResetLabel(reset),
        'after $hour:$minute ${local.hour < 12 ? 'AM' : 'PM'}',
      );
      // Under the gate's TZ=America/Chicago, that's 6:00 PM the day before.
      if (local.timeZoneOffset == const Duration(hours: -6)) {
        expect(foodEstimateResetLabel(reset), 'after 6:00 PM');
      }
    });
  });
}
