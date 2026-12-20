// The quote of the day (#359): a pure pick by local calendar date, and the
// rules every entry in the bundled list keeps.
import 'package:flutter_test/flutter_test.dart';
import 'package:steady/daily_quote.dart';

void main() {
  const list = [
    DailyQuote('a', 'A'),
    DailyQuote('b', 'B'),
    DailyQuote('c', 'C'),
  ];

  group('quoteFor', () {
    test('is the same all day, whatever the time', () {
      expect(
        quoteFor(DateTime(2026, 12, 19, 0, 1)).text,
        quoteFor(DateTime(2026, 12, 19, 23, 59)).text,
      );
    });

    test('changes from one day to the next', () {
      for (var i = 0; i < 60; i++) {
        final day = DateTime(2026, 12, 19 + i);
        final next = DateTime(2026, 12, 20 + i);
        expect(quoteFor(day), isNot(same(quoteFor(next))));
      }
    });

    test('wraps at the end of the list', () {
      expect(quoteFor(DateTime(2026), quotes: list).text, 'a');
      expect(quoteFor(DateTime(2026, 1, 2), quotes: list).text, 'b');
      expect(quoteFor(DateTime(2026, 1, 3), quotes: list).text, 'c');
      expect(quoteFor(DateTime(2026, 1, 4), quotes: list).text, 'a');
    });

    test('has no gap on a daylight saving day or a leap day', () {
      // US spring forward 2026-03-08, fall back 2026-11-01; 2028-02-29.
      for (final day in [
        DateTime(2026, 3, 8),
        DateTime(2026, 11),
        DateTime(2028, 2, 29),
      ]) {
        final before = DateTime(day.year, day.month, day.day - 1);
        final after = DateTime(day.year, day.month, day.day + 1);
        final i = list.indexOf(quoteFor(day, quotes: list));
        expect(
          quoteFor(before, quotes: list),
          list[(i + list.length - 1) % list.length],
        );
        expect(quoteFor(after, quotes: list), list[(i + 1) % list.length]);
      }
    });

    test('works for dates before the list started', () {
      expect(
        () => quoteFor(DateTime(2025, 6), quotes: list),
        returnsNormally,
      );
    });
  });

  group('dailyQuotes', () {
    test('has no duplicates', () {
      final texts = dailyQuotes.map((q) => q.text.toLowerCase()).toList();
      expect(texts.toSet().length, texts.length);
    });

    test('every entry has text and an author, within the length limit', () {
      for (final q in dailyQuotes) {
        expect(q.text.trim(), isNotEmpty);
        expect(q.author.trim(), isNotEmpty);
        expect(
          q.text.length,
          lessThanOrEqualTo(maxQuoteLength),
          reason: q.text,
        );
        expect(q.text, isNot(startsWith('“')));
      }
    });

    test(
      'keeps to Steady’s tone: nothing about weight, dieting or grinding',
      () {
        final banned = RegExp(
          r'\b(weight|diet|calorie|fat|skinny|burn|streak|grind|hustle|'
          r'no excuses|earn)\b',
          caseSensitive: false,
        );
        for (final q in dailyQuotes) {
          expect(banned.hasMatch(q.text), isFalse, reason: q.text);
        }
      },
    );
  });
}
