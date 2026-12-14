import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_sync_data/health_sync_data.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:onboarding_domain/onboarding_domain.dart';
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

  test('the reminders stub turns nothing on, awaiting #295', () async {
    expect(await chooseWorkoutReminders(morning: true, evening: false), false);
  });
}
