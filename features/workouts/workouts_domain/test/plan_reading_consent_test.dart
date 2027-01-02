import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:workouts_domain/workouts_domain.dart';

/// Each fact the plan-reading consent has to state, so a wording edit can't
/// drop one, and that `docs/PRIVACY.md` states the same ones.
void main() {
  group('PlanReadingConsent', () {
    test('is version 1', () {
      expect(PlanReadingConsent.currentVersion, 1);
    });

    test('says what is sent, and through whom to whom', () {
      expect(
        PlanReadingConsent.sent,
        allOf(
          contains('The words in your plan'),
          contains("Steady's server, which keeps no copy"),
          contains('Anthropic'),
          contains('language and region'),
        ),
      );
      expect(
        PlanReadingConsent.serverChecks,
        allOf(
          contains('your subscription'),
          contains('Neither check goes to Anthropic'),
        ),
      );
    });

    test('never promises that a name in the plan stays behind', () {
      expect(
        PlanReadingConsent.sent,
        contains('a name or an injury in your plan goes too'),
      );
      expect(
        PlanReadingConsent.onPhone,
        contains("Steady doesn't add your name"),
      );
    });

    test('says what stays on the iPhone', () {
      expect(
        PlanReadingConsent.onPhone,
        allOf(
          contains('Photos, PDFs and recordings'),
          contains("on your iPhone and aren't sent"),
          contains('Apple Health data'),
          contains('your check-ins'),
          contains('what you lift'),
        ),
      );
    });

    test(
      'says Steady is not a trainer or a doctor, and who is responsible',
      () {
        expect(
          PlanReadingConsent.notATrainerTitle,
          "Steady isn't a trainer or a doctor",
        );
        expect(
          PlanReadingConsent.notATrainer,
          allOf(
            contains("can't tell whether the plan is right for you"),
            contains('Stop if something hurts'),
            contains('ask a doctor'),
          ),
        );
        expect(
          PlanReadingConsent.acknowledgement,
          contains("I'm responsible for how I train"),
        );
      },
    );

    test("states PRIVACY.md's facts, Anthropic's retention in full", () {
      final policy = File('../../../docs/PRIVACY.md')
          .readAsStringSync()
          .replaceAll(RegExp(r'\s+'), ' ');
      final start = policy.indexOf('## Reading a workout plan');
      expect(start, isNot(-1));
      final section = policy.substring(start, policy.indexOf(' ## ', start));

      const longer =
          'It may keep them longer only if its automated safety systems flag '
          'them (up to two years) or the law requires it';
      const terms = [
        'within 30 days and',
        'use them to train its models',
        longer,
      ];
      for (final term in terms) {
        expect(PlanReadingConsent.retention, contains(term));
        expect(section, contains(term));
      }
      for (final fact in [
        'language and region',
        'as written',
        'keeps no copy',
        "aren't sent",
      ]) {
        expect(section, contains(fact));
      }
    });
  });
}
