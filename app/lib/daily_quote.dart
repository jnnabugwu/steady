/// The quote of the day Charles says on Today (#359).
///
/// A bundled list, never fetched and never stored: [quoteFor] is a pure
/// function of the local calendar date, so the same quote shows all day, on
/// every launch, and it changes at local midnight with Today's other
/// date-keyed cards. Nothing leaves the phone, so there is no privacy
/// change (`docs/PRIVACY.md`).
///
/// **Adding one** (it ships with the release):
/// 1. Public domain only: the author's own words in a public-domain
///    translation (Gummere's Seneca, Long's Marcus Aurelius, Müller's
///    Dhammapada), a proverb, or a line in Charles's voice (author
///    `Charles`). Not Wikiquote (CC BY-SA) and not a modern translation.
/// 2. Keep the tone calm (CLAUDE.md §1). Nothing about weight, dieting,
///    earning food, "no excuses", streaks or grinding.
/// 3. Add it at the **end**. The day's quote is picked by index, so
///    inserting earlier moves every later day's quote.
/// 4. At most [maxQuoteLength] characters, so it fits Charles's column in
///    three lines (a test checks it).
library;

/// One quote and who said it.
class DailyQuote {
  /// Creates a quote.
  const DailyQuote(this.text, this.author);

  /// What was said, without quotation marks.
  final String text;

  /// Who said it: a person, "Proverb", or "Charles".
  final String author;
}

/// The longest a quote may be, in characters.
const maxQuoteLength = 90;

/// Charles's sign-off once tonight's check-in is saved.
const checkInSignOff = 'Steadily stacking days.';

/// The quote for [day]'s local calendar date.
///
/// Counts whole calendar days from a fixed date in UTC, so a daylight
/// saving change never skips or repeats a quote, and the time of day is
/// ignored.
DailyQuote quoteFor(DateTime day, {List<DailyQuote> quotes = dailyQuotes}) {
  final days = DateTime.utc(
    day.year,
    day.month,
    day.day,
  ).difference(_epoch).inDays;
  return quotes[days % quotes.length];
}

final _epoch = DateTime.utc(2026);

/// The list, newest last. Grows with releases; every entry is checked by
/// hand.
const dailyQuotes = <DailyQuote>[
  DailyQuote('Slow and steady wins the race.', 'Aesop'),
  DailyQuote('One stone at a time.', 'Charles'),
  DailyQuote(
    'A journey of a thousand miles begins with a single step.',
    'Lao Tzu',
  ),
  DailyQuote('Little by little does the trick.', 'Aesop'),
  DailyQuote('A small day still counts.', 'Charles'),
  DailyQuote('While we are postponing, life speeds by.', 'Seneca'),
  DailyQuote(
    'Even a water-pot is filled by the falling of drops.',
    'Dhammapada',
  ),
  DailyQuote(
    'Finish every day and be done with it. You have done what you could.',
    'Emerson',
  ),
  DailyQuote('Rest is part of the walk.', 'Charles'),
  DailyQuote(
    'The question is not what you look at, but what you see.',
    'Thoreau',
  ),
  DailyQuote('Well begun is half done.', 'Proverb'),
  DailyQuote('Do the thing, and you shall have the power.', 'Emerson'),
  DailyQuote('No rush. I’ll wait here.', 'Charles'),
  DailyQuote('We suffer more often in imagination than in reality.', 'Seneca'),
  DailyQuote('Simplify, simplify.', 'Thoreau'),
  DailyQuote('Rome wasn’t built in a day.', 'Proverb'),
  DailyQuote('Showing up counts, even on a quiet day.', 'Charles'),
  DailyQuote('Things do not change; we change.', 'Thoreau'),
  DailyQuote('Nothing great was ever achieved without enthusiasm.', 'Emerson'),
  DailyQuote('Today’s stone is enough for today.', 'Charles'),
  DailyQuote('Fall seven times, stand up eight.', 'Proverb'),
  DailyQuote('Nothing can bring you peace but yourself.', 'Emerson'),
  DailyQuote('Even my shell took a while to grow.', 'Charles'),
  DailyQuote('He who knows he has enough is rich.', 'Lao Tzu'),
  DailyQuote('Live in each season as it passes.', 'Thoreau'),
  DailyQuote('Some days are light stones. Stack them anyway.', 'Charles'),
  DailyQuote(
    'Write it on your heart that every day is the best day in the year.',
    'Emerson',
  ),
  DailyQuote('Many drops make a flood.', 'Proverb'),
  DailyQuote('I’ve never been in a hurry, and I’ve always arrived.', 'Charles'),
  DailyQuote('Not till we are lost do we begin to find ourselves.', 'Thoreau'),
  DailyQuote('The soul is dyed by the thoughts.', 'Marcus Aurelius'),
  DailyQuote('The path is long. That’s why we take it slowly.', 'Charles'),
  DailyQuote('A stitch in time saves nine.', 'Proverb'),
  DailyQuote('Quiet days stack too.', 'Charles'),
];
