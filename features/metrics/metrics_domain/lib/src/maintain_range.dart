/// The calorie calculator's sums (#532): roughly how many calories a day keep
/// someone around their weight. A range, never a target, and nothing here is
/// stored (`docs/technical_decisions.md`, "A calorie calculator").
library;

/// Which of the formula's two versions to use. It was worked out from
/// measurements of women and men, so it has no other.
enum FormulaSex {
  /// The formula's version for women.
  female,

  /// The formula's version for men.
  male,
}

/// How active a usual week is, and what a resting day is multiplied by.
enum UsualWeek {
  /// Mostly sitting.
  mostlySitting(1.2),

  /// Some walking or light exercise.
  someWalking(1.375),

  /// Active on most days.
  activeMostDays(1.55),

  /// Hard exercise or physical work nearly every day.
  veryActive(1.725);

  const UsualWeek(this.factor);

  /// The activity factor.
  final double factor;
}

/// Why there's no range to show.
enum NoRangeReason {
  /// Under [adultAge].
  notAnAdult,

  /// Pregnant or breastfeeding: the formula doesn't cover either.
  pregnantOrBreastfeeding,

  /// Under a BMI of [lowestBmi]. A number to stay there would be bad advice.
  lowWeight,
}

/// The youngest age that gets a range.
const int adultAge = 18;

/// The lowest BMI that gets a range: under it, the WHO and the CDC call an
/// adult underweight.
const double lowestBmi = 18.5;

/// Whether these answers get no range, and why; `null` when they get one.
NoRangeReason? whyNoRange({
  required double weightKg,
  required double heightCm,
  required int age,
  required bool pregnantOrBreastfeeding,
}) {
  if (age < adultAge) return NoRangeReason.notAnAdult;
  if (pregnantOrBreastfeeding) return NoRangeReason.pregnantOrBreastfeeding;
  final meters = heightCm / 100;
  return weightKg / (meters * meters) < lowestBmi
      ? NoRangeReason.lowWeight
      : null;
}

/// Calories a day at rest, from the Mifflin-St Jeor equation (1990,
/// doi:10.1093/ajcn/51.2.241).
double restingCalories({
  required double weightKg,
  required double heightCm,
  required int age,
  required FormulaSex sex,
}) =>
    10 * weightKg +
    6.25 * heightCm -
    5 * age +
    switch (sex) {
      FormulaSex.female => -161,
      FormulaSex.male => 5,
    };

/// The calories a day that would keep someone around their weight: a resting
/// day times how active the week is, 10% either side, to the nearest 50.
///
/// Ask [whyNoRange] first.
({int low, int high}) maintainRange({
  required double weightKg,
  required double heightCm,
  required int age,
  required FormulaSex sex,
  required UsualWeek week,
}) {
  final middle =
      restingCalories(
        weightKg: weightKg,
        heightCm: heightCm,
        age: age,
        sex: sex,
      ) *
      week.factor;
  int toFifty(double calories) => (calories / 50).round() * 50;
  return (low: toFifty(middle * 0.9), high: toFifty(middle * 1.1));
}
