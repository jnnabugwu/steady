import 'package:flutter/foundation.dart';

/// Why the coach can or can't run on this iPhone, for
/// [AnalyticsEvent.coachAvailability]. Mirrors the coach's typed
/// unavailable failures (`coach_domain`), without depending on them.
enum CoachAvailabilityReason {
  /// The coach can run: the build has its proxy address and this iPhone can
  /// be verified.
  available,

  /// The coach is off: no proxy address in this build, or the kill switch.
  turnedOff,

  /// This iPhone can't be verified (App Attest isn't available).
  deviceNotVerified,

  /// Unavailable for a reason Steady doesn't know, or the check failed.
  unknown,
}

/// Which step of a PDF import failed, for [AnalyticsEvent.pdfImportFailed].
enum PdfImportStage {
  /// Reading the chosen file, or the file picker itself.
  parse,

  /// Saving the previewed days.
  save,
}

/// The codes [AnalyticsEvent.onboardingSource] accepts: onboarding screen
/// 3's answers to "Where did you hear about Steady?". Mirrors
/// `OnboardingSource`'s codes (`onboarding_presentation`), without
/// depending on it; `app/test/onboarding_test.dart` checks the two match.
const onboardingSourceCodes = {
  'friend',
  'instagram',
  'reddit',
  'appStore',
  'tiktok',
  'founder',
  'other',
};

/// What [AnalyticsEvent.onboardingExited] sends when the screen isn't
/// known ("Not now" after the stored answers couldn't be read).
const onboardingStepUnknown = 'unknown';

/// The codes [AnalyticsEvent.onboardingExited] sends: the onboarding
/// screens, by `OnboardingStep` code (`onboarding_domain`), mirrored
/// without depending on it, plus [onboardingStepUnknown].
/// `app/test/onboarding_test.dart` checks they're exactly the enum's codes
/// and `unknown`.
const onboardingStepCodes = <String>{
  onboardingStepUnknown,
  'firstStone',
  'tracking',
  'source',
  'health',
  'week',
  'hardParts',
  'voice',
  'meetCoach',
  'firstWeek',
  'cairn',
};

/// The screens [AnalyticsEvent.screenViewed] and [AnalyticsEvent.screenLeft]
/// name: one per route in `app/lib/app_router.dart`, by the route's path
/// template, never its location (a check-in's location holds a date).
/// `app/test/screen_tracking_test.dart` checks every route has one.
enum AnalyticsScreen {
  /// `/`, the Today tab.
  today,

  /// `/checkin/:date`, one day's check-in.
  checkIn,

  /// `/craving`, the craving flow.
  craving,

  /// `/weight`, Log weight (never the weight itself).
  logWeight,

  /// `/metrics/:metric`, one metric's week and month (#345).
  metricDetail,

  /// `/recap`, last week's recap (#455; never its numbers or the promise).
  weeklyRecap,

  /// `/notifications`, the notification center (#480; never what's in it).
  notifications,

  /// `/week`, the Week tab.
  week,

  /// `/week/days`, every day's numbers (#493; never which day or number).
  everyDay,

  /// `/week/calculator`, the calorie calculator (#532; never what's entered or
  /// the range).
  calorieCalculator,

  /// `/import`, the Cal AI PDF import.
  import,

  /// `/coach`, the Coach tab.
  coach,

  /// `/coach/chat`, a live chat with the coach.
  coachChat,

  /// `/weekly-check-in`, the weekly session.
  coachWeekly,

  /// `/coach/sessions/:sessionId`, a past session, read-only.
  coachTranscript,

  /// `/coach-consent`, the coach's consent screen.
  coachConsent,

  /// `/subscribe`, the paywall.
  paywall,

  /// `/food-consent`, the food-estimate consent screen.
  foodEstimateConsent,

  /// `/groups-consent`, the Groups consent screen.
  groupsConsent,

  /// `/groups`, the person's groups, or "Stack with friends" (#410).
  groups,

  /// `/groups/start`, Start a group (never a name).
  groupStart,

  /// `/groups/join`, Join a group (never a code or a name).
  groupJoin,

  /// `/groups/:groupId`, one group (never which, or who's in it).
  group,

  /// `/groups/:groupId/invite`, a group's invite (never the code).
  groupInvite,

  /// `/groups/:groupId/manage`, Manage group (never a name or a choice).
  groupManage,

  /// `/groups/:groupId/rules`, a group's rules.
  groupRules,

  /// `/wave-notifications`, why Steady would notify about waves (#414).
  waveNotifications,

  /// `/food/log`, Log food: describe, estimate, review, add by hand.
  foodLog,

  /// `/food/entries/:entryId`, one food entry (never what it is).
  foodEntry,

