import 'package:checkin_domain/checkin_domain.dart';
import 'package:checkin_presentation/src/check_in_controller.dart';
import 'package:checkin_presentation/src/check_in_format.dart';
import 'package:checkin_presentation/src/date_labels.dart';
import 'package:checkin_presentation/src/providers.dart';
import 'package:checkin_presentation/src/week_card_controller.dart';
import 'package:checkin_presentation/src/week_card_data.dart';
import 'package:checkin_presentation/src/week_promise_controller.dart';
import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// The week card (Pass 02 "Native Glass", artboard A2): the [CairnWeek]
/// for the Friday–Thursday week [date] falls in, its headline ("5 of 6
/// days logged") and a [CairnLegend] with a count per status.
///
/// Each day's calories eaten sit beside its stone: [liveCaloriesEaten]'s
/// value when it has one, else the stored row's (a Cal AI PDF import), plus
/// [addedCaloriesEaten]'s. On the iPhone the app passes Apple Health's:
/// other apps' as the live value (#138) and the food logged in Steady as the
/// added one (#199), so the cairn agrees with Today's tiles
/// (`HealthDayTotals.caloriesEatenWith`); this package never reads Health
/// itself.
///
/// Reads the week through `weekCardControllerProvider(weekCardStart(day))`,
/// the share card's data path, so the cairn and the share card agree. The
/// day's own stone comes from `checkInControllerProvider(day)`, the fresher
/// source: it changes the moment a check-in is logged, before the week
/// re-reads. Today (the cairn's top stone) is read from
/// [checkInTodayProvider].
///
/// A [GlassCard] with no outer padding, so a host screen lays it out: the
/// check-in screen and the app's Today screen both do.
///
/// With [onShare], a small "Share" button, the same as Today's week card's,
/// sits under the cairn once the week has loaded; the check-in screen opens
/// the share card from it (CLAUDE.md §5: the feature only reports the
/// tap). The cairn itself is [CairnWeekSummary], which the Story card shows
/// too.
class CairnWeekCard extends ConsumerWidget {
  /// Creates the week card for the week [date] falls in.
  const CairnWeekCard({
    required this.date,
    this.liveCaloriesEaten = const {},
    this.addedCaloriesEaten = const {},
    this.onShare,
    super.key,
  });

  /// A day of the week to show; normalized to midnight. Its stone follows
  /// that day's check-in.
  final DateTime date;

  /// Calories eaten from a live source, keyed by local midnight, that win
  /// over the stored values: other apps' in Apple Health on the iPhone.
  /// Shown only, never written. Empty by default (the Mac, the check-in
  /// screen).
  final Map<DateTime, int> liveCaloriesEaten;

  /// Calories eaten, keyed by local midnight, added to the day's live or
  /// stored value: the food logged in Steady, read back from Apple Health on
  /// the iPhone. Shown only, never written. Empty by default.
  final Map<DateTime, int> addedCaloriesEaten;

  /// "Share" tapped, or `null` for no Share button.
  final VoidCallback? onShare;

  /// The cairn's letters and stones: CairnWeek's default width.
  static const double _cairnWidth = 150;

  /// Whether a live value gives a day of the week starting [weekStart]
  /// calories eaten.
  bool _liveCaloriesThisWeek(DateTime weekStart) {
    final end = weekStart.add(const Duration(days: DateTime.daysPerWeek));
    return [
      ...liveCaloriesEaten.keys,
      ...addedCaloriesEaten.keys,
    ].any((d) => !d.isBefore(weekStart) && d.isBefore(end));
  }

  /// The cairn's height: 7 stones and 6 gaps, so the loading and error
  /// states don't make the card jump when the week arrives.
  static const double _cairnHeight =
      CairnStone.height * DateTime.daysPerWeek +
      CairnWeek.stoneGap * (DateTime.daysPerWeek - 1);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final day = DateTime(date.year, date.month, date.day);
    final checkIn = ref.watch(checkInControllerProvider(day));
    // One range read keyed on the normalized week start.
    final weekStart = weekCardStart(day);
    final week = ref.watch(weekCardControllerProvider(weekStart));
    final today = ref.watch(checkInTodayProvider);

