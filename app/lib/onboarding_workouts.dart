/// Onboarding's workout plan, wired (#293): the app layer where
/// `onboarding_presentation` (which knows only the plan's shape) meets
/// Apple Health and the workouts store.
///
/// - [onboardingWorkoutsFor]: screen 5's `OnboardingWorkouts`. `load` reads
///   the workout types Health recorded in the last 90 days (after screen 4's
///   one Health sheet, which already asks for workouts) and the stored plan;
///   `save` stores the plan and each type's link ("not in the plan" is a
///   link to nothing, so a row left at "—" is never asked about again).
///   `null` where there's no workout week (the Mac, tests that don't bind it).
/// - Screen 9's switches are the reminders' own (#295):
///   `changeWorkoutReminderSwitches` and `readWorkoutReminderSwitches` in
///   `workout_reminders.dart`, wired by the router.
/// - [aboutMePlanActivitiesProvider]: Settings → About me's activities,
///   derived from the plan, so the two stay in step.
/// - [workoutPlanSaved]: after a plan is stored anywhere (screen 5, the
///   setup from Today, the plan screen): sends `workout_plan_saved` (the
///   item count and where from, never what's in it) and, outside
///   onboarding (which saves its own About me), writes About me's
///   activities from the plan (`activitiesFromPlan`), so the coach's About
///   me follows the plan.
library;

import 'dart:developer' as developer;

import 'package:analytics/analytics.dart';
import 'package:failures/failures.dart';
import 'package:flutter/foundation.dart' show setEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:onboarding_domain/onboarding_domain.dart';
import 'package:onboarding_presentation/onboarding_presentation.dart';
import 'package:steady/providers.dart';
import 'package:workouts_domain/workouts_domain.dart';
import 'package:workouts_presentation/workouts_presentation.dart';

/// Screen 5's workout callbacks, or `null` where this device has no workout
/// week.
OnboardingWorkouts? onboardingWorkoutsFor(ProviderContainer container) {
  if (!container.read(workoutsSupportAvailableProvider)) return null;
  final health = container.read(healthKitRepositoryProvider);
  return OnboardingWorkouts(
    load: () => _load(container, health),
    save: (plan, links) => _save(container, plan, links),
  );
}

Future<WorkoutSetup> _load(
  ProviderContainer container,
  HealthKitRepository? health,
) async {
  final stored = await container.read(workoutsControllerProvider.future);
  var suggestions = <WorkoutSuggestion>[];
  if (health != null) {
    final recorded = await health.recordedWorkoutTypes(
      since: DateTime.now().subtract(
        const Duration(days: workoutSuggestionWindowDays),
      ),
    );
    if (recorded case Ok(:final value)) {
      suggestions = [
        for (final r in value)
          WorkoutSuggestion(typeCode: r.activityType, count: r.count),
      ];
    }
  }
  return WorkoutSetup(
    suggestions: suggestions,
    plan: stored.plan,
    links: stored.links,
  );
}

Future<void> _save(
  ProviderContainer container,
  WorkoutPlan plan,
  Map<String, String?> links,
) async {
  final controller = container.read(workoutsControllerProvider.notifier);
  final saved = await controller.savePlan(plan);
  if (saved case Err(:final failure)) throw failure;
  for (final MapEntry(:key, :value) in links.entries) {
    final linked = await controller.linkWorkoutType(key, value);
    if (linked case Err(:final failure)) throw failure;
  }
  // Onboarding writes About me's activities itself (`answerYourWeek`).
  await workoutPlanSaved(container, from: WorkoutPlanSource.onboarding);
}

/// A workout plan was stored, [from] where: sends `workout_plan_saved` (an
/// empty plan sends nothing: the event counts 1 to 5 items) and, outside
/// onboarding, keeps About me's activities in step with the plan. An About
/// me that can't be read or saved is logged and left as it was: the plan is
/// saved either way, and About me shows the plan's activities regardless
/// ([aboutMePlanActivitiesProvider]).
Future<void> workoutPlanSaved(
  ProviderContainer container, {
  required WorkoutPlanSource from,
}) async {
  if (!container.read(workoutsSupportAvailableProvider)) return;
  final WorkoutsData data;
  try {
    data = await container.read(workoutsControllerProvider.future);
  } on Object {
    return;
  }
  if (data.plan.isEmpty) return;
  container
      .read(analyticsProvider)
      .record(
        AnalyticsEvent.workoutPlanSaved(
          items: data.plan.items.length,
          from: from,
        ),
      );
  if (from == WorkoutPlanSource.onboarding) return;
  if (!container.read(onboardingSupportAvailableProvider)) return;
  final repository = container.read(onboardingRepositoryProvider);
  final activities = activitiesFromPlan(data.plan, data.links);
  final AboutMe aboutMe;
  switch (await repository.read()) {
    case Ok(:final value):
      aboutMe = value.aboutMe;
    case Err(failure: OnboardingUnreadableFailure()):
      aboutMe = AboutMe.empty;
    case Err(:final failure):
      developer.log(
        'About me not updated from the plan: ${failure.message}',
        name: 'steady',
      );
      return;
  }
  if (setEquals(aboutMe.activities, activities)) return;
  final saved = await repository.saveAboutMe(
    aboutMe.copyWith(activities: activities),
  );
  if (saved case Err(:final failure)) {
    developer.log(
      'About me not updated from the plan: ${failure.message}',
      name: 'steady',
    );
    return;
  }
  // Anything showing About me reads it again.
  container.invalidate(aboutMeControllerProvider);
}

/// The About me activities the stored plan sets, or `null` with no plan (or
/// no workout week here), so About me shows its own chips.
final FutureProvider<Set<OnboardingActivity>?> aboutMePlanActivitiesProvider =
    FutureProvider.autoDispose<Set<OnboardingActivity>?>((ref) async {
      if (!ref.watch(workoutsSupportAvailableProvider)) return null;
      final data = await ref.watch(workoutsControllerProvider.future);
      if (data.plan.isEmpty) return null;
      return activitiesFromPlan(data.plan, data.links);
    });

/// The activities onboarding's screen 5 or About me kept, by the name "Log a
/// workout" (#341) offers them under when there's no plan: `Tennis`, `The
/// gym`, `A walk`, `A run`, `Yoga`. "Other" has no name to offer. Empty where
/// onboarding isn't bound (the Mac) or About me can't be read, so
/// `workouts_presentation` never reads onboarding itself.
final Provider<List<String>> logWorkoutActivitiesProvider =
    Provider.autoDispose<List<String>>((ref) {
      if (!ref.watch(onboardingSupportAvailableProvider)) return const [];
      final activities =
          ref.watch(aboutMeControllerProvider).value?.aboutMe.activities ??
          const <OnboardingActivity>{};
      return [
        for (final a in OnboardingActivity.values)
          if (activities.contains(a))
            ?switch (a) {
              OnboardingActivity.tennis => 'Tennis',
              OnboardingActivity.gym => 'The gym',
              OnboardingActivity.walks => 'A walk',
              OnboardingActivity.runs => 'A run',
              OnboardingActivity.yoga => 'Yoga',
              OnboardingActivity.other => null,
            },
      ];
    });