  /// `/food/photo`, Snap a photo (#230).
  foodPhoto,

  /// `/film`, Film with Charles (#328).
  danceCamera,

  /// `/food/saved`, the saved foods screen (#237; never what they are).
  savedFoods,

  /// `/food/meals/new`, Create a meal and its Add items picker (#368; never
  /// a meal's name or foods).
  createMeal,

  /// `/food/meals/:mealId`, changing a saved meal (#368).
  editMeal,

  /// `/food/review/:mealId`, an estimate made in the background, to check
  /// before it's saved (never what's in it).
  foodReview,

  /// `/workouts/plan`, the workout plan (#292; never what's in it).
  workoutPlan,

  /// `/workouts/log`, "Log a workout" from the + sheet (#341; never what
  /// was logged).
  logWorkout,

  /// `/workouts/links`, "What counts" (#292).
  workoutLinks,

  /// `/workouts/setup`, the setup from Today (#292).
  workoutSetup,

  /// `/settings`, the Settings tab.
  settings,

  /// `/settings/about-me`, About me.
  aboutMe,

  /// `/onboarding`, the first-launch flow (its ten screens are
  /// [AnalyticsEvent.onboardingStepViewed]).
  onboarding,

  /// A route this list doesn't know yet.
  other,
}

/// What [AnalyticsEvent.danceVideoPermission] asked for.
enum DanceVideoPermissionKind {
  /// The camera.
  camera,

  /// The microphone, for a video's sound.
  microphone,

  /// Adding to Photos, to save a video.
  photos,
}

/// How someone joined a group, for [AnalyticsEvent.groupJoined].
enum GroupJoinedWith {
  /// The code an invite link filled in (#413).
  link,

  /// A code they typed or pasted.
  code,
}

/// What a wave carried, for [AnalyticsEvent.waveSent]. Never which one.
enum WaveSentWith {
  /// Just the wave.
  nothing,

  /// One of the set lines (#470).
  line,

  /// One of Charles's stickers (#473).
  sticker,
}

/// How a week's promise was saved, for [AnalyticsEvent.promiseSaved].
enum PromiseSave {
  /// The first one, or the first after a week without one.
  made,

  /// Last week's, kept for another week.
  kept,

  /// A different one from last week's.
  fresh,

  /// This week's, changed.
  edited,
}

/// The buttons [AnalyticsEvent.buttonTapped] names. A fixed id per button,
/// never its text. Each is recorded where the app wires the button
/// (`app/lib/app_router.dart`, `app/lib/app_shell.dart`), so features stay
/// unaware of analytics. PostHog adds the screen it was tapped on.
enum AnalyticsButton {
  /// The tab bar's Today tab.
  tabToday,

  /// The tab bar's Week tab.
  tabWeek,

  /// The tab bar's Groups tab (#431), iPhone only.
  tabGroups,

  /// The tab bar's Settings tab (where there's no +: the Mac).
  tabSettings,

  /// Today's header gear, to Settings.
  todaySettings,

  /// Today's header bell, to the notification center (#480).
  openNotifications,

  /// A row in the notification center, opening what it's about (#480). Never
  /// which one.
  openNotification,

  /// The notification center's way to the Groups tab (#480).
  notificationsGroups,

  /// Week's header gear, to Settings.
  weekSettings,

  /// Week's header button to the calorie calculator (#532).
  weekCalculator,

  /// Week's "Calorie calculator" row, under Weight (#532).
  weekCalculatorRow,

  /// The calorie calculator answered (#532): "Show the range" with numbers it
  /// could use. The same whether or not it showed a range, since why it didn't
  /// (under 18, pregnant or breastfeeding, underweight) is nobody's business.
  calculatorShow,

  /// The Groups tab's header gear, to Settings (#431).
  groupsSettings,

  /// The iCloud banner's "Open Settings".
  openICloudSettings,

  /// Today's "Having a craving?".
  startCraving,

  /// Today's "Connect Apple Health" pill.
  connectHealth,

  /// Today's "Nothing from Apple Health" card: "Open Health" (#342).
  healthNudgeOpenHealth,

  /// Today's "Nothing from Apple Health" card: "Not now" (#342).
  healthNudgeNotNow,

  /// Settings → Apple Health's "Open Health" (#342).
  settingsOpenHealth,

  /// The coach nudge's "Talk now".
  talkNow,

  /// An announcement's button: in Today's box, or in the sheet the
  /// notification center opens.
  openAnnouncement,

  /// Settings' "Import Cal AI PDF" button (#370; it was Week's header).
  importPdf,

  /// A metric tile on Today or the Week tab, opening its week and month
  /// (#345). PostHog adds which screen; never the metric's value.
  openMetricDetail,

  /// "Weekly recap" on Today, under the cairn (#456).
  recapFromToday,