    final cairn = SteadyLoading(
      loading: week.isLoading,
      label: 'Loading your week',
      barOffset: SteadyLoading.barOffsetInPadding(16),
      skeleton: _CairnSkeleton(
        height: _cairnHeight,
        // The calories column shows when any day has calories eaten. Only
        // the live ones are known before the read, so a week whose
        // calories come from a PDF import alone still widens the cairn
        // when it arrives (the text beside it moves right; the height
        // holds).
        cairnWidth: _liveCaloriesThisWeek(weekStart)
            ? _cairnWidth + CairnWeek.caloriesWidth
            : _cairnWidth,
      ),
      // Error first: a failed re-read must not keep showing the old week
      // as if it were current.
      child: switch (week) {
        AsyncValue(:final error?) => SizedBox(
          height: _cairnHeight,
          child: Center(
            child: Text(
              error is Failure
                  ? "Couldn't load this week: ${error.message}"
                  : "Couldn't load this week.",
              textAlign: TextAlign.center,
              style: context.steadyType.body,
            ),
          ),
        ),
        AsyncValue(:final value?) => _cairn(
          day,
          today,
          value,
          checkIn,
          promised: ref.watch(weekPromiseProvider(weekStart)) != null,
        ),
        _ => null,
      },
    );
    final share = onShare;
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      // The skeleton while the week is first read; a re-read keeps the
      // cairn and shows only the bar (docs/ux_practices.md, "Loading").
      child: share == null || week is! AsyncData<WeekCardData>
          ? cairn
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                cairn,
                // The same Share as Today's week card (TodayWeekCard): a
                // small outlined button under the cairn, on the left.
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerLeft,
                  child: SizedBox(
                    height: 44,
                    child: OutlineButton(
                      key: const Key('cairnWeekShareButton'),
                      onPressed: share,
                      leading: const Icon(LucideIcons.share, size: 16),
                      child: const Text('Share'),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _cairn(
    DateTime day,
    DateTime today,
    WeekCardData data,
    AsyncValue<CheckInStatus?> checkIn, {
    required bool promised,
  }) {
    // The day's controller is the fresher source for [day]. Its last saved
    // status counts while a write is in flight or after one failed, the
    // same value the check-in card shows.
    final saved = checkIn.value;
    return CairnWeekSummary(
      data: data,
      today: today,
      day: day,
      dayStatus: checkIn.hasValue
          ? (value: saved == null ? null : loggingStatusFor(saved))
          : null,
      liveCaloriesEaten: liveCaloriesEaten,
      addedCaloriesEaten: addedCaloriesEaten,
      promised: promised,
    );
  }
}

/// The week's [CairnWeek] beside its eyebrow ("This week · Fri–Thu"), its
/// headline ("5 of 5 days went well") and its [CairnLegend]: what
/// [CairnWeekCard] shows inside its glass card, and what the app's Story
/// share card shows. Reads no providers; the caller passes the week.
class CairnWeekSummary extends StatelessWidget {
  /// Creates the summary of the week in [data].
  const CairnWeekSummary({
    required this.data,
    required this.today,
    this.day,
    this.dayStatus,
    this.liveCaloriesEaten = const {},
    this.addedCaloriesEaten = const {},
    this.showCalories = true,
    this.onTodayPressed,
    this.compactLegend = false,
    this.below,
    this.promised = false,
    this.showHeading = true,
    super.key,
  });

  /// Whether the eyebrow and the headline show above the legend. The weekly
  /// recap has its own heading, and leaves them out.
  final bool showHeading;

  /// Whether the week had a promise (#398), so its stones say whether it was
  /// kept rather than whether food was logged ([weekHeadline]).
  final bool promised;

  /// Tapped when today's stone is pressed, or `null` for a stone that isn't
  /// a button ([CairnWeek.onTodayPressed]).
  final VoidCallback? onTodayPressed;

  /// Whether the legend lists only Skipped and Eaten ([CairnLegend.compact]).
  final bool compactLegend;

  /// Built from the week's days and put under the cairn: Today's card puts
  /// the check-in picker and the share row there. `null` for nothing.
  final Widget Function(List<CairnDay> days)? below;

  /// The week: its days' statuses and stored calories eaten.
  final WeekCardData data;

  /// Today, at local midnight: the cairn's top stone, unless [day] is later.
  final DateTime today;

  /// The day the card is for, at local midnight, or `null` for [today]. A
  /// later day of the week (a deep link) becomes the cairn's top.
  final DateTime? day;

  /// [day]'s status from a fresher source than [data] (its check-in
  /// controller), or `null` to use [data]'s.
  final ({LoggingStatus? value})? dayStatus;

  /// Calories eaten from a live source, keyed by local midnight, that win
  /// over the stored values (other apps' in Apple Health on the iPhone).
  final Map<DateTime, int> liveCaloriesEaten;

  /// Calories eaten, keyed by local midnight, added to the day's live or
  /// stored value (the food logged in Steady, on the iPhone).
  final Map<DateTime, int> addedCaloriesEaten;

  /// Whether each day's calories eaten show beside its stone.
  final bool showCalories;

  /// [day]'s calories eaten: the live value, else the stored one, plus the
  /// added one; `null` when none has a value (#199).
  int? _caloriesEaten(WeekCardDay day) {
    final base = liveCaloriesEaten[day.date] ?? day.caloriesEaten;
    final added = addedCaloriesEaten[day.date];
    if (base == null && added == null) return null;
    return (base ?? 0) + (added ?? 0);
  }

  @override
  Widget build(BuildContext context) {
    final day = this.day ?? today;
    final status = dayStatus;
    // Days after today have no stone yet. A deep link to a later day of
    // the week makes that day the cairn's top, so its stone still shows.
    final focus = day.isAfter(today) ? day : today;
    final days = [
      for (final d in data.days)
        CairnDay(
          label: weekdayLetter(d.date),
          fullName: fullWeekday(d.date),
          status: d.date == day && status != null ? status.value : d.status,
          isToday: d.date == focus,
          caloriesEaten: showCalories ? _caloriesEaten(d) : null,
        ),
    ];
    final first = data.days.first.date;
    final last = data.days.last.date;
    final span = '${shortWeekday(first)}–${shortWeekday(last)}';
    final eyebrow = data.days.any((d) => d.date == today)
        ? 'This week · $span'
        : 'Week of ${dayAndDate(first)} · $span';

    final headline =
        weekHeadline(days.map((d) => d.status), promised: promised) ??
        'No days checked in yet';

    final footer = below?.call(days);
    final summary = Row(
      spacing: 14,
      children: [
        CairnWeek(
          key: const Key('checkInCairn'),
          days: days,
          promised: promised,
          onTodayPressed: onTodayPressed,
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: [
              if (showHeading)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(
                      eyebrow.toUpperCase(),
                      style: context.steadyType.eyebrow,
                    ),
                    Text(
                      headline,
                      key: const Key('weekHeadline'),
                      style: context.steadyType.metricValue.copyWith(
                        height: 1.2,
                      ),
                    ),
                  ],
                ),
              CairnLegend(
                days: days,
                compact: compactLegend,
                promised: promised,
              ),
            ],
          ),
        ),
      ],
    );
    if (footer == null) return summary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [summary, footer],
    );
  }
}

