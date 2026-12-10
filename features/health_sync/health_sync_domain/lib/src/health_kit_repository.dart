import 'package:failures/failures.dart';
import 'package:health_sync_domain/src/health_authorization_status.dart';
import 'package:health_sync_domain/src/health_day_totals.dart';
import 'package:health_sync_domain/src/health_write_failure.dart';
import 'package:health_sync_domain/src/health_write_status.dart';
import 'package:health_sync_domain/src/weight_unit.dart';

/// Reads daily totals from Apple Health, and writes one thing to it: a
/// weight the person enters in Steady ([saveWeight]). Nothing else is ever
/// written to Health.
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
  /// energy, weight and dietary energy, if it hasn't been shown for all five
  /// already (iOS shows it at most once per type; after that this returns
  /// at once).
  ///
  /// `Ok` means the request completed, not that the user allowed anything.
  ResultFuture<Unit> requestAuthorization();

  /// One [HealthDayTotals] per local calendar day from [start] to [end],
  /// inclusive (both are converted to local time, then reduced to their
  /// calendar day), sorted by date. A day with no samples still has a row,
  /// with `null` values. `Err(ValidationFailure)` if [start] is after
  /// [end], or either is outside the years 0000 to 9999.
  ///
  /// A `null` value is ambiguous: no samples that day, read access the user
  /// didn't allow (HealthKit doesn't say which), or, for weight and calories
  /// eaten, a permission sheet not shown yet. Don't present it as "nothing
  /// recorded" unless the same type has a value elsewhere in the range.
  ResultFuture<List<HealthDayTotals>> dailyTotals(DateTime start, DateTime end);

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
}
