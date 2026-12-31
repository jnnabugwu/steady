import 'package:failures/failures.dart';
import 'package:health_sync_domain/src/health_authorization_status.dart';
import 'package:health_sync_domain/src/health_day_totals.dart';
import 'package:health_sync_domain/src/health_food_entry.dart';
import 'package:health_sync_domain/src/health_workout.dart';
import 'package:health_sync_domain/src/health_write_failure.dart';
import 'package:health_sync_domain/src/health_write_status.dart';
import 'package:health_sync_domain/src/weight_unit.dart';

/// What [HealthKitRepository.dailyHistory] reads. The name is the channel's
/// wire value, so don't rename one.
enum HealthHistoryKind {
  /// Steps.
  steps,

  /// Active and resting energy.
  burned,

  /// Dietary energy, Steady's own and other apps'.
  eaten,
}

/// One day's latest weigh-in, in kilograms. `day` is a local midnight.
typedef HealthWeighIn = ({DateTime day, double kg});

/// Reads daily totals from Apple Health, and writes two things to it: a
/// weight the person enters in Steady ([saveWeight]) and the food they log
/// in Steady ([saveFoodEntries]). Nothing else is ever written to Health,
/// and nothing is written without one of those two calls: asking for
/// permission and reading never write.
///
/// iOS only: nothing on macOS implements this, and the Mac has no Health
/// data. What it returns is shown live and kept in memory only; it is never
/// written to the iCloud-synced `DailyMetric` store (App Store guideline
/// 5.1.3(ii)).
abstract class HealthKitRepository {
  /// Whether Health is available on this device at all.
  ResultFuture<bool> isAvailable();

  /// Whether the read-permission sheet has been shown yet. See
  /// [HealthAuthorizationStatus] for why that's all HealthKit says.
  ResultFuture<HealthAuthorizationStatus> authorizationStatus();

  /// Shows the read-permission sheet for step count, active energy, basal
  /// energy, weight, dietary energy and workouts, if it hasn't been shown
  /// for all six already (iOS shows it at most once per type; after that
  /// this returns at once).
  ///
  /// `Ok` means the request completed, not that the user allowed anything.
  ResultFuture<Unit> requestAuthorization();

  /// Shows the permission sheet for reading workouts only, if it hasn't been
  /// shown for them; otherwise returns at once. For people who allowed the
  /// other types before workouts were read: [requestAuthorization] asks for
  /// workouts too, but iOS shows a type's sheet at most once, so this asks
  /// for the new type on its own. Never asks for anything else.
  ///
  /// `Ok` means the request completed, not that the person allowed it
  /// (HealthKit never says whether read access was granted).
  ResultFuture<Unit> requestWorkoutAccess();

  /// The workouts that started from [start] up to [end] (instants, not
  /// calendar days), oldest first, read live from Health. Every workout
  /// comes back: a type Steady has no name for is `other`
  /// ([otherWorkoutType]). `Err(ValidationFailure)` if [start] is after
  /// [end].
  ///
  /// An empty list is ambiguous, like a `null` in [dailyTotals]: no
  /// workouts, or read access the person didn't allow.
  ResultFuture<List<HealthWorkout>> workoutsBetween(
    DateTime start,
    DateTime end,
  );

  /// Each workout type recorded from [since] until now, with its count,
  /// most recorded first (ties by code). The plan's links and onboarding's
  /// suggestions come from it. Empty when none, or when access wasn't
  /// allowed (see [workoutsBetween]).
  ResultFuture<List<RecordedWorkoutType>> recordedWorkoutTypes({
    required DateTime since,
  });

  /// One [HealthDayTotals] per local calendar day from [start] to [end],
  /// inclusive (both are converted to local time, then reduced to their
  /// calendar day), sorted by date. A day with no samples still has a row,
  /// with `null` values. `Err(ValidationFailure)` if [start] is after
  /// [end], or either is outside the years 0000 to 9999.
  ///
  /// A `null` value is ambiguous: no samples that day, read access the user
  /// didn't allow (HealthKit doesn't say which), or, for weight and what was
  /// eaten, a permission sheet not shown yet. Don't present it as "nothing
  /// recorded" unless the same type has a value elsewhere in the range.
  ///
  /// What was eaten is split by source: Steady's own entries and every
  /// other app's (see [HealthDayTotals.caloriesEatenWith] for the rule that
  /// combines them with a PDF import). Steady's own are readable once it may
  /// write them, even without read access (HealthKit always lets an app
  /// read what it wrote).
  ResultFuture<List<HealthDayTotals>> dailyTotals(DateTime start, DateTime end);

  /// The days from [start] to [end] (inclusive, local calendar days) that
  /// have a value for [kind], oldest first, with only [kind]'s fields set:
  /// the same values as [dailyTotals], without reading every other type for
  /// a year or more of days. A `null` [start] is the first day Health has.
  /// `Err(ValidationFailure)` as [dailyTotals].
  ///
  /// An empty list is ambiguous, like [weighIns]'.
  ResultFuture<List<HealthDayTotals>> dailyHistory(
    HealthHistoryKind kind, {
    required DateTime? start,
    required DateTime end,
  });

  /// Every day with a weight in Health, oldest first, each with its latest
  /// reading: the same reading as [dailyTotals]' `weightKg`, without
  /// reading the other types for years of days.
  ///
  /// An empty list is ambiguous: no weigh-ins, read access the person didn't
  /// allow, or a permission sheet not shown yet.
  ResultFuture<List<HealthWeighIn>> weighIns();

  /// The unit the Health app shows weight in, so Steady shows the same.
  /// Fails until the permission sheet has been shown.
  ResultFuture<WeightUnit> preferredWeightUnit();

