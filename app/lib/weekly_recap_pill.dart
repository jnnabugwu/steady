/// The way into the weekly recap (#456): one full-width pill, right below
/// the cairn on Today and at the top of the Week tab, on Friday and Saturday
/// only, when last week has something to show.
library;

import 'package:checkin_presentation/checkin_presentation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:metrics_presentation/metrics_presentation.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:steady/weekly_recap_page.dart';
import 'package:ui_kit/ui_kit.dart';

/// Whether the recap opens now: on the iPhone (the Mac has no Health to
/// average), on Friday and Saturday. Watching it, the pill goes at midnight
/// on Saturday with the app's today.
bool weeklyRecapOpens(WidgetRef ref) =>
    ref.watch(metricsHealthKitRepositoryProvider) != null &&
    isRecapDay(ref.watch(checkInTodayProvider));

/// Whether [WeeklyRecapPill] shows: the recap opens now, and last week has a
/// check-in, calories eaten or burned, or steps. A host leaves the pill out
/// when it doesn't, so no gap is left for it.
bool weeklyRecapPillShows(WidgetRef ref) {
  if (!weeklyRecapOpens(ref)) return false;
  final today = ref.watch(checkInTodayProvider);
  final week = recapWeek(today);
  final window = healthHistoryWindow(today);
  final stack = ref.watch(weekCardControllerProvider(week.start)).value;
  if (stack == null) return false;
  // `.value` is null while loading and on error: the check-ins alone can
  // still show the pill.
  final health =
      ref.watch(healthDayTotalsProvider(window.start, window.end)).value ??
      const <DateTime, HealthDayTotals>{};
  return hasRecap(week, recapDays(stack, health));
}

/// "Weekly recap" and last week's dates, as one button.
class WeeklyRecapPill extends ConsumerWidget {
  /// Creates the pill.
  const WeeklyRecapPill({required this.onPressed, super.key});

  /// The pill was tapped.
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(checkInTodayProvider);
    final week = recapWeek(today);
    return Semantics(
      container: true,
      button: true,
      label: 'Weekly recap, ${recapWeekLabel(week)}',
      onTap: onPressed,
      child: ExcludeSemantics(
        child: Clickable(
          key: const Key('weeklyRecapPill'),
          onPressed: onPressed,
          mouseCursor: const WidgetStatePropertyAll(SystemMouseCursors.click),
          decoration: WidgetStatePropertyAll(
            BoxDecoration(
              color: context.steadyColors.accentTealTint(0.14),
              borderRadius: BorderRadius.circular(SteadyRadii.pill),
              border: Border.all(
                color: context.steadyColors.accentTealTint(0.45),
              ),
            ),
          ),
          child: ConstrainedBox(
            // A least height, so large text makes it taller.
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Row(
                spacing: 10,
                children: [
                  // The dates sit at the right, and go under the title when
                  // large text leaves no room beside it.
                  Expanded(
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 10,
                      children: [
                        Text(
                          'Weekly recap',
                          style: context.steadyType.body.copyWith(
                            height: 1.3,
                            fontWeight: FontWeight.w600,
                            color: context.steadyColors.textPrimary,
                          ),
                        ),
                        Text(
                          periodLabel(week, today),
                          style: context.steadyType.body.copyWith(
                            fontSize: 13,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    LucideIcons.chevronRight,
                    size: 16,
                    color: context.steadyColors.accentTeal,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
