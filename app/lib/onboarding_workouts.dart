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
/// - [chooseWorkoutReminders]: screen 9's switches. **A stub, awaiting
///   #295**, which owns the reminders' settings and scheduling.
/// - [aboutMePlanActivitiesProvider]: Settings → About me's activities,
///   derived from the plan, so the two stay in step.
///
/// Analytics: none recorded here. Where each belongs once `AnalyticsEvent`
/// has them (docs PR #298): a plan saved from screen 5 in [_save] (item
/// count, whether it came from Health), a reminder switch changed in
/// [chooseWorkoutReminders], and the sample card needs none.
library;

import 'package:failures/failures.dart';
import 'package:flutter/foundation.dart';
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
}

/// Screen 9's reminder switches: **a stub, awaiting #295** (reminder
/// settings and scheduling). It stores and schedules nothing, so it answers
/// `false`: the switches stay off rather than say a reminder is set that
/// isn't. #295 replaces this with: save the two switches, schedule through
/// its scheduler, and ask notification permission (the one the check-in
/// reminder uses) when one is turned on, answering whether it's allowed.
Future<bool> chooseWorkoutReminders({
  required bool morning,
  required bool evening,
}) async {
  debugPrint(
    'workout reminders chosen (morning: $morning, evening: $evening): '
    'not stored yet, awaiting #295',
  );
  return false;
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
