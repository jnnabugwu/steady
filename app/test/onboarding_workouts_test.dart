import 'package:analytics/analytics.dart';
import 'package:analytics/testing.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_sync_data/health_sync_data.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:onboarding_domain/onboarding_domain.dart';
import 'package:onboarding_domain/testing/in_memory_onboarding_repository.dart';
import 'package:onboarding_presentation/onboarding_presentation.dart';
import 'package:steady/onboarding_workouts.dart';
import 'package:steady/providers.dart';
import 'package:workouts_domain/testing.dart';
import 'package:workouts_domain/workouts_domain.dart';
import 'package:workouts_presentation/workouts_presentation.dart';

void main() {
  test('no workout week, no onboarding workouts', () {
    final container = ProviderContainer.test();
    expect(onboardingWorkoutsFor(container), isNull);
  });

  test('load reads what Health recorded; save stores plan and links', () async {
    final health = InMemoryHealthKitRepository();
    final now = DateTime.now();
    for (var i = 0; i < 26; i++) {
      health.workouts.add(
        HealthWorkout(
          activityType: 'tennis',
          start: now.subtract(Duration(days: i + 1)),
          end: now.subtract(Duration(days: i + 1, hours: -1)),
          durationSeconds: 3600,
        ),
      );
    }
    final repo = InMemoryWorkoutsRepository();
    final container = ProviderContainer.test(
      overrides: [
        workoutsSupportAvailableProvider.overrideWithValue(true),
        workoutsRepositoryProvider.overrideWithValue(repo),
        healthKitRepositoryProvider.overrideWithValue(health),
      ],
    );
    final workouts = onboardingWorkoutsFor(container)!;

    final setup = await workouts.load();
    expect(setup.suggestions.single.typeCode, 'tennis');
    expect(setup.suggestions.single.count, 26);

    const plan = WorkoutPlan(
      items: [PlanItem(id: 'a', name: 'Tennis', timesPerWeek: 2)],
    );
    await workouts.save(plan, const {'tennis': 'a', 'walking': null});
    expect(repo.data.plan, plan);
    expect(repo.data.links, {'tennis': 'a', 'walking': null});

    // About me's activities follow the plan.
    expect(await container.read(aboutMePlanActivitiesProvider.future), {
      OnboardingActivity.tennis,
    });
  });

  test('a plan saved on screen 5 sends workout_plan_saved from onboarding, '
      'the item count only', () async {
    final analytics = RecordingAnalytics();
    final repo = InMemoryWorkoutsRepository();
    final container = ProviderContainer.test(
      overrides: [
        workoutsSupportAvailableProvider.overrideWithValue(true),
        workoutsRepositoryProvider.overrideWithValue(repo),
        analyticsProvider.overrideWithValue(analytics),
      ],
    );
    const plan = WorkoutPlan(
      items: [
        PlanItem(id: 'a', name: 'Tennis', timesPerWeek: 2),
        PlanItem(id: 'b', name: 'Lift', timesPerWeek: 3),
      ],
    );
    await onboardingWorkoutsFor(container)!.save(plan, const {'tennis': 'a'});
    expect(
      [
        for (final e in analytics.events) [e.name, e.properties],
      ],
      [
        [
          'workout_plan_saved',
          {'items': 2, 'from': 'onboarding'},
        ],
      ],
    );

    // An empty plan (only weekends answered) sends nothing.
    analytics.events.clear();
    await onboardingWorkoutsFor(container)!.save(WorkoutPlan.empty, const {});
    expect(analytics.events, isEmpty);
  });

  test('a plan saved from the plan screen or the setup keeps About me in '
      'step, and says where from', () async {
    final analytics = RecordingAnalytics();
    final onboarding = InMemoryOnboardingRepository(
      const OnboardingRecord(
        completed: true,
        aboutMe: AboutMe(
          activities: {OnboardingActivity.walks},
          weekends: WeekendShape.quieter,
        ),
      ),
    );
    final repo = InMemoryWorkoutsRepository();
    final container = ProviderContainer.test(
      overrides: [
        workoutsSupportAvailableProvider.overrideWithValue(true),
        workoutsRepositoryProvider.overrideWithValue(repo),
        onboardingSupportAvailableProvider.overrideWithValue(true),
        onboardingRepositoryProvider.overrideWithValue(onboarding),
        analyticsProvider.overrideWithValue(analytics),
      ],
    );
    final controller = container.read(workoutsControllerProvider.notifier);
    await controller.savePlan(
      const WorkoutPlan(
        items: [PlanItem(id: 'a', name: 'Tennis', timesPerWeek: 2)],
      ),
    );
    await controller.linkWorkoutType('tennis', 'a');

    await workoutPlanSaved(container, from: WorkoutPlanSource.edit);
    expect(onboarding.record.aboutMe.activities, {OnboardingActivity.tennis});
    // Only the activities change.
    expect(onboarding.record.aboutMe.weekends, WeekendShape.quieter);
    expect(onboarding.record.completed, isTrue);

    await workoutPlanSaved(container, from: WorkoutPlanSource.setup);
    expect(
      [
        for (final e in analytics.events) [e.name, e.properties],
      ],
      [
        [
          'workout_plan_saved',
          {'items': 1, 'from': 'edit'},
        ],
        [
          'workout_plan_saved',
          {'items': 1, 'from': 'setup'},
        ],
      ],
    );
  });
}
