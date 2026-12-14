/// Health sync (iOS only): reading Apple Health's daily totals and weight,
/// and writing a weight or food the person enters.
///
/// Read live and kept in memory only: nothing here writes to the shared,
/// iCloud-synced `DailyMetric` store (App Store guideline 5.1.3(ii)). A
/// weight or food entered in Steady goes to Health itself.
library;

export 'src/health_authorization_status.dart';
export 'src/health_day_totals.dart';
export 'src/health_food_entry.dart';
export 'src/health_kit_repository.dart';
export 'src/health_workout.dart';
export 'src/health_write_failure.dart';
export 'src/health_write_status.dart';
export 'src/weight_trend.dart';
export 'src/weight_unit.dart';
