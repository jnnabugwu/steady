import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:workouts_domain/workouts_domain.dart';

part 'providers.g.dart';

/// Whether this device has the workout week: `false` by default, so the
/// parked Mac and tests that don't opt in never show it or touch the
/// providers below. `app/lib/providers.dart` sets it on iOS only.
///
/// `keepAlive`: a constant for the app's lifetime.
@Riverpod(keepAlive: true)
bool workoutsSupportAvailable(Ref ref) => false;

/// Where the plan, links and "yes" answers are kept (`workouts.json`,
/// device-only). Bound on iOS only.
///
/// `keepAlive`: cheap; the file store owns the queue that serialises its
/// writes.
@Riverpod(keepAlive: true)
WorkoutsRepository workoutsRepository(Ref ref) =>
    throw UnimplementedError('workoutsRepositoryProvider is bound on iOS only');

/// The clock the workout week reads "today" from. Tests pin it.
///
/// `keepAlive`: cheap and stateless.
@Riverpod(keepAlive: true)
DateTime Function() workoutsClock(Ref ref) => DateTime.now;

/// Where the workout week reads Apple Health's workouts from, or `null`
/// where there's no Health (macOS, and tests that don't bind it).
///
/// Typed against `health_sync_domain` only. `app/lib/providers.dart` binds
/// it to the app's one `healthKitRepositoryProvider`.
///
/// `keepAlive`: cheap and stateless.
@Riverpod(keepAlive: true)
HealthKitRepository? workoutsHealthKitRepository(Ref ref) => null;
