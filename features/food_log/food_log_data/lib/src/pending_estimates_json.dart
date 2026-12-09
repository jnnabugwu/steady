import 'package:food_log_domain/food_log_domain.dart';

/// The `pending_estimates.json` format's version. A file with another
/// version reads as empty (a meal waits at most a day, so nothing is
/// migrated).
const int pendingEstimatesFileVersion = 1;

/// [meals] as the file's JSON:
///
/// ```json
/// {"version": 1, "pending": [{
///   "id": "…", "createdAt": "2026-12-08T18:30:00.000Z",
///   "kind": "photo" | "described", "locale": "en-US", "text": "…"?,
///   "state": "estimating" | "ready",
///   "estimate": {"notFood": false, "items": [{"name", "amount"?, "kcal",
///     "proteinG"?, "carbsG"?, "fatG"?, "confidence"}]}?
/// }]}
/// ```
///
/// Times are UTC. Its own format, not the proxy's: the file outlives
/// nothing but a day, and stays readable if the wire changes.
Map<String, Object?> encodePendingEstimatesFile(List<PendingEstimate> meals) =>
    {
      'version': pendingEstimatesFileVersion,
      'pending': [for (final meal in meals) _encodeMeal(meal)],
    };

Map<String, Object?> _encodeMeal(PendingEstimate meal) => {
  'id': meal.id,
  'createdAt': meal.createdAt.toUtc().toIso8601String(),
  'kind': meal.kind.name,
  'locale': meal.locale,
  if (meal.text != null) 'text': meal.text,
  'state': meal.state.name,
  if (meal.estimate case final estimate?)
    'estimate': {
      'notFood': estimate.notFood,
      'items': [
        for (final item in estimate.items)
          {
            'name': item.name,
            if (item.amount != null) 'amount': item.amount,
            'kcal': item.kcal,
            if (item.proteinGrams != null) 'proteinG': item.proteinGrams,
            if (item.carbsGrams != null) 'carbsG': item.carbsGrams,
            if (item.fatGrams != null) 'fatG': item.fatGrams,
            'confidence': item.confidence.name,
          },
      ],
    },
};

/// The meals in [json], the file's decoded contents. Throws a
/// [FormatException] for anything that isn't the shape
/// [encodePendingEstimatesFile] writes (another version included): the
/// caller reads that as an empty store.
List<PendingEstimate> decodePendingEstimatesFile(Object? json) {
  if (json case {
    'version': pendingEstimatesFileVersion,
    'pending': final List<Object?> pending,
  }) {
    return [for (final meal in pending) _decodeMeal(meal)];
  }
  throw const FormatException('Not a pending estimates file');
}

PendingEstimate _decodeMeal(Object? json) {
  if (json case {
    'id': final String id,
    'createdAt': final String createdAt,
    'kind': final String kind,
    'locale': final String locale,
    'state': final String state,
  }) {
    final map = json as Map<String, Object?>;
    final text = map['text'];
    if (text != null && text is! String) {
      throw const FormatException('A pending meal’s text must be a string');
    }
    final meal = PendingEstimate(
      id: id,
      createdAt: DateTime.parse(createdAt),
      kind: _byName(FoodEstimateKind.values, kind),
      locale: locale,
      state: _byName(PendingEstimateState.values, state),
      text: text as String?,
      estimate: switch (map['estimate']) {
        null => null,
        final estimate => _decodeEstimate(estimate),
      },
    );
    if (meal.state.isTerminal) {
      throw const FormatException('Only waiting meals are stored');
    }
    if (meal.state == PendingEstimateState.ready && meal.estimate == null) {
      throw const FormatException('A ready meal needs its estimate');
    }
    return meal;
  }
  throw const FormatException('Not a pending meal');
}

FoodEstimate _decodeEstimate(Object? json) {
  if (json case {
    'notFood': final bool notFood,
    'items': final List<Object?> items,
  }) {
    return FoodEstimate(
      notFood: notFood,
      items: [for (final item in items) _decodeItem(item)],
    );
  }
  throw const FormatException('Not an estimate');
}

EstimatedItem _decodeItem(Object? json) {
  if (json case {
    'name': final String name,
    'kcal': final int kcal,
    'confidence': final String confidence,
  }) {
    final map = json as Map<String, Object?>;
    return EstimatedItem(
      name: name,
      amount: _optional<String>(map, 'amount'),
      kcal: kcal,
      proteinGrams: _optional<int>(map, 'proteinG'),
      carbsGrams: _optional<int>(map, 'carbsG'),
      fatGrams: _optional<int>(map, 'fatG'),
      confidence: _byName(EstimateConfidence.values, confidence),
    );
  }
  throw const FormatException('Not an estimated item');
}

T? _optional<T extends Object>(Map<String, Object?> map, String key) {
  final value = map[key];
  if (value == null || value is T) return value as T?;
  throw FormatException('$key has the wrong type');
}

T _byName<T extends Enum>(List<T> values, String name) {
  for (final value in values) {
    if (value.name == name) return value;
  }
  throw FormatException('Unknown value: $name');
}
