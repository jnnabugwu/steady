import 'package:checkin_presentation/src/check_in_format.dart';
import 'package:checkin_presentation/src/date_labels.dart';
import 'package:checkin_presentation/src/week_card_data.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// The week share card, drawn around the cairn (Pass 02, §10): the Steady
/// wordmark, the week's dates and a one-line summary over the screen's teal
/// glow, then the week's [CairnWeek] stack as the hero inside a glass card,
/// with its [CairnLegend] below.
///
/// Every day checked in is a boulder, whatever happened (product doc §1: no
/// shame visuals, the stack never falls). A day with no check-in is only a
/// faint place in the stack.
///
/// Calories and steps appear only when [showNumbers] is `true`, each beside
/// its own day's stone; the share flow keeps it off unless the user opts in
/// for that share.
///
/// Pure and data-driven, so any screen can host it (today the check-in
/// screen's share dialog; later a week view). It needs a `ShadcnApp`
/// ancestor for the glass card's theme. Lay it out at exactly
/// [logicalSize] and render it at [pixelRatio] so the PNG is 1080×1350
/// whatever the device's own pixel ratio. It renders settled: the cairn's
/// drop-in only plays when a day's status changes on a live widget, never
/// on a first build.
class WeekCard extends StatelessWidget {
  /// Creates the card for [data].
  const WeekCard({
    required this.data,
    this.showNumbers = false,
    this.promised = false,
    super.key,
  });

  /// The card's fixed layout size, 4:5 portrait.
  static const logicalSize = Size(360, 450);

  /// Render scale for the shared PNG: 360×450 logical → 1080×1350 pixels
  /// (≈5.8 MB decoded RGBA). Fixed, not the device's pixel ratio, so a
  /// large Mac display doesn't produce an oversized image.
  static const pixelRatio = 3.0;

  /// The week to show.
  final WeekCardData data;

  /// Whether the week had a promise: the summary says how many days it was
  /// kept. The promise itself is never on this card.
  final bool promised;

  /// Whether to show each day's calories eaten and steps.
  final bool showNumbers;

  @override
  Widget build(BuildContext context) =>
      SteadyAlwaysDark(child: Builder(builder: _card));

  Widget _card(BuildContext context) {
    final first = data.days.first.date;
    final last = data.days.last.date;
    final cairnDays = [
      for (final day in data.days)
        CairnDay(
          label: weekdayLetter(day.date),
          fullName: fullWeekday(day.date),
          status: day.status,
        ),
    ];
    final numbers = showNumbers
        ? [for (final day in data.days) _numbersFor(context, day)]
        : const <List<_Number>>[];
    final hasNumbers = numbers.any((n) => n.isNotEmpty);
    final cairn = CairnWeek(
      key: const Key('weekCardCairn'),
      days: cairnDays,
      promised: promised,
      seed: boulderSeed(first),
    );

    return ClipRect(
      child: ColoredBox(
        color: context.steadyColors.bgScreen,
        child: Stack(
          children: [
            // The Pass 02 screen's teal glow, top left.
            Positioned(
              left: -80,
              top: -150,
              width: 400,
              height: 340,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    colors: [
                      context.steadyColors.glow,
                      context.steadyColors.glow.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('STEADY', style: _wordmark(context), maxLines: 1),
                  const SizedBox(height: 18),
                  Text(
                    '${_dayAndDate(first)} – ${_dayAndDate(last)}',
                    style: _dateLine(context),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    headline(data, promised: promised),
                    style: _headline(context),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: GlassCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 14,
                        children: [
                          Expanded(
                            child: SizedBox.expand(
                              // Tight, so FittedBox scales the stack up: the
                              // hero. With numbers beside the stones it
                              // scales as one, so each day's numbers stay
                              // level with its stone.
                              child: FittedBox(
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    cairn,
                                    if (hasNumbers) ...[
                                      const SizedBox(width: 12),
                                      _NumbersColumn(
                                        numbers: numbers,
                                        rowHeight: cairn.rowHeight,
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ),
                          CairnLegend(days: cairnDays, promised: promised),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The one-line summary under the dates, e.g. "5 of 6 days went
  /// well", out of days checked in. A "Not today" counts as checked in, not
  /// as a failure. In a week with a
  /// promise, the days it was kept ([weekHeadline]).
  static String headline(WeekCardData data, {bool promised = false}) =>
      weekHeadline(data.days.map((d) => d.status), promised: promised) ??
      'A fresh week';

  static List<_Number> _numbersFor(BuildContext context, WeekCardDay day) {
    final calories = day.caloriesEaten;
    final steps = day.steps;
    return [
      if (calories != null)
        _Number(
          '${_thousands(calories)} cal',
          context.steadyColors.caloriesEaten,
        ),
      if (steps != null)
        _Number('${_thousands(steps)} steps', context.steadyColors.steps),
    ];
  }

  static TextStyle _wordmark(BuildContext context) => TextStyle(
    fontFamily: SteadyType.fontFamily,
    fontFamilyFallback: SteadyType.fontFamilyFallback,
    fontSize: 13,
    fontWeight: FontWeight.w700,
    letterSpacing: 2.6,
    color: context.steadyColors.accentTeal,
  );

  /// The artboard's date line above the screen title.
  static TextStyle _dateLine(BuildContext context) => TextStyle(
    fontFamily: SteadyType.fontFamily,
    fontFamilyFallback: SteadyType.fontFamilyFallback,
    fontSize: 13,
    fontWeight: FontWeight.w500,
    color: context.steadyColors.accentTealHover,
  );

  static TextStyle _headline(BuildContext context) =>
      context.steadyType.headline.copyWith(fontSize: 28);

  /// E.g. "Fri Oct 16": the card's date range, without a comma.
  static String _dayAndDate(DateTime date) =>
      '${shortWeekday(date)} ${shortMonth(date)} ${date.day}';

  /// `1850` → `1,850`.
  static String _thousands(int n) {
    final digits = n.abs().toString();
    final buffer = StringBuffer(n < 0 ? '-' : '');
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }
}

/// One opt-in number beside a stone.
class _Number {
  const _Number(this.text, this.color);

  final String text;
  final Color color;
}

/// Each day's opt-in numbers, one row per stone, in the cairn's own rows
/// ([CairnWeek.rowHeight], first day at the bottom) so a row sits level with
/// its day's stone. A day
/// with no numbers keeps an empty row; nothing is invented for it.
class _NumbersColumn extends StatelessWidget {
  const _NumbersColumn({required this.numbers, required this.rowHeight});

  final List<List<_Number>> numbers;
  final double Function(int index) rowHeight;

  static TextStyle _style(BuildContext context) => context.steadyType.eyebrow
      .copyWith(fontSize: 10, height: 1, letterSpacing: 0.2);

  @override
  Widget build(BuildContext context) => SizedBox(
    height: CairnWeek.stackHeight,
    child: Column(
      mainAxisAlignment: MainAxisAlignment.end,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = numbers.length - 1; i >= 0; i--)
          SizedBox(
            key: Key('weekCardNumbers_$i'),
            height: rowHeight(i),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final (j, number) in numbers[i].indexed) ...[
                  if (j > 0) Text(' · ', style: _style(context)),
                  Text(
                    number.text,
                    style: _style(context).copyWith(color: number.color),
                    maxLines: 1,
                    softWrap: false,
                  ),
                ],
              ],
            ),
          ),
      ],
    ),
  );
}
