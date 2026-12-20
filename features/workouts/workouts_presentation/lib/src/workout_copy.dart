/// Every string the workout plan, links and setup screens show (#292).
///
/// Calm and plain. **No streaks, no "behind", no "missed"** (docs/
/// technical_decisions.md, "A workout week", point 7): the copy test
/// (`workout_copy_test.dart`) checks every string below.
abstract final class WorkoutCopy {
  // Shared.
  /// Back button's label.
  static const back = 'Back';

  /// A save that didn't work.
  static String saveFailed(String message) => 'Something went wrong: $message';

  /// Reading the plan failed.
  static String readFailed(String message) => 'Something went wrong: $message';

  /// Loading label.
  static const loading = 'Loading your workouts';

  /// Saving label.
  static const saving = 'Saving';

  // Plan screen.
  /// The plan screen's title.
  static const planTitle = 'Your week';

  /// Above the plan's items.
  static const planHeading = 'What you want to do each week';

  /// A plan with nothing in it.
  static const planEmpty =
      'Nothing planned yet. Add a workout, like tennis 3 times.';

  /// An item's name field label.
  static const nameLabel = 'Name';

  /// An item's name field hint.
  static const namePlaceholder = 'Lift, tennis, a run…';

  /// Remove an item.
  static const removeItem = 'Remove';

  /// "+ Add a workout".
  static const addWorkout = 'Add a workout';

  /// The add button when the plan is full.
  static const planFull = 'Up to 5 workouts a week.';

  /// Above an item's day chips.
  static const daysLabel = 'Days (optional)';

  /// The stepper's value, "3×".
  static String times(int n) => '$n×';

  /// The stepper's spoken label.
  static String timesSemantics(String name, int n) => '$name, $n times a week';

  /// Fewer times.
  static const fewer = 'Fewer times';

  /// More times.
  static const more = 'More times';

  /// Save the plan.
  static const savePlan = 'Save plan';

  /// After a save.
  static const planSaved = 'Saved.';

  /// The plan can't be saved yet: an item with no name.
  static const nameNeeded = 'Give each workout a name to save.';

  /// What counts.
  static const whatCounts = 'What counts';

  /// "Linked: Tennis, HIIT" under an item.
  static String linked(List<String> types) => 'Linked: ${types.join(', ')}';

  // Reminders.
  /// Above the two switches.
  static const remindersHeading = 'Reminders, if you’d like them';

  /// Morning switch's title.
  static const morningTitle = 'Morning';

  /// Morning switch's detail.
  static const morningDetail = 'What’s planned today';

  /// Evening switch's title.
  static const eveningTitle = 'Evening';

  /// Evening switch's detail.
  static const eveningDetail =
      'Asks about a planned workout Health didn’t record';

  /// Under the switches when one couldn't be turned on: notifications are
  /// off for Steady, or it couldn't be saved. Onboarding says the same.
  static const remindersNotAllowed =
      'Notifications are off for Steady. You can turn them on in Settings.';

  // Links screen.
  /// The links screen's title.
  static const linksTitle = 'What counts';

  /// Card title for types found in Health.
  static const fromHealthTitle = 'From your Apple Health';

  /// Its line.
  static const fromHealthBody =
      'The workouts you’ve recorded in the last 90 days. Choose what each '
      'one counts toward.';

  /// Card title when Health has no workouts.
  static const fromListTitle = 'From Apple’s list';

  /// Its line.
  static const fromListBody =
      'No workouts in Apple Health yet, or Steady can’t see them. Choose '
      'what each kind of workout counts toward.';

  /// "14 workouts".
  static String workoutCount(int n) => n == 1 ? '1 workout' : '$n workouts';

  /// What a link is when the person hasn't chosen.
  static const choose = 'Choose';

  /// "Not in the plan".
  static const notInPlan = 'Not in the plan';

  /// A dialog's title for choosing what a type counts toward.
  static String countsTowardTitle(String type) => '$type counts toward';

  /// No plan items to link to.
  static const linksNeedPlan = 'Add a workout to your plan first.';

  /// "Something new" card's title.
  static const somethingNew = 'Something new';

  /// "Pickleball showed up in Apple Health. Does it count toward anything?"
  static String newTypeQuestion(String type) =>
      '$type showed up in Apple Health. Does it count toward anything?';

