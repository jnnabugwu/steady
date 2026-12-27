import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';
import 'package:workouts_domain/workouts_domain.dart';
import 'package:workouts_presentation/src/providers.dart';
import 'package:workouts_presentation/src/workout_copy.dart';
import 'package:workouts_presentation/src/workout_types.dart';
import 'package:workouts_presentation/src/workouts_controller.dart';

/// "Tennis 3×, Lift 2×, Plyometrics 2× (Mon, Thu)." for [plan], or `null`
/// when it's empty. Days are listed Monday to Sunday.
String? workoutPlanSummary(WorkoutPlan plan) {
  if (plan.isEmpty) return null;
  return WorkoutCopy.summary([
    for (final item in plan.items) _itemSummary(item),
  ]);
}

String _itemSummary(PlanItem item) {
  final base = '${item.name} ${WorkoutCopy.times(item.timesPerWeek)}';
  return item.days.isEmpty ? base : '$base (${_days(item.days)})';
}

String _days(List<int> days) => [
  for (final d in [...days]..sort())
    if (d >= 1 && d <= 7) workoutDayNames[d - 1],
].join(', ');

/// Settings' "Workouts" card (#292, iPhone only): the plan in one line, that
/// workouts are read from Apple Health and the answers stay on this iPhone,
/// **Edit plan** ([onEditPlanRequested]) and **What counts**
/// ([onWhatCountsRequested]). With no plan the first button reads "Set up
/// plan" and "What counts" waits for one.
///
/// Renders nothing unless [workoutsSupportAvailableProvider] is `true`. The
/// app layer composes it into the settings screen's `sections`.
class WorkoutsSettingsCard extends ConsumerWidget {
  /// Creates the card.
  const WorkoutsSettingsCard({
    required this.onEditPlanRequested,
    required this.onWhatCountsRequested,
    super.key,
  });

  /// Opens the plan screen.
  final VoidCallback onEditPlanRequested;

  /// Opens "What counts".
  final VoidCallback onWhatCountsRequested;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(workoutsSupportAvailableProvider)) {
      return const SizedBox.shrink();
    }
    final plan = ref.watch(workoutsControllerProvider).value?.plan;
    final summary = plan == null ? null : workoutPlanSummary(plan);
    final hasPlan = plan != null && !plan.isEmpty;
    return SteadyCard(
      key: const Key('workoutsSettingsCard'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(WorkoutCopy.settingsTitle, style: context.steadyType.cardTitle),
          const SizedBox(height: 8),
          Text(
            '${summary ?? WorkoutCopy.settingsNoPlan} '
            '${WorkoutCopy.settingsStorage}',
            key: const Key('workoutsSettingsSummary'),
            style: context.steadyType.body,
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              SizedBox(
                height: 44,
                child: OutlineButton(
                  key: const Key('workoutsSettingsEdit'),
                  onPressed: onEditPlanRequested,
                  child: Text(
                    hasPlan ? WorkoutCopy.editPlan : WorkoutCopy.setUpPlan,
                  ),
                ),
              ),
              SizedBox(
                height: 44,
                child: GhostButton(
                  key: const Key('workoutsSettingsWhatCounts'),
                  onPressed: hasPlan ? onWhatCountsRequested : null,
                  child: const Text(WorkoutCopy.whatCounts),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
