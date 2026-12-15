// What each type is called on screen is `workoutTypeName`, in
// workouts_domain, so onboarding names them the same way.

/// The workout type codes Steady names (the ones `HealthKitChannel.swift`
/// maps), in the order Apple's list is shown. **Apple's list** for the plan
/// and links screens when Health has no workouts to learn from: any other
/// type Apple has arrives as `other`, shown as "Other workout".
const List<String> appleWorkoutTypes = [
  'running',
  'walking',
  'hiking',
  'cycling',
  'swimming',
  'traditionalStrengthTraining',
  'functionalStrengthTraining',
  'coreTraining',
  'highIntensityIntervalTraining',
  'crossTraining',
  'mixedCardio',
  'yoga',
  'pilates',
  'barre',
  'flexibility',
  'elliptical',
  'rowing',
  'stairClimbing',
  'dance',
  'tennis',
  'pickleball',
  'badminton',
  'tableTennis',
  'soccer',
  'basketball',
  'volleyball',
  'golf',
  'boxing',
  'kickboxing',
  'martialArts',
  'climbing',
];

/// How many weeks the recorded types are read over: 90 days.
const double workoutHistoryWeeks = 90 / 7;

/// A starting count for a plan item from [recordedCount] workouts in the
/// last 90 days: the average a week, rounded, 1 to 7. A suggestion the
/// person changes, never a target Steady holds them to.
int suggestedTimesPerWeek(int recordedCount) =>
    (recordedCount / workoutHistoryWeeks).round().clamp(1, 7);

/// One-letter day labels in the Friday-to-Thursday order of the product's
/// week, as `(weekday, letter)` with `DateTime.monday`..`sunday` (1 to 7).
const List<(int, String)> workoutDayLetters = [
  (DateTime.friday, 'F'),
  (DateTime.saturday, 'S'),
  (DateTime.sunday, 'S'),
  (DateTime.monday, 'M'),
  (DateTime.tuesday, 'T'),
  (DateTime.wednesday, 'W'),
  (DateTime.thursday, 'T'),
];

/// Three-letter day names by `DateTime.weekday` (1 to 7, so index
/// `weekday - 1`).
const List<String> workoutDayNames = [
  'Mon',
  'Tue',
  'Wed',
  'Thu',
  'Fri',
  'Sat',
  'Sun',
];
