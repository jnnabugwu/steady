import 'package:failures/failures.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:workouts_domain/workouts_domain.dart';
import 'package:workouts_presentation/src/workouts_controller.dart';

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

/// Reads the workout types recorded since an instant, with their counts:
/// `HealthKitRepository.recordedWorkoutTypes`.
typedef RecordedWorkoutTypesReader =
    ResultFuture<List<RecordedWorkoutType>> Function({required DateTime since});

/// Where the recorded workout types come from: the workout week's one Health
/// source, [workoutsHealthKitRepositoryProvider], so `null` where there's no
/// Health (the Mac, and tests that don't bind it) and the screens fall back
/// to Apple's list. Tests may override it alone.
///
/// `keepAlive`: cheap and stateless.
@Riverpod(keepAlive: true)
RecordedWorkoutTypesReader? workoutTypesReader(Ref ref) =>
    ref.watch(workoutsHealthKitRepositoryProvider)?.recordedWorkoutTypes;

/// The workout types Apple Health has for the person from the last 90 days,
/// most recorded first. Empty when there's none, when Health isn't bound or
/// when it can't be read: the plan and links screens then offer Apple's
/// list instead (`appleWorkoutTypes`).
///
/// Auto-dispose: read again each time a screen opens, so a type that showed
/// up since is found.
@riverpod
Future<List<RecordedWorkoutType>> recordedWorkoutTypes(Ref ref) async {
  final read = ref.watch(workoutTypesReaderProvider);
  if (read == null) return const [];
  final now = ref.watch(workoutsClockProvider)();
  final result = await read(since: now.subtract(const Duration(days: 90)));
  return switch (result) {
    Ok(:final value) => value,
    Err() => const [],
  };
}

/// Recorded types with no choice yet ("Pickleball showed up"): asked once,
/// since a type the person chose for, "Not in the plan" included, is linked.
/// Only once some link exists: before that the links screen lists every type
/// to choose for, so a first visit isn't a string of questions.
@riverpod
Future<List<String>> unlinkedWorkoutTypes(Ref ref) async {
  final data = await ref.watch(workoutsControllerProvider.future);
  if (data.links.isEmpty) return const [];
  final types = await ref.watch(recordedWorkoutTypesProvider.future);
  return data.unlinkedOf([for (final t in types) t.activityType]);
}

/// Whether Today's "Plan your workout week" card was answered "Not now".
/// In memory only, so a relaunch offers it again; it holds the person's
/// choice only until the plan exists.
///
/// `keepAlive`: has to outlive Today's rebuilds.
@Riverpod(keepAlive: true)
class WorkoutSetupDismissal extends _$WorkoutSetupDismissal {
  @override
  bool build() => false;

  /// Domain event: WorkoutSetupDismissed.
  void dismissWorkoutSetup() => state = true;
}

/// Whether Today shows the "Plan your workout week" card: the workout week
/// is on this device, the plan has been read and is empty, the person
/// hasn't said "Not now", and nothing was logged by hand (#341): someone
/// logging workouts without a plan sees their workouts on the card, which
/// still has its "Plan" link.
@riverpod
bool workoutSetupOffered(Ref ref) {
  if (!ref.watch(workoutsSupportAvailableProvider)) return false;
  if (ref.watch(workoutSetupDismissalProvider)) return false;
  final data = ref.watch(workoutsControllerProvider);
  final stored = data.value;
  return stored != null && stored.plan.isEmpty && stored.logged.isEmpty;
}

/// Where the workout week reads Apple Health's workouts from, or `null`
/// where there's no Health (macOS, and tests that don't bind it).
///
/// Typed against `health_sync_domain` only. `app/lib/providers.dart` binds
/// it to the app's one `healthKitRepositoryProvider`.
///
/// `keepAlive`: cheap and stateless.
@Riverpod(keepAlive: true)
HealthKitRepository? workoutsHealthKitRepository(Ref ref) => null;
