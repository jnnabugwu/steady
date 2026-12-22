import 'package:failures/failures.dart';
import 'package:food_log_domain/food_log_domain.dart';

/// A [FoodWidget] that records what it was asked, for tests.
class FakeFoodWidget implements FoodWidget {
  /// The totals of each [save], oldest first.
  final saved = <FoodWidgetTotals>[];

  /// How many times [clear] was called.
  int cleared = 0;

  @override
  ResultFuture<Unit> save(FoodWidgetTotals totals) async {
    saved.add(totals);
    return const Ok(unit);
  }

  @override
  ResultFuture<Unit> clear() async {
    cleared++;
    return const Ok(unit);
  }
}
