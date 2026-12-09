import 'package:flutter_test/flutter_test.dart';
import 'package:food_log_domain/food_log_domain.dart';

void main() {
  group('FoodEstimateConsent', () {
    test('version 1, which already covers photos', () {
      expect(FoodEstimateConsent.currentVersion, 1);
      expect(FoodEstimateConsent.intro, contains('the photo you take'));
      expect(FoodEstimateConsent.intro, contains('the words you type or say'));
    });

    test('says what is never sent', () {
      expect(
        FoodEstimateConsent.intro,
        endsWith(
          'Nothing else is sent: no Apple Health data, no check-ins, no '
          'About me.',
        ),
      );
      expect(
        FoodEstimateConsent.byHand,
        'Adding by hand never sends anything.',
      );
    });

    test("Anthropic's retention, in full, as in PRIVACY.md", () {
      expect(
        FoodEstimateConsent.retention,
        contains(
          "deletes it within 30 days and doesn't use it to train its models",
        ),
      );
      expect(
        FoodEstimateConsent.retention,
        contains(
          'longer only if its automated safety systems flag it (up to two '
          'years) or the law requires it',
        ),
      );
    });

    test('never calls the subscription "Plus" or an "upgrade"', () {
      final copy = [
        FoodEstimateConsent.title,
        FoodEstimateConsent.intro,
        ...FoodEstimateConsent.staysOnPhone,
        FoodEstimateConsent.retention,
        FoodEstimateConsent.closing,
        FoodEstimateConsent.byHand,
        FoodEstimateConsent.settingsLine,
      ].join(' ').toLowerCase();
      expect(copy, isNot(contains('plus')));
      expect(copy, isNot(contains('upgrade')));
    });
  });
}
