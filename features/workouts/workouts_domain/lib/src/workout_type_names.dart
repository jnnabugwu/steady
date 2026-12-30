import 'package:health_sync_domain/health_sync_domain.dart';

// What a Health workout type is called on screen, in one place for every
// feature that shows one: the plan screens, Today's card and the Week view
// (workouts_presentation) and onboarding's screen 5 (onboarding_presentation,
// which may read this domain but not workouts_presentation; CLAUDE.md §3).
// The codes are the ones `HealthKitChannel.swift` maps; any other arrives as
// [otherWorkoutType].

const Map<String, String> _names = {
  'running': 'Running',
  'walking': 'Walking',
  'hiking': 'Hiking',
  'cycling': 'Cycling',
  'swimming': 'Swimming',
  'traditionalStrengthTraining': 'Traditional strength training',
  'functionalStrengthTraining': 'Functional strength training',
  'coreTraining': 'Core training',
  'highIntensityIntervalTraining': 'HIIT',
  'crossTraining': 'Cross training',
  'mixedCardio': 'Mixed cardio',
  'yoga': 'Yoga',
  'pilates': 'Pilates',
  'barre': 'Barre',
  'flexibility': 'Flexibility',
  'elliptical': 'Elliptical',
  'rowing': 'Rowing',
  'stairClimbing': 'Stair climbing',
  'dance': 'Dance',
  'tennis': 'Tennis',
  'pickleball': 'Pickleball',
  'badminton': 'Badminton',
  'tableTennis': 'Table tennis',
  'soccer': 'Soccer',
  'basketball': 'Basketball',
  'volleyball': 'Volleyball',
  'golf': 'Golf',
  'boxing': 'Boxing',
  'kickboxing': 'Kickboxing',
  'martialArts': 'Martial arts',
  'climbing': 'Climbing',
};

/// What a workout type is called on screen. [otherWorkoutType], or a code
/// a later Steady names, reads as "Other workout", never as the raw code.
String workoutTypeName(String code) => _names[code] ?? 'Other workout';

/// The workout type called [name] on screen, ignoring case and spaces around
/// it, or `null` when none is. "Other workout" names no type.
String? workoutTypeNamed(String name) {
  final wanted = name.trim().toLowerCase();
  for (final MapEntry(key: code, value: name) in _names.entries) {
    if (name.toLowerCase() == wanted) return code;
  }
  return null;
}
