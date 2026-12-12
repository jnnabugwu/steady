import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_presentation/src/food_log_copy.dart';

/// A clock time as the food screens print it: "8:10 AM".
String foodTimeLabel(DateTime at) {
  final local = at.toLocal();
  final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
  final minute = local.minute.toString().padLeft(2, '0');
  return '$hour:$minute ${local.hour < 12 ? 'AM' : 'PM'}';
}

/// A meal's day and time, relative to [now]: "Today, 8:10 AM",
/// "Yesterday, 9:30 PM", or "Dec 3, 12:40 PM" for an older one.
String foodDayTimeLabel(DateTime at, {required DateTime now}) {
  final local = at.toLocal();
  final day = DateTime(local.year, local.month, local.day);
  final today = foodDay(now);
  final dayLabel = switch (today.difference(day).inHours) {
    0 => FoodLogCopy.today,
    // Days are 23 to 25 hours long across a clock change.
    >= 23 && <= 25 => FoodLogCopy.yesterday,
    _ => '${_months[local.month - 1]} ${local.day}',
  };
  return '$dayLabel, ${foodTimeLabel(local)}';
}

/// [at]'s local calendar day, at midnight.
DateTime foodDay(DateTime at) {
  final local = at.toLocal();
  return DateTime(local.year, local.month, local.day);
}

/// A number with thousands separators: "1,240".
String foodNumber(num value) {
  final digits = value.round().abs().toString();
  final grouped = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) grouped.write(',');
    grouped.write(digits[i]);
  }
  return '${value < 0 ? '-' : ''}$grouped';
}

/// Calories as a row shows them: "about 180" for an estimate the person
/// hasn't changed, "180" for a number they typed or changed.
String foodKcalLabel(int kcal, {required bool about}) =>
    about ? 'about ${foodNumber(kcal)}' : foodNumber(kcal);

/// Grams as a row shows them: whole grams ("12 g"), or one decimal below
/// 10 when there is one ("2.5 g").
String foodGramsLabel(double grams) {
  final rounded = grams >= 10 || grams == grams.roundToDouble()
      ? grams.round().toString()
      : grams.toStringAsFixed(1);
  return '$rounded g';
}

/// An item's protein, carbs and fat in one line, naming each ("Protein
/// 12 g · Carbs 2 g · Fat 14 g"), leaving out what it doesn't have; `null`
/// when it has none. Every number is labelled, so colour is never the only
/// cue (the 1.2.0 record, item 12).
String? foodMacrosLine({double? protein, double? carbs, double? fat}) {
  final parts = [
    if (protein != null) 'Protein ${foodGramsLabel(protein)}',
    if (carbs != null) 'Carbs ${foodGramsLabel(carbs)}',
    if (fat != null) 'Fat ${foodGramsLabel(fat)}',
  ];
  return parts.isEmpty ? null : parts.join(' · ');
}

/// The meal's total calories, "About 525 cal", over the items that will be
/// saved, or "525 cal" without [about] (numbers read from a label or a
/// product, not estimated). Never compared against anything.
String foodTotalLabel(int kcal, {bool about = true}) =>
    '${about ? 'About' : 'Total'} ${foodNumber(kcal)} cal';

/// An entry's amount and calories in one line: "12 oz · about 190 cal".
String foodEntrySummary(FoodEntry entry) {
  final kcal = '${foodKcalLabel(entry.kcal, about: entry.estimated)} cal';
  final amount = entry.amount;
  return amount == null || amount.trim().isEmpty ? kcal : '$amount · $kcal';
}

/// What a meal taken or described at [at] is called in "Your lunch
/// estimate is ready": by the local hour, breakfast (5–10), lunch (11–15)
/// or dinner (17–21), else "meal". A name for the time, never a judgement.
String foodMealWord(DateTime at) => switch (at.toLocal().hour) {
  >= 5 && < 11 => 'breakfast',
  >= 11 && < 16 => 'lunch',
  >= 17 && < 22 => 'dinner',
  _ => 'meal',
};

/// An estimate's items in a few words: "Scrambled eggs", "Eggs and toast",
/// or "Burrito bowl and 2 more". Empty for none.
String foodItemsSummary(List<EstimatedItem> items) => switch (items) {
  [] => '',
  [final only] => only.name,
  [final first, final second] => '${first.name} and ${_lower(second.name)}',
  [final first, ...final rest] => '${first.name} and ${rest.length} more',
};

String _lower(String name) =>
    name.isEmpty ? name : name[0].toLowerCase() + name.substring(1);

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];
