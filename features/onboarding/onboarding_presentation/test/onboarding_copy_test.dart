import 'package:flutter_test/flutter_test.dart';
import 'package:onboarding_domain/onboarding_domain.dart';
import 'package:onboarding_presentation/onboarding_presentation.dart';

/// Every string onboarding shows.
List<String> _everyString() => [
  OnboardingCopy.notNow,
  OnboardingCopy.continueLabel,
  OnboardingCopy.skip,
  OnboardingCopy.saveFailed,
  OnboardingCopy.readFailed,
  OnboardingCopy.tryAgain,
  OnboardingCopy.firstStoneTitle,
  OnboardingCopy.firstStoneReason,
  OnboardingCopy.firstStoneHint,
  OnboardingCopy.firstStonePlaced,
  OnboardingCopy.stoneToPlace,
  OnboardingCopy.stonePlaced,
  OnboardingCopy.trackingTitle,
  OnboardingCopy.trackingReason,
  for (final t in FoodTracking.values) OnboardingCopy.tracking(t),
  OnboardingCopy.sourceTitle,
  OnboardingCopy.sourceReason,
  for (final s in OnboardingSource.values) s.label,
  OnboardingCopy.healthTitle,
  OnboardingCopy.healthReason,
  OnboardingCopy.healthPreviewCaption,
  OnboardingCopy.healthConnect,
  for (final (name, line) in OnboardingCopy.healthSampleRows) ...[name, line],
  OnboardingCopy.fromHealthHeading,
  OnboardingCopy.somethingElseHeading,
  OnboardingCopy.recordedWorkouts(14, 3),
  OnboardingCopy.recordedWorkouts(1, null),
  OnboardingCopy.timesPerWeek(null),
  OnboardingCopy.timesPerWeek(3),
  OnboardingCopy.fewerTimes('Tennis'),
  OnboardingCopy.moreTimes('Tennis'),
  OnboardingCopy.timesPerWeekLabel('Tennis', null),
  OnboardingCopy.timesPerWeekLabel('Tennis', 3),
  OnboardingCopy.planFull,
  OnboardingCopy.remindersHeading,
  OnboardingCopy.reminderMorning,
  OnboardingCopy.reminderMorningDetail,
  OnboardingCopy.reminderEvening,
  OnboardingCopy.reminderEveningDetail,
  OnboardingCopy.remindersNotAllowed,
  OnboardingCopy.aboutMeActivitiesFromPlan,
  OnboardingCopy.weekTitle,
  OnboardingCopy.weekReason,
  OnboardingCopy.weekFrequencyReason,
  OnboardingCopy.activitiesHeading,
  OnboardingCopy.weekendsHeading,
  for (final a in OnboardingActivity.values) OnboardingCopy.activity(a),
  for (final w in WeekendShape.values) OnboardingCopy.weekends(w),
  OnboardingCopy.hardPartsTitle,
  OnboardingCopy.hardPartsReason,
  for (final h in HardPart.values) OnboardingCopy.hardPart(h),
  OnboardingCopy.voiceTitle,
  OnboardingCopy.voiceReason,
  for (final v in CoachVoice.values) ...[
    OnboardingCopy.voice(v),
    OnboardingCopy.voiceDetail(v),
    OnboardingCopy.sampleReply(v),
  ],
  OnboardingCopy.sampleSituation,
  OnboardingCopy.meetCoachTitle,
  OnboardingCopy.meetCoachReason,
  OnboardingCopy.meetCoachIntro,
  OnboardingCopy.noteLabel,
  OnboardingCopy.notePlaceholder,
  OnboardingCopy.turnOnCoach,
  OnboardingCopy.promiseTitle,
  OnboardingCopy.promiseReason,
  OnboardingCopy.promiseOwn,
  OnboardingCopy.promisePlaceholder,
  OnboardingCopy.promiseContinue,
  OnboardingCopy.eveningReminder,
  OnboardingCopy.eveningReminderDetail,
  OnboardingCopy.eveningReminderTomorrow,
  OnboardingCopy.eveningReminderTime,
  OnboardingCopy.firstWeekTitle,
  OnboardingCopy.firstWeekReason,
  OnboardingCopy.firstWeekContinue,
  OnboardingCopy.cairnTitle,
  OnboardingCopy.cairnNext,
  OnboardingCopy.cairnToday,
  OnboardingCopy.checkInTitle,
  OnboardingCopy.checkInReason,
  OnboardingCopy.checkInSaved,
  OnboardingCopy.checkInSaveFailed,
  OnboardingCopy.cairnSkipped,
  OnboardingCopy.goToToday,
  OnboardingCopy.aboutMeTitle,
  OnboardingCopy.aboutMeRowDetail,
  OnboardingCopy.aboutMeIntro,
  OnboardingCopy.aboutMeSaveFailed,
  OnboardingCopy.aboutMeTrackingHeading,
  OnboardingCopy.aboutMeWeekHeading,
  OnboardingCopy.aboutMeHardPartsHeading,
  OnboardingCopy.aboutMeVoiceHeading,
  OnboardingCopy.aboutMeNoteHeading,
  OnboardingCopy.aboutMeNotSentYet,
];

