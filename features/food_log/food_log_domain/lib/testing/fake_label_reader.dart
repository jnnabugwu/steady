import 'dart:async';

import 'package:failures/failures.dart';
import 'package:food_log_domain/food_log_domain.dart';

/// A [LabelReader] that answers from [results] (then [fallback]) and counts
/// how often the camera was opened. Set [held] to keep the next read open
/// until the test completes it.
class FakeLabelReader implements LabelReader {
  /// A fake answering [fallback] once [results] runs out.
  FakeLabelReader({
    this.fallback = const Ok(
      NutritionLabel(
        kcal: 140,
        proteinGrams: 3,
        carbsGrams: 19,
        fatGrams: 7,
        servingSize: '1 bar (35g)',
        servingsPerContainer: 6,
      ),
    ),
  });

  /// The next answers, in order.
  final List<Result<NutritionLabel?>> results = [];

  /// The answer once [results] is empty.
  Result<NutritionLabel?> fallback;

  /// When set, the next read waits for it.
  Completer<Result<NutritionLabel?>>? held;

  /// How many times the camera was opened.
  int opened = 0;

  @override
  ResultFuture<NutritionLabel?> readLabel() async {
    opened++;
    if (held case final hold?) {
      held = null;
      return await hold.future;
    }
    return results.isEmpty ? fallback : results.removeAt(0);
  }
}
