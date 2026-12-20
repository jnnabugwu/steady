import 'package:flutter_test/flutter_test.dart';
import 'package:workouts_domain/workouts_domain.dart';
import 'package:workouts_presentation/workouts_presentation.dart';

/// The strings of "Log a workout" (#341): minutes are asked for, as an
/// option, so they have their own list and rules.
List<String> _logStrings() => [
  WorkoutCopy.logTitle,
  WorkoutCopy.logWhat,
  WorkoutCopy.logSomethingElse,
  WorkoutCopy.logOtherPlaceholder,
  WorkoutCopy.logChooseFromList,
  WorkoutCopy.logWhen,
  WorkoutCopy.logToday,
  WorkoutCopy.logYesterday,
  WorkoutCopy.logMinutesLabel,
  WorkoutCopy.logMinutesInvalid,
  WorkoutCopy.logButton,
  WorkoutCopy.logStorage,
  WorkoutCopy.logAlreadyRecorded('Tennis'),
  WorkoutCopy.logged('Tennis'),
  WorkoutCopy.loggedUndone,
  WorkoutCopy.loggedUndoFailed,
  WorkoutCopy.undo,
  WorkoutCopy.deleteLogged,
  WorkoutCopy.deleteLoggedQuestion('Tennis'),
  WorkoutCopy.noPlanLine(2),
  WorkoutCopy.loggedTotals(2),
];

/// Every string the workout screens show, with example arguments.
List<String> _everyString() => [
  WorkoutCopy.back,
  WorkoutCopy.saveFailed('no'),
  WorkoutCopy.readFailed('no'),
  WorkoutCopy.loading,
  WorkoutCopy.saving,
  WorkoutCopy.planTitle,
  WorkoutCopy.planHeading,
  WorkoutCopy.planEmpty,
  WorkoutCopy.nameLabel,
  WorkoutCopy.namePlaceholder,
  WorkoutCopy.removeItem,
  WorkoutCopy.addWorkout,
  WorkoutCopy.planFull,
  WorkoutCopy.daysLabel,
  for (var n = 1; n <= 7; n++) ...[
    WorkoutCopy.times(n),
    WorkoutCopy.timesSemantics('Lift', n),
  ],
  WorkoutCopy.fewer,
  WorkoutCopy.more,
  WorkoutCopy.savePlan,
  WorkoutCopy.planSaved,
  WorkoutCopy.nameNeeded,
  WorkoutCopy.whatCounts,
  WorkoutCopy.linked(['Tennis', 'HIIT']),
  WorkoutCopy.remindersHeading,
  WorkoutCopy.morningTitle,
  WorkoutCopy.morningDetail,
  WorkoutCopy.eveningTitle,
  WorkoutCopy.eveningDetail,
  WorkoutCopy.linksTitle,
  WorkoutCopy.fromHealthTitle,
  WorkoutCopy.fromHealthBody,
  WorkoutCopy.fromListTitle,
  WorkoutCopy.fromListBody,
  WorkoutCopy.workoutCount(1),
  WorkoutCopy.workoutCount(14),
  WorkoutCopy.choose,
  WorkoutCopy.notInPlan,
  WorkoutCopy.countsTowardTitle('Tennis'),
  WorkoutCopy.linksNeedPlan,
  WorkoutCopy.somethingNew,
  WorkoutCopy.newTypeQuestion('Pickleball'),
  WorkoutCopy.cancel,
  WorkoutCopy.inviteEyebrow,
  WorkoutCopy.inviteTitle,
  WorkoutCopy.inviteBody,
  WorkoutCopy.planMyWeek,
  WorkoutCopy.notNow,
  WorkoutCopy.whyBody,
  WorkoutCopy.continueLabel,
  WorkoutCopy.setupFromHealth,
  WorkoutCopy.setupFromList,
  WorkoutCopy.quickPicksHeading,
  WorkoutCopy.saveMyWeek,
  WorkoutCopy.setupNeedsOne,
  WorkoutCopy.settingsTitle,
  WorkoutCopy.settingsStorage,
  WorkoutCopy.settingsNoPlan,
  WorkoutCopy.editPlan,
  WorkoutCopy.setUpPlan,
  workoutPlanSummary(
    const WorkoutPlan(
      items: [
        PlanItem(id: 'a', name: 'Tennis', timesPerWeek: 3),
        PlanItem(id: 'b', name: 'Lift', timesPerWeek: 2, days: [4, 1]),
      ],
    ),
  )!,
  for (final code in appleWorkoutTypes) workoutTypeName(code),
  workoutTypeName('other'),
  ...workoutDayNames,
];

void main() {
  test('no streaks, no "behind", no "missed", no scores', () {
    final banned = RegExp(
      r'streak|in a row|behind|missed|miss\b|fell|failed to|goal|score|'
      'catch up|lazy|skipped|plus|upgrade|premium',
      caseSensitive: false,
    );
    for (final text in _everyString()) {
      // "Something went wrong: no" is the app's operation-neutral error copy.
      expect(text, isNot(matches(banned)), reason: text);
    }
  });

  test('the copy never asks for a streak, a calorie or a duration', () {
    final banned = RegExp(
      r'minutes|hours|calories|kcal|\bcal\b|pace|distance',
      caseSensitive: false,
    );
    for (final text in _everyString()) {
      expect(text, isNot(matches(banned)), reason: text);
    }
  });

  test('"Log a workout" asks for minutes only as an option, and never for '
      'calories, a streak or a goal', () {
    final banned = RegExp(
      r'kcal|\bcal\b|streak|missed|behind|goal|pace|distance|burn',
      caseSensitive: false,
    );
    for (final text in _logStrings()) {
      expect(text, isNot(matches(banned)), reason: text);
    }
    // The one place calories appear says Steady keeps none.
    expect(WorkoutCopy.logStorage, contains('no calories'));
    expect(WorkoutCopy.logMinutesLabel, contains('optional'));
  });

  test('every Apple type has its own name, and "other" is plain', () {
    final names = {for (final c in appleWorkoutTypes) workoutTypeName(c)};
    expect(names.length, appleWorkoutTypes.length);
    expect(names, isNot(contains('Other workout')));
    expect(workoutTypeName('other'), 'Other workout');
    expect(workoutTypeName('somethingNew'), 'Other workout');
  });

  test('suggested counts are the 90-day average a week, 1 to 7', () {
    expect(suggestedTimesPerWeek(1), 1);
    expect(suggestedTimesPerWeek(14), 1);
    expect(suggestedTimesPerWeek(39), 3);
    expect(suggestedTimesPerWeek(90), 7);
    expect(suggestedTimesPerWeek(500), 7);
  });
}
