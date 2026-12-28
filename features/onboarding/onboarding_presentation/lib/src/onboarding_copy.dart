import 'package:onboarding_domain/onboarding_domain.dart';

/// Onboarding's words, in one place (docs/design/onboarding.md, "The
/// flow"). The coach's voice is variant B's from the prototype.
///
/// No body or goal questions, no calorie targets and no streaks anywhere:
/// `test/onboarding_copy_test.dart` checks every string.
abstract final class OnboardingCopy {
  // Shared

  /// The quiet way out, in the corner of every question screen.
  static const notNow = 'Not now';

  /// Moves on once a screen is answered.
  static const continueLabel = 'Continue';

  /// Moves on without answering; the step still places a dimmer stone.
  static const skip = 'Skip';

  /// The back arrow's screen-reader label.
  static const back = 'Back';

  /// Shown when a save failed. The flow goes on regardless.
  static const saveFailed =
      'Couldn’t save that on this iPhone. You can change it later in '
      'Settings.';

  /// Shown when the stored answers couldn't be read.
  static const readFailed = 'Steady couldn’t open your answers on this iPhone.';

  /// Reads the stored answers again after [readFailed].
  static const tryAgain = 'Try again';

  // 1. Place your first stone

  /// Screen 1's title.
  static const firstStoneTitle = 'Place your first stone';

  /// Screen 1's line.
  static const firstStoneReason = 'Each stone is a day you checked in.';

  /// Screen 1's hint, before the stone is placed.
  static const firstStoneHint =
      'Tap the stone, or drag it onto the tortoise’s back.';

  /// Screen 1, once the stone is down.
  static const firstStonePlaced =
      'That’s your first stone. Each step here adds another.';

  /// The stone's screen-reader label before it's placed.
  static const stoneToPlace =
      'A stone, above a tortoise. Double-tap to place it on its back.';

  /// The stone's screen-reader label once it's placed.
  static const stonePlaced = 'Your first stone, on the tortoise’s back.';

  // 2. How you track food

  /// Screen 2's title.
  static const trackingTitle = 'How do you track what you eat?';

  /// Screen 2's reason line.
  static const trackingReason = 'This changes what Today shows.';

  /// Screen 2's rows.
  static String tracking(FoodTracking tracking) => switch (tracking) {
    FoodTracking.calAi => 'Cal AI',
    FoodTracking.otherHealthApp => 'Another app that writes to Apple Health',
    FoodTracking.justStarting => 'I’m just starting',
  };

  // 3. Where did you hear about Steady?

  /// Screen 3's title.
  static const sourceTitle = 'Where did you hear about Steady?';

  /// Screen 3's reason line.
  static const sourceReason = 'Optional. It’s sent without your name.';

  // 4. Apple Health

  /// Screen 4's title.
  static const healthTitle = 'Bring in Apple Health';

  /// Screen 4's reason line. The claim is Steady's own, not Apple Health's
  /// (which can sync through iCloud itself): Steady reads Health live and
  /// never saves its values, so they never reach Steady's iCloud sync
  /// (CLAUDE.md §7).
  static const healthReason =
      'See your steps, energy, calories eaten and workouts on Today. Steady '
      'reads them live and doesn’t keep the numbers.';

  /// The caption over the sample tiles.
  static const healthPreviewCaption = 'A sample of Today';

  /// The sample workouts card's rows: a name and its progress line.
  static const healthSampleRows = <(String, String)>[
    ('Tennis', '2 of 3'),
    ('Lift', '2 of 2'),
    ('Plyometrics', '1 of 2'),
  ];

  /// Screen 4's button: the app asks for Apple Health next.
  static const healthConnect = 'Connect Apple Health';

  // 5. Your week

  /// Screen 5's title.
  static const weekTitle = 'What does your week look like?';

  /// Screen 5's reason line where the activities and weekends are all it
  /// asks (no workout week on this device, and About me).
  static const weekReason = 'Saved on this iPhone.';

  /// Screen 5's reason line with the plan's times a week to set.
  static const weekFrequencyReason = 'How often do you want to do each one?';

  /// Screen 5's group of workout types Apple Health has recorded.
  static const fromHealthHeading = 'From your Apple Health';

  /// Screen 5's chips group when there are recorded types.
  static const somethingElseHeading = 'Something else';

  /// What a recorded type's row says about the last 90 days.
  static String recordedWorkouts(int count, int? perWeek) {
    final n = count == 1 ? '1 workout' : '$count workouts';
    return perWeek == null ? n : '$n, about $perWeek a week';
  }

  /// A row's number: times a week, or "—" when it isn't in the plan.
  static String timesPerWeek(int? times) => times == null ? '—' : '$times×';

