import 'package:failures/failures.dart';
import 'package:flutter/services.dart';
import 'package:food_log_domain/food_log_domain.dart';

/// The Lock Screen widget's channel name (#234). The iOS side is
/// `SteadyFoodWidget` in `app/ios/Runner/FoodWidgetChannel.swift`; change
/// both together.
const foodWidgetChannelName = 'steady/food_widget';

/// A [FoodWidget] over `steady/food_widget`, iOS only. Thin: which totals,
/// and when, are the caller's.
///
/// Wire format (Dart → iOS):
/// - `save` with `{"day": "yyyy-MM-dd", "kcal": int, "meals": int,
///   "protein"?: double, "carbs"?: double, "fat"?: double}` writes the
///   file and reloads the widget's timelines.
/// - `clear` deletes the file and reloads them.
///
/// Errors are `PlatformChannelFailure`s.
class MethodChannelFoodWidget implements FoodWidget {
  /// Creates it on [channel] (the real one by default).
  MethodChannelFoodWidget({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel(foodWidgetChannelName);

  final MethodChannel _channel;

  @override
  ResultFuture<Unit> save(FoodWidgetTotals totals) => _invoke('save', {
    'day': _dayKey(totals.day),
    'kcal': totals.kcal,
    'meals': totals.meals,
    if (totals.proteinGrams != null) 'protein': totals.proteinGrams,
    if (totals.carbsGrams != null) 'carbs': totals.carbsGrams,
    if (totals.fatGrams != null) 'fat': totals.fatGrams,
  });

  @override
  ResultFuture<Unit> clear() => _invoke('clear', null);

  static String _dayKey(DateTime day) =>
      '${day.year.toString().padLeft(4, '0')}-'
      '${day.month.toString().padLeft(2, '0')}-'
      '${day.day.toString().padLeft(2, '0')}';

  Future<Result<Unit>> _invoke(String method, Object? arguments) async {
    try {
      await _channel.invokeMethod<Object?>(method, arguments);
      return const Ok(unit);
    } on PlatformException catch (e) {
      return Err(
        PlatformChannelFailure(
          'Lock Screen widget: $method failed: ${e.message ?? e.code}',
          code: e.code,
          cause: e,
        ),
      );
    } on MissingPluginException catch (e) {
      return Err(
        PlatformChannelFailure(
          'Lock Screen widget: $method is not available here',
          cause: e,
        ),
      );
    }
  }
}