  /// Whether Steady may write weight to Health. Asking to write is separate
  /// from asking to read: [requestAuthorization] never asks to write.
  ///
  /// `denied` doesn't mean the person was asked: iOS 27 answers `denied`
  /// before the sheet was ever shown. Call [requestWeightWriteAccess] for
  /// anything but `allowed`; it shows the sheet only if it wasn't answered.
  ResultFuture<HealthWriteStatus> weightWriteStatus();

  /// Shows the permission sheet asking to write weight, and to read weight
  /// so the saved reading shows, if writing weight hasn't been asked about
  /// yet; otherwise returns at once. Never asks to read the other types:
  /// that's [requestAuthorization].
  ///
  /// `Ok` means the request completed; read [weightWriteStatus] for what the
  /// person chose.
  ResultFuture<Unit> requestWeightWriteAccess();

  /// Saves a weight of [kilograms], measured at [at], to Health as a body
  /// mass sample marked as entered by hand. It's written to Health only,
  /// never to Steady's iCloud-synced store (App Store 5.1.3(ii)).
  ///
  /// An `Err` with a [HealthWriteDeniedFailure] when writing weight isn't
  /// allowed, `Err(ValidationFailure)` for a weight that isn't above 0 and
  /// below 1,000 kg.
  ResultFuture<Unit> saveWeight({
    required double kilograms,
    required DateTime at,
  });

  /// Whether Steady may write food to Health: `notDetermined` while any of
  /// dietary energy, protein, carbohydrates and fat hasn't been asked about.
  /// Otherwise `allowed` when it may write dietary energy (each macro is
  /// written only where it's allowed too), `denied` when dietary energy is
  /// off.
  ///
  /// As with [weightWriteStatus], `denied` doesn't mean the person was
  /// asked: iOS 27 can answer `denied` before the sheet was ever shown.
  /// Call [requestFoodWriteAccess] for anything but `allowed`; it shows the
  /// sheet only if it wasn't answered.
  ResultFuture<HealthWriteStatus> foodWriteStatus();

  /// Shows the permission sheet asking to write dietary energy, protein,
  /// carbohydrates and fat, all four together, and to read them so the
  /// saved food shows, if any hasn't been asked about yet; otherwise
  /// HealthKit returns at once without showing anything. Called from a save
  /// while writing isn't allowed, never at launch. Never asks for the other
  /// types: that's [requestAuthorization].
  ///
  /// `Ok` means the request completed; read [foodWriteStatus] for what the
  /// person chose.
  ResultFuture<Unit> requestFoodWriteAccess();

  /// Saves [entries] to Health, each as a dietary energy sample plus one
  /// sample per macro it has, every one carrying its entry and meal ids,
  /// `HKMetadataKeyWasUserEntered` and, for an estimate, `SteadyEstimated`.
  /// Written to Health only, never to Steady's own storage (5.1.3(ii)).
  ///
  /// An entry whose `entryId` is already in Health replaces it: its new
  /// samples are saved first, then its old ones removed, so an edit can
  /// leave a duplicate but never lose the entry. An old sample of a macro
  /// Steady may no longer write can't be removed (HealthKit won't delete
  /// it) and stays in Health, but [steadyFoodEntries] never reads it back
  /// as part of the edited entry.
  ///
  /// `Err(ValidationFailure)` without writing anything when any entry fails
  /// [validateHealthFoodEntries]; [HealthWriteDeniedFailure] when writing
  /// dietary energy isn't allowed; [HealthWriteFailure] when Health refused
  /// the save.
  ResultFuture<Unit> saveFoodEntries(List<HealthFoodEntry> entries);

  /// Removes the samples of the entries Steady wrote with these ids, of
  /// every type Steady may still write: all four, unless the person turned
  /// a macro off since it was saved. HealthKit won't let an app delete a
  /// type it may not write, so such a macro sample stays in Health (the
  /// Health app can delete it); the entry itself, its dietary energy, is
  /// gone, so [steadyFoodEntries] no longer returns it. Ids with nothing in
  /// Health are ignored. HealthKit only lets an app delete its own samples,
  /// so nothing another app wrote is touched.
  ///
  /// [HealthWriteDeniedFailure] when writing dietary energy isn't allowed
  /// (deleting needs the same permission); [HealthWriteFailure] when Health
  /// refused the delete.
  ResultFuture<Unit> deleteFoodEntries(Set<String> entryIds);

  /// The food entries Steady wrote on [day]'s local calendar day, read back
  /// from Health (only Steady's own samples, by source), oldest first. An
  /// entry the person deleted in the Health app is gone here too; one whose
  /// dietary energy sample was deleted there is left out.
  ResultFuture<List<HealthFoodEntry>> steadyFoodEntries(DateTime day);

  /// The food entries Steady wrote from [start]'s local calendar day to
  /// [end]'s, inclusive, read back from Health like [steadyFoodEntries]
  /// (only Steady's own samples), oldest first. One query for the range,
  /// for the + sheet's recent foods (#237).
  ///
  /// `Err(ValidationFailure)` if [start]'s day is after [end]'s, or either
  /// is outside the years 0000 to 9999.
  ResultFuture<List<HealthFoodEntry>> steadyFoodEntriesBetween(
    DateTime start,
    DateTime end,
  );

  /// Whether Health holds any food entry Steady wrote, on any day: a
  /// dietary energy sample of Steady's own (by source) with an entry id.
  /// One the person deleted in the Health app doesn't count. Before food
  /// was ever asked about there's none, so `false`, not an error.
  ResultFuture<bool> hasSteadyFoodEntries();
}