  /// Last week's stack, or "How last week went", on the Week tab (#456).
  recapFromWeek,

  /// The Coach tab's "Start a chat".
  startChat,

  /// The Coach tab's weekly check-in card.
  startWeeklyCheckIn,

  /// "Turn on the coach", on the Coach tab or Settings → Coach.
  turnOnCoach,

  /// Settings → Food estimates' switch, turned on.
  turnOnFoodEstimates,

  /// "See plans", wherever it is ([AnalyticsEvent.paywallClosed] says
  /// where the paywall was opened from).
  seePlans,

  /// A past session on the Coach tab.
  openPastSession,

  /// Settings' "About me" row.
  aboutMe,

  /// Settings' "Write a review", to the App Store. Never whether one was
  /// written.
  rateSteady,

  /// "Share this week" on Today (the Story share card).
  shareStory,

  /// "Share last week" at the bottom of the weekly recap (#458).
  shareLastWeekFromRecap,

  /// Share your week's Stickers tab (#315).
  shareStickersTab,

  /// "Make a sticker" on a finished workout, on Today's workouts card
  /// (#315).
  makeSticker,

  /// "Share a stone" after a check-in (#315), whichever status was saved.
  shareStone,

  /// "Dance with Charles" in Share your week (#332).
  danceFromShare,

  /// The + beside the tab bar, opening the + sheet.
  addSheet,

  /// The + sheet's Snap a photo (#230).
  addPhoto,

  /// The + sheet's Describe it.
  addDescribe,

  /// The + sheet's Add by hand.
  addByHand,

  /// The + sheet's Read a label (#239).
  addLabel,

  /// The + sheet's Search foods (#285).
  addSearch,

  /// The + sheet's Scan a barcode (#238).
  addBarcode,

  /// The + sheet's "Log a workout" (#341).
  addWorkout,

  /// The + sheet's "Talk to Charles" (#432).
  addCoach,

  /// The + sheet's "Having a craving?".
  addCraving,

  /// The + sheet's "Create a meal" (#368).
  addMeal,

  /// A food entry on Today's food card.
  openFoodEntry,

  /// "Edit" on the + sheet's saved foods, or Settings' "Edit saved foods"
  /// (#237).
  editSavedFoods,

  /// Try again on a waiting meal's row on Today (#231) refused for no
  /// subscription or no consent: the paywall, then consent, first.
  unlockFoodEstimate,

  /// Review on a ready meal's row on Today (#231).
  reviewFoodEstimate,

  /// Review on the in-app banner for an estimate that came back (#231).
  reviewFoodEstimateBanner,

  /// Add by hand on a waiting meal's row on Today, in place of its
  /// estimate (#231).
  estimateByHand,

  /// Photos on the Snap a photo screen: the system photo picker (#230).
  foodPhotoLibrary,

  /// "Describe it instead" on the Snap a photo screen (#230).
  foodPhotoDescribeInstead,
}

/// Where the person was on their way into the coach or a food estimate
/// (both need the subscription), for [AnalyticsEvent.paywallClosed],
/// [AnalyticsEvent.coachConsentClosed] and
/// [AnalyticsEvent.foodEstimateConsentClosed].
enum CoachEntry {
  /// The Today nudge's "Talk now".
  talkNow,

  /// Talk to Charles (`/coach`, #433): "Turn on your AI coach", or the
  /// subscription card's "See plans". Before 1.4.0, when it was a tab, this
  /// was `coachTab`.
  coachScreen,

  /// Onboarding's screen 8.
  onboarding,

  /// Settings → Coach's switch.
  settingsCoach,

  /// Settings → Subscription's "See plans".
  settingsSubscription,

  /// A live session (opened without consent, or refused as not
  /// subscribed).
  session,

  /// A food estimate: Snap a photo or Describe it (#202, #229).
  foodEstimate,

  /// Settings → Food estimates' switch.
  settingsFoodEstimates,
}

/// What was tried on Steady's subscription, for
/// [AnalyticsEvent.purchaseNotFinished].
enum PurchaseAttempt {
  /// Buying a plan.
  buy,

  /// Restore purchases.
  restore,

  /// Apple's offer code sheet.
  code,
}

/// Why it didn't end in a subscription, for
/// [AnalyticsEvent.purchaseNotFinished]. Mirrors `subscription_domain`'s
/// failures, without depending on them.
enum PurchaseNotFinishedReason {
  /// The person closed Apple's sheet: not an error.
  cancelled,

  /// Waiting on a parent (Ask to Buy) or the bank.
  pending,

  /// This Apple Account isn't allowed to buy.
  notAllowed,

  /// The App Store couldn't be reached or couldn't answer.
  storeUnavailable,

  /// This build has no store key.
  notConfigured,