  /// Close without choosing.
  static const cancel = 'Cancel';

  // Setup from Today.
  /// The invite card's eyebrow.
  static const inviteEyebrow = 'NEW · WORKOUTS';

  /// The invite card's title (and setup's first screen).
  static const inviteTitle = 'Plan your workout week';

  /// The invite card's line.
  static const inviteBody =
      'Say what you want to do each week, like tennis 3 times, and Steady '
      'fills it in from Apple Health.';

  /// Accept the invite.
  static const planMyWeek = 'Plan my week';

  /// Decline the invite or a step.
  static const notNow = 'Not now';

  /// The why line before Health's sheet.
  static const whyBody =
      'Steady reads your workouts from Apple Health to fill in your week. It '
      'only reads them and never writes one. Your plan and answers stay on '
      'this iPhone.';

  /// Go on to Health's sheet.
  static const continueLabel = 'Continue';

  /// Setup's plan step intro, with workouts found.
  static const setupFromHealth =
      'Here’s what you’ve been doing in the last 90 days. Change what you '
      'like.';

  /// Setup's plan step intro, with none.
  static const setupFromList =
      'Pick what you do from Apple’s list, or add your own.';

  /// Above the quick picks.
  static const quickPicksHeading = 'Apple’s list';

  /// Save the setup.
  static const saveMyWeek = 'Save my week';

  /// Setup needs at least one workout.
  static const setupNeedsOne = 'Add at least one workout to save your week.';

  // Settings.
  /// Settings card's title.
  static const settingsTitle = 'Workouts';

  /// Settings card's line.
  static const settingsStorage =
      "Read from Apple Health. Your answers aren't in Steady's iCloud "
      "storage and don't sync to your other devices; an iCloud Backup of this "
      'iPhone may include them.';

  /// Settings card with no plan.
  static const settingsNoPlan = 'No plan yet.';

  /// Edit the plan.
  static const editPlan = 'Edit plan';

  /// Set a plan up.
  static const setUpPlan = 'Set up plan';

  /// "Tennis 3×, Lift 2×." summary.
  static String summary(List<String> parts) => '${parts.join(', ')}.';

  // Log a workout (#341).
  /// The screen's title.
  static const logTitle = 'Log a workout';

  /// Above the workout choices.
  static const logWhat = 'What did you do?';

  /// The "something else" choice.
  static const logSomethingElse = 'Something else';

  /// The own-words field's label and hint.
  static const logOtherPlaceholder = 'Swim, climb, a class…';

  /// Opens Apple's list of workout types.
  static const logChooseFromList = 'Choose from a list';

  /// Above the day choices.
  static const logWhen = 'When?';

  /// Today.
  static const logToday = 'Today';

  /// Yesterday.
  static const logYesterday = 'Yesterday';

  /// The minutes field's label.
  static const logMinutesLabel = 'Minutes (optional)';

  /// The minutes field's hint.
  static const logMinutesPlaceholder = '30';

  /// Minutes outside 1 to 1,440.
  static const logMinutesInvalid = 'Minutes can be 1 to 1,440, or left blank.';

  /// The log button.
  static const logButton = 'Log workout';

  /// Said under the button.
  static const logStorage =
      'Kept on this iPhone only, not in Apple Health, and with no calories. '
      'Connect Apple Health or a watch and workouts record themselves.';

  /// A workout Apple Health already has for that day and type.
  static String logAlreadyRecorded(String name) =>
      'Apple Health already has a $name for this day. Logging it here counts '
      'it again.';

  /// The undo banner's text.
  static String logged(String name) => 'Logged $name';

  /// The banner after Undo.
  static const loggedUndone = 'Removed';

  /// The banner when Undo didn't work.
  static const loggedUndoFailed = "Couldn't undo that. Try again.";

  /// The banner's Undo.
  static const undo = 'Undo';

  /// A logged workout's Delete, on the Week view.
  static const deleteLogged = 'Delete';

  /// Delete's confirmation.
  static String deleteLoggedQuestion(String name) => 'Delete $name?';

  /// Today's card when there's no plan: "2 workouts this week."
  static String noPlanLine(int count) =>
      '$count ${count == 1 ? 'workout' : 'workouts'} this week.';

  /// A line under the Week totals for logged workouts.
  static String loggedTotals(int count) => '$count logged by you';
}