  /// A row's stepper buttons, for screen readers.
  static String fewerTimes(String name) => 'Fewer times a week: $name';

  /// A row's stepper buttons, for screen readers.
  static String moreTimes(String name) => 'More times a week: $name';

  /// A row's number, for screen readers.
  static String timesPerWeekLabel(String name, int? times) =>
      times == null ? '$name, not in your plan' : '$name, $times times a week';

  /// Shown when five things are planned and another would make six.
  static const planFull = 'Five is the most a plan holds.';

  /// Screen 5's first group.
  static const activitiesHeading = 'What keeps you moving';

  /// Screen 5's second group.
  static const weekendsHeading = 'My weekends are';

  /// Screen 5's activity chips.
  static String activity(OnboardingActivity activity) => switch (activity) {
    OnboardingActivity.tennis => 'Tennis',
    OnboardingActivity.gym => 'Gym',
    OnboardingActivity.walks => 'Walks',
    OnboardingActivity.runs => 'Runs',
    OnboardingActivity.yoga => 'Yoga',
    OnboardingActivity.other => 'Other',
  };

  /// Screen 5's weekend rows.
  static String weekends(WeekendShape weekends) => switch (weekends) {
    WeekendShape.busier => 'Busier',
    WeekendShape.quieter => 'Quieter',
    WeekendShape.mixed => 'All over the place',
  };

  // 6. What gets in the way

  /// Screen 6's title.
  static const hardPartsTitle = 'What gets in the way of logging?';

  /// Screen 6's reason line. Says nothing about Charles: he isn't sent these
  /// answers until #173.
  static const hardPartsReason = 'Pick any. Saved on this iPhone.';

  /// Screen 6's rows.
  static String hardPart(HardPart part) => switch (part) {
    HardPart.eatingOut => 'Eating out',
    HardPart.lateNights => 'Late nights',
    HardPart.weekends => 'Weekends',
    HardPart.forgetting => 'Forgetting',
    HardPart.travel => 'Travel',
    HardPart.feelingJudged => 'Feeling judged',
  };

  // 7. Your coach's voice

  /// Screen 7's title.
  static const voiceTitle = 'How should Charles talk to you?';

  /// Screen 7's reason line. True until #173 sends the voice.
  static const voiceReason =
      'Pick one to hear it. Charles can’t use it yet, so Steady keeps your '
      'pick for when he can.';

  /// Screen 7's rows.
  static String voice(CoachVoice voice) => switch (voice) {
    CoachVoice.gentle => 'Gentle',
    CoachVoice.direct => 'Direct',
    CoachVoice.playful => 'Playful',
  };

  /// The line under each voice's row.
  static String voiceDetail(CoachVoice voice) => switch (voice) {
    CoachVoice.gentle => 'Warm and patient',
    CoachVoice.direct => 'Straight to the point, never harsh',
    CoachVoice.playful => 'Light, with a little fun',
  };

  /// What the person says in the sample exchange.
  static const sampleSituation = 'I skipped logging Saturday.';

  /// The coach's answer to [sampleSituation] in [voice], written in advance
  /// (no network). **A Direct coach still never shames:** every voice names
  /// the gap without blame and offers one small next step.
  static String sampleReply(CoachVoice voice) => switch (voice) {
    CoachVoice.gentle =>
      'Saturdays are often the hardest day to log, and one quiet day '
          'doesn’t undo the rest of your week. Want to pick one small thing '
          'that would make next Saturday easier?',
    CoachVoice.direct =>
      'One skipped Saturday is a gap, not a problem. What got in the way: '
          'plans, or just forgetting? Let’s pick one fix for next Saturday.',
    CoachVoice.playful =>
      'Saturday went off the map! Happens to the best of us, and weekends '
          'are sneaky. Want to try a ten-second log right after you get '
          'home?',
  };

  /// The sample exchange's labels, for screen readers.
  static const sampleYou = 'You';

  /// The coach's side of the sample exchange.
  static const sampleCoach = 'Charles';

  // 8. Meet the coach

  /// Screen 8's title.
  static const meetCoachTitle = 'Meet Charles, your AI coach';

  /// Screen 8's reason line.
  static const meetCoachReason =
      'A 5-minute check-in each week, and a chat whenever you want one.';

  /// Screen 8's intro.
  static const meetCoachIntro =
      'He never sets calorie targets or weight goals, and Steady asks before '
      'it sends anything.';

  /// The optional note's label.
  static const noteLabel = 'A note for Charles, for when he can read it';

  /// The optional note's placeholder.
  static const notePlaceholder = 'Optional, e.g. I work nights twice a month';

  /// Screen 8's button: the app shows the coach's consent screen next.
  static const turnOnCoach = 'Turn on your AI coach';

