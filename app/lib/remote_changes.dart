/// Refreshing screens when CloudKit syncs in rows from another device (#73).
///
/// On a second device, CloudKit imports rows into the local SwiftData store
/// in the background, after screens have already read it. The
/// `daily_metrics_store` plugin reports those imports as events;
/// [DailyMetricsRemoteRefresh] turns each one into a re-read of every
/// screen that shows daily metrics.
///
/// Which saves emit depends on the OS. On iOS 18 / macOS 15+ the plugin
/// filters out this app's own writes through SwiftData's persistent
/// history, so only imports emit. On iOS 17 / macOS 14 there is no history
/// API, so every save emits, the app's own included: each own write then
/// costs one extra (harmless) re-read.
///
/// This lives in `app/` because it touches several features' providers at
/// once, which only the app layer may know about (CLAUDE.md §3, §5).
library;

import 'package:checkin_presentation/checkin_presentation.dart';
import 'package:daily_metrics_data/daily_metrics_data.dart';
import 'package:metrics_presentation/metrics_presentation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:steady/providers.dart';
import 'package:steady/sample_data_card.dart';

part 'remote_changes.g.dart';

/// Fires when the shared store changed through something other than this
/// app's writes: the plugin's stream for the SwiftData store, and empty for
/// the in-memory one (tests), which nothing else writes to. Tests override
/// it with their own stream.
///
/// "Other than this app's writes" holds on iOS 18 / macOS 15+ only. On
/// iOS 17 / macOS 14 the plugin can't tell its own saves apart, so it also
/// fires after every write the app makes, costing an extra re-read each.
@Riverpod(keepAlive: true)
Stream<void> Function() dailyMetricsRemoteChangeSource(Ref ref) =>
    switch (ref.watch(dailyMetricStoreProvider)) {
      DailyMetricStore.inMemory => Stream<void>.empty,
      DailyMetricStore.swiftData => dailyMetricsRemoteChanges,
    };

/// Invalidates every provider that holds data read from the shared
/// `DailyMetric` store:
///
/// - `metricsHistoryControllerProvider` (the Week tab's history),
/// - every `todayMetricsProvider(day)` (Today's metric tiles),
/// - every `checkInControllerProvider(date)` (Today's and the check-in
///   screens' check-in cards),
/// - every `weekCardControllerProvider(weekStart)` (the cairn week card and
///   the share card),
/// - every `metricRowsProvider(start, end)` (a metric's week and month, and
///   the weekly recap's averages).
///
/// Settings' "Sample data" count (`sampleDaysControllerProvider`) also
/// reads the store, but isn't here: it calls this helper itself after a
/// removal, and a provider can't invalidate itself through `ref`. A remote
/// change re-counts it separately ([DailyMetricsRemoteRefresh]).
///
/// Called on every remote change ([DailyMetricsRemoteRefresh]). Add a
/// provider here when a new screen caches daily-metric reads. (Apple Health
/// doesn't call it: Health values are read live and never written to the
/// store, so a Health refresh invalidates `healthDayTotalsProvider`
/// instead; see `health_access.dart`.)
void invalidateDailyMetricReaders(Ref ref) {
  ref
    ..invalidate(metricsHistoryControllerProvider)
    ..invalidate(todayMetricsProvider)
    ..invalidate(checkInControllerProvider)
    ..invalidate(weekCardControllerProvider)
    ..invalidate(metricRowsProvider);
}

/// Listens to [dailyMetricsRemoteChangeSource] for as long as the app runs
/// and, on each event, calls [invalidateDailyMetricReaders].
///
/// Providers nobody is watching are already disposed, so invalidating them
/// costs nothing. A watched one re-reads, and keeps showing its previous
/// data meanwhile (an invalidated `AsyncNotifier` refreshes as `AsyncData`
/// with `isLoading`, not `AsyncLoading`), so the screen doesn't flash a
/// spinner.
///
/// Not invalidated, on purpose: `pdfImportControllerProvider` and
/// `dataExportControllerProvider` hold no store data in their state (they
/// read at the moment of an action), and invalidating them would throw away
/// an import or export in progress.
///
/// State: how many refreshes it has triggered, for tests and debugging.
/// `keepAlive`: it must outlive every screen. `SteadyApp` starts it.
@Riverpod(keepAlive: true)
class DailyMetricsRemoteRefresh extends _$DailyMetricsRemoteRefresh {
  @override
  int build() {
    final subscription = ref
        .watch(dailyMetricsRemoteChangeSourceProvider)()
        .listen((_) => refreshDailyMetricReaders());
    ref.onDispose(subscription.cancel);
    return 0;
  }

  /// Domain event: DailyMetricsSyncedIn.
  ///
  /// Re-reads every screen showing daily metrics (see the class comment),
  /// including Settings' "Sample data" count.
  void refreshDailyMetricReaders() {
    invalidateDailyMetricReaders(ref);
    ref.invalidate(sampleDaysControllerProvider);
    state++;
  }
}