  /// It went through, but there's no active subscription: nothing to
  /// restore, or one that ended.
  notActive,

  /// Anything else.
  other,
}

/// How a food estimate ended, for [AnalyticsEvent.foodEstimateFinished]:
/// the first two came back, the rest are why it failed. Mirrors
/// `food_log_domain`'s failures, without depending on them.
enum FoodEstimateResult {
  /// Back, with something to check.
  ready,

  /// Back, with no food in it.
  nothingFound,

  /// No consent, or estimates turned off in Settings.
  noConsent,

  /// Estimates are switched off on Steady's server.
  turnedOff,

  /// This iPhone can't be verified.
  deviceNotVerified,

  /// No subscription.
  notSubscribed,

  /// The subscription is on too many devices.
  deviceLimit,

  /// No connection, or no answer in time.
  offline,

  /// The day's limit is used up.
  dailyLimit,

  /// The model declined.
  refused,

  /// The request broke the server's rules: a bug in this build.
  badRequest,

  /// The photo was gone from the iPhone.
  photoGone,

  /// Back, but this iPhone couldn't save it.
  notSaved,

  /// Anything else on the server's side.
  server,
}

/// Which notification was tapped, for [AnalyticsEvent.notificationOpened].
/// The iPhone's side sends these names (`SteadyNotificationOpens`,
/// `app/ios/Runner/AppDelegate.swift`): change both together.
enum NotificationKind {
  /// The evening check-in reminder.
  checkIn,

  /// The morning workout reminder.
  workoutMorning,

  /// The evening workout question.
  workoutEvening,

  /// A food estimate that's ready.
  foodEstimate,

  /// A wave from a friend.
  wave,
}

/// How a meal was logged, for [AnalyticsEvent.foodLogged]: a label only,
/// never what was eaten.
enum FoodLogMethod {
  /// Described by voice (on-device speech-to-text), then estimated.
  voice,

  /// Typed, then estimated.
  typed,

  /// Added by hand: no estimate.
  manual,

  /// Photographed (or chosen from Photos), then estimated (#230).
  photo,

  /// Read from a Nutrition Facts label on the iPhone (#239): no estimate.
  label,

  /// A scanned barcode, looked up in Open Food Facts (#238): no estimate.
  barcode,

  /// A product found by searching Open Food Facts by name (#285): no
  /// estimate.
  search,

  /// A saved food, logged again in one tap from the + sheet (#237).
  saved,

  /// A recent food, logged again in one tap from the + sheet (#237).
  recent,
}

/// Where a meal was saved from, for [AnalyticsEvent.mealSaved]: a label only.
enum MealSavedFrom {
  /// A new meal, from Create a meal (#368).
  createMeal,

  /// A saved meal changed and saved again.
  edit,
}

/// Where a saved meal was logged from, for [AnalyticsEvent.mealLogged]: a
/// label only.
enum MealLogFrom {
  /// A meal chip in the + sheet (#369).
  chip,

  /// A row in a list: the + sheet's list or See all.
  list,
}

/// The amount a meal was logged at, for [AnalyticsEvent.mealLogged]: a fixed
/// label, never a number the person typed. Same names as `FoodPortion`.
enum MealPortionLabel {
  /// Half of it.
  half,

  /// As saved.
  one,

  /// One and a half.
  oneAndHalf,

  /// Twice as much.
  two,
}

/// Where a workout was logged by hand from, for
/// [AnalyticsEvent.workoutLogged]: a label only.
enum WorkoutLogFrom {
  /// "Log a workout" in the + sheet (#341).
  addSheet,
}

/// What a logged workout was picked from, for [AnalyticsEvent.workoutLogged]:
/// a label only, never the workout's name.
enum WorkoutLogSource {
  /// One of the plan's items.
  plan,

  /// An activity from onboarding's screen 5 or About me (no plan).
  activity,

  /// A workout type Apple Health recorded in the last 90 days.
  recorded,

  /// "Something else": the person's own words, or Apple's list.
  other,
}

/// Where a workout plan was saved from, for
/// [AnalyticsEvent.workoutPlanSaved]: a label only, never what's in the plan.
/// The workout week is decided but not built yet
/// (`docs/technical_decisions.md`, "A workout week").
enum WorkoutPlanSource {
  /// Onboarding's screen 5, where the activity chips become the plan.
  onboarding,

  /// The short setup from Today, for people who already finished onboarding.
  setup,

  /// Edited later, from the plan itself.
  edit,
}

/// What [AnalyticsEvent.storyShared] says came of the share sheet.
const storyShareOutcomes = {'shared', 'cancelled', 'unknown'};

/// The dances [AnalyticsEvent.storyShared] names (#316): `none` for the
/// still card, else the video's dance.
const storyDances = {'none', 'twoStep', 'hop', 'shimmy'};