  // 9. One promise for this week (#403), where there are weekly promises.

  /// Screen 9's title.
  static const promiseTitle = 'One promise for this week';

  /// Screen 9's reason line.
  static const promiseReason = 'Pick something you can keep on a bad day.';

  /// The heading over the field.
  static const promiseOwn = 'Or write your own';

  /// The field's placeholder.
  static const promisePlaceholder = 'I will…';

  /// Screen 9's button.
  static const promiseContinue = 'Make this my promise';

  // 9. Your first week, everywhere else

  /// Screen 9's title.
  static const firstWeekTitle = 'Your first week';

  /// Screen 9's reason line.
  static const firstWeekReason =
      'A few small things to try, from your answers.';

  /// The reminders' heading on screen 9, shown only when screen 5 made a
  /// plan (#293). Both start off.
  static const remindersHeading = 'Workout reminders';

  /// The morning reminder's title.
  static const reminderMorning = 'Morning';

  /// The morning reminder's line (its time is the default, set later).
  static const reminderMorningDetail = 'What’s planned today, 8:00 AM';

  /// The evening reminder's title.
  static const reminderEvening = 'Evening';

  /// The evening reminder's line.
  static const reminderEveningDetail =
      'Asks about a planned workout your watch missed, 7:30 PM';

  /// Shown when a reminder couldn't be turned on (notifications are off).
  static const remindersNotAllowed =
      'Notifications are off for Steady. You can turn them on in Settings.';

  /// Screen 9's button.
  static const firstWeekContinue = 'Continue';

  // 10. Your cairn

  /// Screen 10's title.
  static const cairnTitle = 'Your cairn';

  /// Screen 10's line.
  static const cairnNext = 'Tonight’s check-in adds the next.';

  /// Screen 10's line once today has its stone.
  static const cairnToday = 'That’s today’s stone.';

  /// Screen 10's question (#512).
  static const checkInTitle = 'How’s today going so far?';

  /// The line under it: answering is optional, and never final.
  static const checkInReason =
      'You can change it later, or wait until tonight.';

  /// The line under it once there's an answer.
  static const checkInSaved = 'You can change it on Today.';

  /// Shown when the check-in couldn't be saved.
  static const checkInSaveFailed =
      'Couldn’t save that. Try again, or answer on Today.';

  /// Screen 10's second line: skipped steps left stones too.
  static const cairnSkipped = 'Steps you skipped count too.';

  /// Screen 10's evening reminder, on until switched off (#396, #403).
  static const eveningReminder = 'Remind me each evening';

  /// The evening reminder's line: why, before iOS asks.
  static const eveningReminderDetail = 'Answer it without opening Steady.';

  /// The evening reminder's line once today has an answer: a day that has
  /// one isn't asked about.
  static const eveningReminderTomorrow =
      'Starts tomorrow. Answer it without opening Steady.';

  /// The evening reminder's time.
  static const eveningReminderTime = 'Reminder time';

  /// Screen 10's button.
  static const goToToday = 'Go to Today';

  // Settings → About me (#172).

  /// The Settings row's and the editor's title.
  static const aboutMeTitle = 'About me';

  /// The Settings row's line under [aboutMeTitle].
  static const aboutMeRowDetail = 'Your answers from when you started.';

  /// The editor's line under its title.
  static const aboutMeIntro = 'Tap a chosen answer again to clear it.';

  /// Shown in the editor when a save failed, instead of [saveFailed] (which
  /// points to Settings, where the person already is). True to what the
  /// editor does: the edit stays on screen, and the next edit saves every
  /// answer, this one included.
  static const aboutMeSaveFailed =
      'Couldn’t save that just now. Your answer is still here, and the next '
      'change will try again.';

  /// The editor's food tracking section (screen 2's question). Its line is
  /// [trackingReason].
  static const aboutMeTrackingHeading = 'Food tracking';

  /// The editor's "your week" section (screen 5's question), with
  /// [activitiesHeading] and [weekendsHeading] inside it.
  static const aboutMeWeekHeading = 'Your week';

  /// The editor's "what gets in the way" section (screen 6's question).
  static const aboutMeHardPartsHeading = 'What gets in the way';

  /// The editor's coach voice section (screen 7's question). Paid.
  static const aboutMeVoiceHeading = 'Charles’s voice';

  /// The line under the voice's and the note's headings, until #173.
  static const aboutMeNotSentYet =
      'Charles can’t use this yet. Steady keeps it for when he can.';

  /// About me's activities line when a workout plan sets them (#293).
  static const aboutMeActivitiesFromPlan = 'From your workout plan.';

  /// The editor's note section (screen 8's note, labelled [noteLabel]).
  /// Paid.
  static const aboutMeNoteHeading = 'A note for Charles';
}