void main() {
  test('no streaks, and the coach is never "Plus" or an upgrade', () {
    final banned = RegExp(
      'streak|in a row|plus|upgrade|premium',
      caseSensitive: false,
    );
    for (final text in _everyString()) {
      expect(text, isNot(matches(banned)), reason: text);
    }
  });

  test('the workout plan never says behind, or asks for days', () {
    final banned = RegExp(
      'behind|catch up|overdue|which days|what days|every day|failed',
      caseSensitive: false,
    );
    for (final text in _everyString()) {
      expect(text, isNot(matches(banned)), reason: text);
    }
  });

  // Until #173 he isn't sent any of About me.
  test('nothing says Charles already uses the answers', () {
    final banned = RegExp('Charles plans|used by Charles');
    for (final text in _everyString()) {
      expect(text, isNot(matches(banned)), reason: text);
    }
    expect(OnboardingCopy.voiceReason, contains('can’t use it yet'));
    expect(OnboardingCopy.aboutMeNotSentYet, contains('can’t use this yet'));
  });

  test('no body or goal questions', () {
    final banned = RegExp(
      'how much do you weigh|your weight|goal weight|height|how old|'
      r'your age|birthday|\bsex\b|gender|daily calorie',
      caseSensitive: false,
    );
    for (final text in _everyString()) {
      expect(text, isNot(matches(banned)), reason: text);
    }
  });

  test('every voice answers the skipped Saturday without shame, '
      'Direct included', () {
    final shame = RegExp(
      'should have|shouldn’t|disappoint|lazy|fail|excuse|no excuses|'
      r'again\?|bad|wrong|guilt|you need to|you have to|must',
      caseSensitive: false,
    );
    for (final voice in CoachVoice.values) {
      final reply = OnboardingCopy.sampleReply(voice);
      expect(reply, isNot(matches(shame)), reason: '$voice: $reply');
      // Each offers one small next step, as a question or an invitation.
      expect(reply, matches(RegExp('Saturday')));
    }
    // Three different voices, not one text.
    expect(
      CoachVoice.values.map(OnboardingCopy.sampleReply).toSet(),
      hasLength(CoachVoice.values.length),
    );
  });

  test("screen 3's codes are pinned, in order", () {
    expect(OnboardingSource.values.map((s) => s.code), [
      'friend',
      'instagram',
      'reddit',
      'appStore',
      'tiktok',
      'founder',
      'other',
    ]);
  });

  test("Health copy makes Steady's claim, not one about Apple Health", () {
    for (final text in _everyString()) {
      if (!text.contains('iCloud')) continue;
      // Apple Health can sync through iCloud itself; what Steady can
      // promise is that its own iCloud sync never holds Health values.
      expect(text, contains('Steady’s iCloud'), reason: text);
      expect(text, isNot(contains('never stored in iCloud')), reason: text);
      expect(text, isNot(contains('stay on this iPhone')), reason: text);
    }
    expect(OnboardingCopy.healthReason, contains('reads them live'));
  });
}