/// Which week [AnalyticsEvent.storyShared] says was on the picture (#458):
/// never its dates.
const storyWeeks = {'this', 'last'};

/// The kinds of app [AnalyticsEvent.storyShared] names, never an app's own
/// identifier: `app/lib/story_share.dart` maps the share sheet's answer to
/// one of these.
const storyShareApps = {'instagram', 'messages', 'photos', 'other'};

/// The stickers [AnalyticsEvent.stickerCopied] names (#314), by a fixed
/// label: never what a sticker says or any number on it.
const stickerLabels = {
  'justHim',
  'weekStones',
  'heSays',
  'bigAndLoud',
  'threeInARow',
  'workoutGrid',
  'oneWorkout',
  'dateStamp',
  'tuckedIn',
};

/// How a sticker left Steady: put on the pasteboard, or handed to the share
/// sheet.
const stickerWays = {'copy', 'share'};

/// The most [AnalyticsEvent.screenLeft] reports, in seconds: a day. A screen
/// left open longer than that says nothing more.
const maxScreenSeconds = 86400;

/// One usage event Steady may send (App Store and TestFlight installs; see
/// `app/lib/usage_sharing.dart`).
///
/// **This file is the whole list.** An event is a fixed name, and its
/// properties are only ever a fixed label, a yes/no or a count. Never a
/// Health value, a calorie number, a date, a craving, a coach message or
/// anything the person typed: App Store guideline 5.1.3 and
/// `docs/PRIVACY.md`. A new event or property goes here, so what can leave
/// the phone stays readable in one place.
@immutable
final class AnalyticsEvent {
  const AnalyticsEvent._(
    this.name, [
    this.properties = const {},
    this.screenName,
  ]);

  /// The person opened [screen], or came back to it from the background.
  /// Sent as PostHog's own screen event (`$screen`, with `$screen_name`),
  /// not under [name], so PostHog's paths work and every later event
  /// carries the screen it happened on.
  factory AnalyticsEvent.screenViewed(AnalyticsScreen screen) =>
      AnalyticsEvent._('screen_viewed', {'screen': screen.name}, screen.name);

  /// The person left [screen] after [seconds] (whole seconds, at most
  /// [maxScreenSeconds]): for another screen, or, when [backgrounded], by
  /// leaving the app, so the last screen before closing it shows up.
  factory AnalyticsEvent.screenLeft({
    required AnalyticsScreen screen,
    required int seconds,
    required bool backgrounded,
  }) => AnalyticsEvent._('screen_left', {
    'screen': screen.name,
    'seconds': seconds.clamp(0, maxScreenSeconds),
    'backgrounded': backgrounded,
  });

  /// [button] was tapped.
  factory AnalyticsEvent.buttonTapped(AnalyticsButton button) =>
      AnalyticsEvent._('button_tapped', {'button': button.name});

  /// The Story share card went to the share sheet and the sheet closed:
  /// [outcome] is one of [storyShareOutcomes] (`shared`, `cancelled`, or
  /// `unknown` where the platform doesn't say), and when shared, [app] is
  /// the kind of app it went to, one of [storyShareApps]. Plus which of the
  /// card's numbers were on it: calories [eaten], [health] (burned and
  /// steps) and [weight] (the % change), whether the week's [promise] was
  /// (never its words), and which [dance] the video had,
  /// one of [storyDances] (`none` for the still card). [week] is one of
  /// [storyWeeks]. Labels and yes/nos only.
  factory AnalyticsEvent.storyShared({
    required String outcome,
    required bool eaten,
    required bool health,
    required bool weight,
    String? app,
    bool promise = false,
    String dance = 'none',
    String week = 'this',
  }) {
    assert(storyShareOutcomes.contains(outcome), 'Unknown outcome: $outcome');
    assert(storyDances.contains(dance), 'Unknown dance: $dance');
    assert(storyWeeks.contains(week), 'Unknown week: $week');
    assert(app == null || storyShareApps.contains(app), 'Unknown app: $app');
    return AnalyticsEvent._('story_shared', {
      'outcome': outcome,
      'app': ?app,
      'eaten': eaten,
      'health': health,
      'weight': weight,
      'promise': promise,
      'dance': dance,
      'week': week,
    });
  }

  /// Onboarding showed [step], an `OnboardingStep` code from
  /// [onboardingStepCodes] (never `unknown`), including the screen it
  /// opens on when resumed.
  factory AnalyticsEvent.onboardingStepViewed({required String step}) {
    assert(
      step != onboardingStepUnknown && onboardingStepCodes.contains(step),
      'Unknown onboarding step: $step',
    );
    return AnalyticsEvent._('onboarding_step_viewed', {'step': step});
  }