/// The week card's skeleton: the cairn's seven stones, top (narrowest)
/// first, beside the eyebrow, the headline and the legend's rows.
class _CairnSkeleton extends StatelessWidget {
  const _CairnSkeleton({required this.height, required this.cairnWidth});

  final double height;

  /// The width the cairn will take, with its calories column if known.
  final double cairnWidth;

  /// The cairn's stone widths, top to bottom (CairnWeek's shapes).
  static const _stoneWidths = <double>[58, 68, 76, 88, 84, 90, 100];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: Row(
        spacing: 14,
        children: [
          SizedBox(
            width: cairnWidth,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: CairnWeek.stoneGap,
              children: [
                for (final width in _stoneWidths)
                  SteadySkeleton.box(
                    width: width,
                    height: CairnStone.height,
                    radius: CairnStone.height / 2,
                  ),
              ],
            ),
          ),
          const Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SteadySkeleton.line(widthFactor: 0.7, height: 10),
                SizedBox(height: 8),
                SteadySkeleton.line(widthFactor: 0.9, height: 18),
                SizedBox(height: 16),
                SteadySkeleton.line(widthFactor: 0.6),
                SizedBox(height: 8),
                SteadySkeleton.line(widthFactor: 0.5),
                SizedBox(height: 8),
                SteadySkeleton.line(widthFactor: 0.55),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
