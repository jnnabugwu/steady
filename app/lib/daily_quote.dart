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
///    **Check the exact wording against the source text before adding it**
///    (Project Gutenberg, Standard Ebooks); cut what can't be confirmed.
///    Proverbs from a language other than English need an old or open
///    translation (Basden's 1920 Igbo, the NLJ's Jamaican), credited to
///    "Jamaican proverb", "Igbo proverb" and so on.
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

  /// Who said it: a person, "Proverb", a place's proverb ("Igbo proverb"),
  /// or "Charles".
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

/// The list, newest last. Grows with releases.
///
/// Each attributed entry was checked against its source on 2026-12-19:
/// Aesop (Jacobs, 1894), Thoreau (*Walden*; *Journal*, 1851), Emerson
/// (*Essays*, *Society and Solitude*), Marcus Aurelius (Long), Seneca
/// (Gummere, Letters 1 and 13), the Dhammapada (Müller, 1881), the Tao Teh
/// King (Legge, 1891), the Jamaican proverbs (National Library of Jamaica,
/// nlj.gov.jm/jamaican-proverbs-2) and the Igbo ones (Basden, *Among the
/// Ibos of Nigeria*, 1920). Charles's lines are ours, and the unattributed
/// proverbs are traditional sayings.
const dailyQuotes = <DailyQuote>[
  DailyQuote('Slow and steady wins the race.', 'Aesop'),
  DailyQuote('One stone at a time.', 'Charles'),
  DailyQuote('A small day still counts.', 'Charles'),
  DailyQuote('While we are postponing, life speeds by.', 'Seneca'),
  DailyQuote(
    'Even by the falling of water-drops a water-pot is filled.',
    'Dhammapada',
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
  DailyQuote('He who is satisfied with his lot is rich.', 'Lao Tzu'),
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
  DailyQuote('A patient man rides a donkey.', 'Jamaican proverb'),
  DailyQuote(
    'Every day’s fishing day, but not every day’s a day to catch fish.',
    'Jamaican proverb',
  ),
  DailyQuote('Rain never falls at one man’s door.', 'Jamaican proverb'),
  DailyQuote(
    'Bail out the water while it reaches only the ankles, '
        'lest it reach the knees.',
    'Igbo proverb',
  ),
  DailyQuote(
    'A small despised pot will boil over and put out the fire.',
    'Igbo proverb',
  ),
];