  /// The paywall closed: [subscribed] once the subscription is active,
  /// otherwise "Not now", the close button or a swipe back. [from] is the
  /// way in.
  factory AnalyticsEvent.paywallClosed({
    required CoachEntry from,
    required bool subscribed,
  }) => AnalyticsEvent._('paywall_closed', {
    'from': from.name,
    'subscribed': subscribed,
  });

  /// The coach's consent screen closed: [given] after "Allow and
  /// continue", otherwise "Not now", the close button or a swipe back.
  factory AnalyticsEvent.coachConsentClosed({
    required CoachEntry from,
    required bool given,
  }) => AnalyticsEvent._('coach_consent_closed', {
    'from': from.name,
    'given': given,
  });

  /// The food-estimate consent screen closed: [given] after "Allow and
  /// continue", otherwise "Not now", the close button or a swipe back.
  /// [from] is the way in.
  factory AnalyticsEvent.foodEstimateConsentClosed({
    required CoachEntry from,
    required bool given,
  }) => AnalyticsEvent._('food_estimate_consent_closed', {
    'from': from.name,
    'given': given,
  });

  /// A coach session the person spoke in ended and was saved. [kind] is
  /// `chat` or `weekly`; [messages] counts the person's messages. A weekly
  /// session also says how many of its [topics] were reached
  /// ([topicsReached]). Never what was said.
  factory AnalyticsEvent.coachSessionEnded({
    required String kind,
    required int messages,
    int? topicsReached,
    int? topics,
  }) {
    assert(const {'chat', 'weekly'}.contains(kind), 'Unknown kind: $kind');
    return AnalyticsEvent._('coach_session_ended', {
      'kind': kind,
      'messages': messages,
      'topics_reached': ?topicsReached,
      'topics': ?topics,
    });
  }

  /// Once per launch, after Steady has read Apple Health: whether the last
  /// seven days had any [steps], and any [caloriesEaten] (logged by another
  /// app, such as Cal AI). Yes/no only, never the numbers. HealthKit never
  /// says whether read access was allowed, so data coming back is the only
  /// sign it was: `steps: true` means Health is connected.
  factory AnalyticsEvent.healthConnected({
    required bool steps,
    required bool caloriesEaten,
  }) => AnalyticsEvent._('health_connected', {
    'steps': steps,
    'calories_eaten': caloriesEaten,
  });

  /// An end-of-day check-in was saved, for any day. [status] is the
  /// check-in's name: `logged`, `partial` or `skipped`.
  factory AnalyticsEvent.checkInLogged({required String status}) {
    assert(
      const {'logged', 'partial', 'skipped'}.contains(status),
      'Unknown check-in status: $status',
    );
    return AnalyticsEvent._('check_in_logged', {'status': status});
  }

  /// Food was saved to Apple Health from Log food: how it was logged
  /// ([method]), how many [items] were saved, and whether any item was
  /// [edited] (changed, added or removed) on the review screen before
  /// saving. Never a food's name, an amount, calories or macros: the only
  /// number is the item count.
  factory AnalyticsEvent.foodLogged({
    required FoodLogMethod method,
    required int items,
    required bool edited,
  }) => AnalyticsEvent._('food_logged', {
    'method': method.name,
    'items': items,
    'edited': edited,
  });

  /// A workout plan was saved: how many plan [items] it has (1 to 5) and
  /// where it was saved [from]. Never an item's name, how many times a week,
  /// a day, or a workout type: the only number is the item count.
  factory AnalyticsEvent.workoutPlanSaved({
    required int items,
    required WorkoutPlanSource from,
  }) => AnalyticsEvent._('workout_plan_saved', {
    'items': items,
    'from': from.name,
  });

  /// A sticker (#314) was copied to the pasteboard or sent to the share
  /// sheet: [sticker] is one of [stickerLabels], [way] one of
  /// [stickerWays]. Never what it says, its colour or a number on it.
  factory AnalyticsEvent.stickerCopied({
    required String sticker,
    required String way,
  }) {
    assert(stickerLabels.contains(sticker), 'Unknown sticker: $sticker');
    assert(stickerWays.contains(way), 'Unknown way: $way');
    return AnalyticsEvent._('sticker_copied', {'sticker': sticker, 'way': way});
  }

  /// Film with Charles asked iOS for [permission], and whether the answer
  /// was yes.
  factory AnalyticsEvent.danceVideoPermission({
    required DanceVideoPermissionKind permission,
    required bool granted,
  }) => AnalyticsEvent._('dance_video_permission', {
    'permission': permission.name,
    'granted': granted,
  });

