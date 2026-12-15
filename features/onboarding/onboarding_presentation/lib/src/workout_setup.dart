import 'package:onboarding_domain/onboarding_domain.dart';
import 'package:onboarding_presentation/src/onboarding_copy.dart';
import 'package:workouts_domain/workouts_domain.dart';

// Screen 5's plan (#293): the pure parts. What Health recorded, turned into
// rows with a suggested times a week, and the plan turned back into the
// About me `activities` the coach reads. No days, ever
// (docs/technical_decisions.md, "A workout week", point 8).

/// How far back screen 5 looks for recorded workouts, in days. The app asks
/// `HealthKitRepository.recordedWorkoutTypes` with this window.
const int workoutSuggestionWindowDays = 90;

/// One workout type Apple Health has recorded, as screen 5 offers it.
class WorkoutSuggestion {
  /// Creates a suggestion.
  const WorkoutSuggestion({required this.typeCode, required this.count});

  /// A Health workout type code (`tennis`, `traditionalStrengthTraining`).
  final String typeCode;

  /// How many were recorded in [workoutSuggestionWindowDays] days.
  final int count;

  /// The plain name shown on the row.
  String get name => workoutTypeName(typeCode);

  /// The suggested times a week, or `null` (shown as "—", not in the plan)
  /// when it's under one a week on average.
  int? get timesPerWeek => suggestedTimesPerWeek(count);
}

/// What screen 5 starts from: Health's recorded types (empty without Health,
/// or when nothing was recorded), and what's already stored.
class WorkoutSetup {
  /// Creates the setup.
  const WorkoutSetup({
    this.suggestions = const [],
    this.plan = WorkoutPlan.empty,
    this.links = const {},
  });

  /// No suggestions, no plan.
  static const empty = WorkoutSetup();

  /// Recorded types, most recorded first.
  final List<WorkoutSuggestion> suggestions;

  /// The plan already stored (resuming, or going back to screen 5).
  final WorkoutPlan plan;

  /// Health type code to plan item id, or `null` for "not in the plan".
  final Map<String, String?> links;

  /// Whether the person already chose for [typeCode], "not in the plan"
  /// included.
  bool isLinkedTo(String typeCode) => links.containsKey(typeCode);

  /// The times a week of the plan item [typeCode] counts toward, or `null`.
  int? timesFor(String typeCode) {
    final id = links[typeCode];
    return id == null ? null : plan.itemById(id)?.timesPerWeek;
  }
}

/// Health's code for a type Steady has no name for. Not offered as a row:
/// there's nothing to call it.
const String otherWorkoutTypeCode = 'other';

/// What the app gives onboarding to set up the plan, so the Module stays
/// callbacks-only (CLAUDE.md §5). `null` on a Module means no workouts on
/// this device: screen 5 keeps its plain activity chips.
class OnboardingWorkouts {
  /// Creates the callbacks.
  const OnboardingWorkouts({required this.load, required this.save});

  /// Reads Health's recorded types (last `workoutSuggestionWindowDays`
  /// days) and the stored plan. A failed read is `WorkoutSetup.empty`.
  final Future<WorkoutSetup> Function() load;

  /// Stores `plan` and, for each Health type, its link: an item's id, or
  /// `null` for a type left out of the plan.
  final Future<void> Function(WorkoutPlan plan, Map<String, String?> links)
  save;
}

/// Suggested times a week for [count] workouts in the window, rounded:
/// `null` when under one a week, at most 7.
int? suggestedTimesPerWeek(int count) {
  final perWeek = (count / (workoutSuggestionWindowDays / 7)).round();
  if (perWeek < 1) return null;
  return perWeek > 7 ? 7 : perWeek;
}

const _names = <String, String>{
  'traditionalStrengthTraining': 'Strength training',
  'functionalStrengthTraining': 'Functional strength',
  'highIntensityIntervalTraining': 'HIIT',
  'walking': 'Walking',
  'hiking': 'Hiking',
  'running': 'Running',
  'cycling': 'Cycling',
  'swimming': 'Swimming',
  'yoga': 'Yoga',
  'tennis': 'Tennis',
  'tableTennis': 'Table tennis',
};

/// The plain name for a Health type [code]: a known one, else its camelCase
/// split into words ("martialArts" is "Martial arts").
String workoutTypeName(String code) {
  if (_names[code] case final name?) return name;
  final words = code
      .replaceAllMapped(RegExp('[A-Z]'), (m) => ' ${m[0]!.toLowerCase()}')
      .trim();
  return words.isEmpty ? code : words[0].toUpperCase() + words.substring(1);
}

/// The About me activity a Health type [code] stands for.
OnboardingActivity activityForTypeCode(String code) => switch (code) {
  'tennis' => OnboardingActivity.tennis,
  'traditionalStrengthTraining' ||
  'functionalStrengthTraining' ||
  'crossTraining' ||
  'highIntensityIntervalTraining' => OnboardingActivity.gym,
  'walking' || 'hiking' => OnboardingActivity.walks,
  'running' => OnboardingActivity.runs,
  'yoga' => OnboardingActivity.yoga,
  _ => OnboardingActivity.other,
};

/// About me's `activities`, derived from the plan: each item's linked Health
/// types decide it, else its name when it's one of the chips, else `other`.
/// An empty plan has none.
Set<OnboardingActivity> activitiesFromPlan(
  WorkoutPlan plan,
  Map<String, String?> links,
) {
  final result = <OnboardingActivity>{};
  for (final item in plan.items) {
    final linked = [
      for (final e in links.entries)
        if (e.value == item.id) e.key,
    ];
    if (linked.isNotEmpty) {
      result.addAll(linked.map(activityForTypeCode));
      continue;
    }
    final name = item.name.trim().toLowerCase();
    result.add(
      OnboardingActivity.values.firstWhere(
        (a) =>
            a != OnboardingActivity.other &&
            OnboardingCopy.activity(a).toLowerCase() == name,
        orElse: () => OnboardingActivity.other,
      ),
    );
  }
  return result;
}
