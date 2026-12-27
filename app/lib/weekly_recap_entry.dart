/// When the ways into the weekly recap (#456) show: last week's stack on
/// Today's and Week's far hills, Week's "How last week went" and the
/// notification center's row, on Friday and Saturday only, when last week has
/// something to show.
library;

import 'package:checkin_presentation/checkin_presentation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:metrics_presentation/metrics_presentation.dart';
import 'package:steady/weekly_recap_page.dart';

/// Whether the recap opens now: on the iPhone (the Mac has no Health to
/// average), on Friday and Saturday. Watching it, they go at midnight on
/// Saturday with the app's today.
bool weeklyRecapOpens(WidgetRef ref) =>
    ref.watch(metricsHealthKitRepositoryProvider) != null &&
    isRecapDay(ref.watch(checkInTodayProvider));

/// Whether they show: the recap opens now, and last week has a check-in,
/// calories eaten or burned, or steps.
bool weeklyRecapShows(WidgetRef ref) {
  if (!weeklyRecapOpens(ref)) return false;
  final today = ref.watch(checkInTodayProvider);
  final week = recapWeek(today);
  final window = healthHistoryWindow(today);
  final stack = ref.watch(weekCardControllerProvider(week.start)).value;
  if (stack == null) return false;
  // `.value` is null while loading and on error: the check-ins alone are
  // enough.
  final health =
      ref.watch(healthDayTotalsProvider(window.start, window.end)).value ??
      const <DateTime, HealthDayTotals>{};
  return hasRecap(week, recapDays(stack, health));
}