  /// A video was filmed with Charles on the preview: the [dance]'s fixed
  /// name, which [lens] (`front` or `back`), whether it has [sound] and its
  /// length in [seconds]. Never anything in the video.
  factory AnalyticsEvent.danceVideoRecorded({
    required String dance,
    required String lens,
    required bool sound,
    required int seconds,
  }) {
    assert(const {'twoStep', 'hop', 'shimmy'}.contains(dance), 'Dance: $dance');
    assert(const {'front', 'back'}.contains(lens), 'Unknown lens: $lens');
    return AnalyticsEvent._('dance_video_recorded', {
      'dance': dance,
      'lens': lens,
      'sound': sound,
      'seconds': seconds,
    });
  }

  /// A video with the tortoise on it was handed to the share sheet: the
  /// [dance], whether it was filmed or chosen ([source]) and the [result].
  /// Never where it went.
  factory AnalyticsEvent.danceVideoShared({
    required String dance,
    required String source,
    required String result,
  }) {
    assert(const {'twoStep', 'hop', 'shimmy'}.contains(dance), 'Dance: $dance');
    assert(const {'filmed', 'chosen'}.contains(source), 'Source: $source');
    return AnalyticsEvent._('dance_video_shared', {
      'dance': dance,
      'source': source,
      'result': result,
    });
  }

  /// A meal was saved (My meals, #371): how many [items] it has and [from]
  /// where. Never its name, an item's name or any number of calories.
  factory AnalyticsEvent.mealSaved({
    required int items,
    required MealSavedFrom from,
  }) => AnalyticsEvent._('meal_saved', {'items': items, 'from': from.name});

  /// A saved meal was logged to Apple Health (My meals, #371): how many
  /// [items] it wrote, the [portion] and [from] where. Never its name or any
  /// number of calories.
  factory AnalyticsEvent.mealLogged({
    required int items,
    required MealPortionLabel portion,
    required MealLogFrom from,
  }) => AnalyticsEvent._('meal_logged', {
    'items': items,
    'portion': portion.name,
    'from': from.name,
  });

  /// A workout was logged by hand (#341): [from] where, what it was picked
  /// from ([source]) and whether the person gave [minutes]. Never its name,
  /// the minutes, the day, or a workout type. There is no calories field:
  /// Steady keeps no calories for a logged workout.
  factory AnalyticsEvent.workoutLogged({
    required WorkoutLogFrom from,
    required WorkoutLogSource source,
    required bool minutes,
  }) => AnalyticsEvent._('workout_logged', {
    'from': from.name,
    'source': source.name,
    'minutes': minutes,
  });

  /// A planned workout Health didn't record was answered: [yes] for "Yes",
  /// otherwise "Not today". Never which workout, or when.
  factory AnalyticsEvent.workoutAnswered({required bool yes}) =>
      AnalyticsEvent._('workout_answered', {'yes': yes});

  /// The workout reminders were changed: whether the [morning] and the
  /// [evening] one are on now. Yes/no only, never a time.
  factory AnalyticsEvent.workoutRemindersChanged({
    required bool morning,
    required bool evening,
  }) => AnalyticsEvent._('workout_reminders_changed', {
    'morning': morning,
    'evening': evening,
  });

  /// A week's promise was saved (#398, #407), and [how]. Never the words.
  factory AnalyticsEvent.promiseSaved({required PromiseSave how}) =>
      AnalyticsEvent._('promise_saved', {'how': how.name});

  /// A group was started (#415). Never its name, its ID or who made it.
  factory AnalyticsEvent.groupCreated() =>
      const AnalyticsEvent._('group_created');

  /// A group was joined (#415), and [how]. Never the code, a name or an ID.
  factory AnalyticsEvent.groupJoined({required GroupJoinedWith how}) =>
      AnalyticsEvent._('group_joined', {'with': how.name});

  /// Someone chose to leave a group (#415). Never which. Being taken out, or
  /// deleting their group data, isn't recorded.
  factory AnalyticsEvent.groupLeft() => const AnalyticsEvent._('group_left');

  /// A wave was sent (#415), and what it [carried]. Never at whom, in which
  /// group, or which line or sticker.
  factory AnalyticsEvent.waveSent({required WaveSentWith carried}) =>
      AnalyticsEvent._('wave_sent', {'with': carried.name});

  /// A sticker was unlocked (#474). Never which one, how many they have or
  /// the stones it took.
  factory AnalyticsEvent.stickerUnlocked() =>
      const AnalyticsEvent._('sticker_unlocked');

  /// The check-in reminder was answered (#396): whether it's [on] now, and
  /// [from] where. A "no" from iOS is off. Never the time.
  factory AnalyticsEvent.checkInReminderAnswered({
    required bool on,
    required ReminderAnsweredFrom from,
  }) => AnalyticsEvent._('checkin_reminder_answered', {
    'on': on,
    'from': from.name,
  });

