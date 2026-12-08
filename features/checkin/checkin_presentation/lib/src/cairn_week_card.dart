import 'package:checkin_domain/checkin_domain.dart';
import 'package:checkin_presentation/src/check_in_controller.dart';
import 'package:checkin_presentation/src/check_in_format.dart';
import 'package:checkin_presentation/src/date_labels.dart';
import 'package:checkin_presentation/src/providers.dart';
import 'package:checkin_presentation/src/week_card_controller.dart';
import 'package:checkin_presentation/src/week_card_data.dart';
import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// The week card (Pass 02 "Native Glass", artboard A2): the [CairnWeek]
/// for the Friday–Thursday week [date] falls in, its headline ("5 of 6
/// days logged") and a [CairnLegend] with a count per status.
///
/// Each day's calories eaten sit beside its stone: [liveCaloriesEaten]'s
/// value when it has one, else the stored row's (a Cal AI PDF import). The
/// app passes Apple Health's on the iPhone, so the cairn agrees with
/// Today's tiles (#138); this package never reads Health itself.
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
class CairnWeekCard extends ConsumerWidget {
  /// Creates the week card for the week [date] falls in.
  const CairnWeekCard({
    required this.date,
    this.liveCaloriesEaten = const {},
    super.key,
  });

  /// A day of the week to show; normalized to midnight. Its stone follows
  /// that day's check-in.
  final DateTime date;

  /// Calories eaten from a live source, keyed by local midnight, that win
  /// over the stored values: Apple Health's on the iPhone. Shown only,
  /// never written. Empty by default (the Mac, the check-in screen).
  final Map<DateTime, int> liveCaloriesEaten;

  /// The cairn's letters and stones: CairnWeek's default width.
  static const double _cairnWidth = 150;

  /// Whether a live value gives a day of the week starting [weekStart]
  /// calories eaten.
  bool _liveCaloriesThisWeek(DateTime weekStart) {
    final end = weekStart.add(const Duration(days: DateTime.daysPerWeek));
    return liveCaloriesEaten.keys.any(
      (d) => !d.isBefore(weekStart) && d.isBefore(end),
    );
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

    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      // The skeleton while the week is first read; a re-read keeps the
      // cairn and shows only the bar (docs/ux_practices.md, "Loading").
      child: SteadyLoading(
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
                style: SteadyType.body,
              ),
            ),
          ),
          AsyncValue(:final value?) => _cairn(day, today, value, checkIn),
          _ => null,
        },
      ),
    );
  }

  Widget _cairn(
    DateTime day,
    DateTime today,
    WeekCardData data,
    AsyncValue<CheckInStatus?> checkIn,
  ) {
    // The day's controller is the fresher source for [day]. Its last saved
    // status counts while a write is in flight or after one failed, the
    // same value the check-in card shows.
    final saved = checkIn.value;
    final dayStatus = checkIn.hasValue
        ? (value: saved == null ? null : loggingStatusFor(saved))
        : null;
    // Days after today have no stone yet. A deep link to a later day of
    // the week makes that day the cairn's top, so its stone still shows.
    final focus = day.isAfter(today) ? day : today;
    final days = [
      for (final d in data.days)
        CairnDay(
          label: weekdayLetter(d.date),
          fullName: fullWeekday(d.date),
          status: d.date == day && dayStatus != null
              ? dayStatus.value
              : d.status,
          isToday: d.date == focus,
          caloriesEaten: liveCaloriesEaten[d.date] ?? d.caloriesEaten,
        ),
    ];
    final first = data.days.first.date;
    final last = data.days.last.date;
    final span = '${shortWeekday(first)}–${shortWeekday(last)}';
    final eyebrow = data.days.any((d) => d.date == today)
        ? 'This week · $span'
        : 'Week of ${dayAndDate(first)} · $span';

    final checkedIn = days.where((d) => d.status != null);
    final withFood = checkedIn
        .where((d) => d.status != LoggingStatus.skipped)
        .length;
    final headline = checkedIn.isEmpty
        ? 'No days checked in yet'
        : '$withFood of ${checkedIn.length} '
              '${checkedIn.length == 1 ? 'day' : 'days'} logged';

    return Row(
      spacing: 14,
      children: [
        CairnWeek(key: const Key('checkInCairn'), days: days),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Text(eyebrow.toUpperCase(), style: SteadyType.eyebrow),
                  Text(
                    headline,
                    key: const Key('weekHeadline'),
                    style: SteadyType.metricValue.copyWith(height: 1.2),
                  ),
                ],
              ),
              CairnLegend(days: days),
            ],
          ),
        ),
      ],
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