  /// [what] was tried on Steady's subscription and it didn't end up active,
  /// and [why]. The paywall staying open or closing is
  /// [AnalyticsEvent.paywallClosed]. Never a plan, a price or an ID.
  factory AnalyticsEvent.purchaseNotFinished({
    required PurchaseAttempt what,
    required PurchaseNotFinishedReason why,
  }) => AnalyticsEvent._('purchase_not_finished', {
    'what': what.name,
    'reason': why.name,
  });

  /// A meal was sent for an estimate: a [photo], or a description. Once per
  /// meal, however often it's sent again.
  factory AnalyticsEvent.foodEstimateStarted({required bool photo}) =>
      AnalyticsEvent._('food_estimate_started', {'photo': photo});

  /// An estimate came back, or failed where the person can see it, as
  /// [result] says. One that iOS stopped in the background, and that Steady
  /// sends again by itself, isn't recorded; each failed Try again is. Never
  /// what the meal was or any number in it.
  factory AnalyticsEvent.foodEstimateFinished({
    required bool photo,
    required FoodEstimateResult result,
  }) => AnalyticsEvent._('food_estimate_finished', {
    'photo': photo,
    'result': result.name,
  });

  /// A notification was tapped, which opened Steady, and its [kind]. Its
  /// buttons (answering from the lock screen) aren't recorded here. Never
  /// what it said.
  factory AnalyticsEvent.notificationOpened({required NotificationKind kind}) =>
      AnalyticsEvent._('notification_opened', {'kind': kind.name});

  /// A Cal AI PDF import was saved: how many [days] it held, and whether it
  /// was the bundled [sample] export.
  factory AnalyticsEvent.pdfImported({
    required int days,
    required bool sample,
  }) => AnalyticsEvent._('pdf_imported', {'days': days, 'sample': sample});

  /// A PDF import failed at [stage].
  factory AnalyticsEvent.pdfImportFailed({required PdfImportStage stage}) =>
      AnalyticsEvent._('pdf_import_failed', {'stage': stage.name});

  /// Whether the coach can run on this iPhone, checked once per launch.
  factory AnalyticsEvent.coachAvailability({
    required CoachAvailabilityReason reason,
  }) => AnalyticsEvent._('coach_availability', {
    'available': reason == CoachAvailabilityReason.available,
    'reason': reason.name,
  });

  /// Onboarding screen 3 was answered: where the person heard about
  /// Steady, as one of [onboardingSourceCodes]. A fixed code only, never
  /// free text; a skip sends nothing.
  factory AnalyticsEvent.onboardingSource({required String source}) {
    assert(
      onboardingSourceCodes.contains(source),
      'Unknown onboarding source: $source',
    );
    return AnalyticsEvent._('onboarding_source', {'source': source});
  }

  /// The person left onboarding early ("Not now") on [step], an
  /// `OnboardingStep` code from [onboardingStepCodes], or `null` when the
  /// screen isn't known, sent as [onboardingStepUnknown]. Not sent on
  /// finishing.
  factory AnalyticsEvent.onboardingExited({required String? step}) {
    final code = step ?? onboardingStepUnknown;
    assert(
      onboardingStepCodes.contains(code),
      'Unknown onboarding step: $code',
    );
    return AnalyticsEvent._('onboarding_exited', {'step': code});
  }

  /// The craving flow reached its end and was saved. Which outcome was
  /// chosen is left out.
  static const cravingFlowFinished = AnalyticsEvent._('craving_flow_finished');

  /// Onboarding's last screen, "Go to Today". Leaving early is
  /// [AnalyticsEvent.onboardingExited].
  static const onboardingFinished = AnalyticsEvent._('onboarding_finished');

  /// The event's name in PostHog.
  final String name;

  /// Labels, yes/nos and counts only (see the class comment).
  final Map<String, Object> properties;

  /// For [AnalyticsEvent.screenViewed] only: the screen, sent as PostHog's
  /// screen event instead of [name]. `null` for every other event.
  final String? screenName;

  @override
  bool operator ==(Object other) =>
      other is AnalyticsEvent &&
      other.name == name &&
      mapEquals(other.properties, properties);

  @override
  int get hashCode => Object.hash(
    name,
    Object.hashAllUnordered(
      properties.entries.map((e) => Object.hash(e.key, e.value)),
    ),
  );

  @override
  String toString() => 'AnalyticsEvent($name, $properties)';
}

/// Where the check-in reminder was answered (#396).
enum ReminderAnsweredFrom {
  /// Onboarding's last screen.
  onboarding,

  /// Today's card.
  today,

  /// The switch in the promise editor.
  promise,

  /// Settings → Check-in reminder.
  settings,
}
