import 'package:checkin_domain/checkin_domain.dart';
import 'package:checkin_presentation/src/check_in_format.dart';
import 'package:checkin_presentation/src/date_labels.dart';
import 'package:checkin_presentation/src/last_week_stack.dart';
import 'package:checkin_presentation/src/week_card_controller.dart';
import 'package:checkin_presentation/src/week_card_data.dart';
import 'package:checkin_presentation/src/week_promise_controller.dart';
import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// The top of the Week tab (#493): this week's boulders on the ground, each
/// with its day and its answer beside it.
///
/// Today's says "Tonight" until it's answered. A day still to come has no
/// line, and an earlier one with no answer says so quietly. With large text
/// the days don't fit beside their boulders, so they're a list under them.
///
/// With [onLastWeekRequested], last week's stack stands on the far hill and
/// opens its recap, as on Today.
///
/// Reads the week [today] is in and nothing else; knows no routes
/// (CLAUDE.md §5).
class WeekLandscape extends ConsumerWidget {
  /// Creates the scene for the week [today] is in.
  const WeekLandscape({
    required this.today,
    this.trailing,
    this.onLastWeekRequested,
    this.maxWidth = double.infinity,
    super.key,
  });

  /// The app's today; normalized to midnight.
  final DateTime today;

  /// At the right of the title, such as the gear, or `null`.
  final Widget? trailing;

  /// Last week's stack tapped, or `null` for no stack there.
  final VoidCallback? onLastWeekRequested;

  /// The most width the words and boulders take. The landscape takes it all.
  final double maxWidth;

  static const _stackWidth = 160.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final day = DateTime(today.year, today.month, today.day);
    final friday = weekCardStart(day);
    final week = ref.watch(weekCardControllerProvider(friday));
    final promised = ref.watch(weekPromiseProvider(friday)) != null;
    final lastWeek = onLastWeekRequested;
    final largeText = MediaQuery.textScalerOf(context).scale(16) / 16 > 1.15;
    final fit = largeText ? .7 : 1.0;

    final cairn = switch (week.value) {
      final value? => CairnWeek(
        key: const Key('weekCairn'),
        days: [
          for (final d in value.days)
            CairnDay(
              label: weekdayLetter(d.date),
              fullName: fullWeekday(d.date),
              status: d.status,
              isToday: d.date == day,
            ),
        ],
        width: _stackWidth * fit,
        seed: boulderSeed(friday),
        promised: promised,
        letters: false,
        scale: landscapeCairnScale * fit,
      ),
      null => null,
    };
    final lines = [
      if (week.value case final value?)
        for (final (i, d) in value.days.indexed)
          if (!d.date.isAfter(day))
            (
              height: cairn!.rowHeight(i),
              line: _DayLine(
                date: d.date,
                status: d.status,
                isToday: d.date == day,
                promised: promised,
              ),
            ),
    ];

    final Widget scene = SizedBox(
      height: CairnWeek.stackHeight * landscapeCairnScale.height * fit,
      child: SteadyLoading(
        loading: week.isLoading,
        label: 'Loading your week',
        skeleton: const SizedBox.expand(),
        child: switch (week) {
          AsyncValue(:final error?) => Align(
            alignment: Alignment.bottomLeft,
            child: Text(
              error is Failure
                  ? "Couldn't load this week: ${error.message}"
                  : "Couldn't load this week.",
              style: context.steadyType.body,
            ),
          ),
          AsyncValue(value: _?) => Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            spacing: 28,
            children: [
              cairn!,
              if (!largeText)
                Expanded(
                  // The cairn says it all to a screen reader.
                  child: ExcludeSemantics(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final (:height, :line) in lines.reversed)
                          SizedBox(
                            height: height,
                            child: OverflowBox(
                              maxHeight: double.infinity,
                              child: line,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          _ => null,
        },
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SteadyLandscape(
          hillHeight: lastWeek == null
              ? SteadyLandscape.lowHill
              : SteadyLandscape.highHill * fit,
          child: _narrow(
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(height: MediaQuery.paddingOf(context).top + 16),
                _Title(trailing: trailing),
                const SizedBox(height: 28),
                Stack(
                  children: [
                    if (lastWeek != null)
                      Positioned(
                        left: 0,
                        // Its foot, a little into the hill.
                        bottom: SteadyLandscape.highHill * fit - 2,
                        child: LastWeekStack(
                          key: const Key('weekLastWeek'),
                          weekStart: DateTime(
                            friday.year,
                            friday.month,
                            friday.day - 7,
                          ),
                          fit: fit,
                          onPressed: lastWeek,
                        ),
                      ),
                    // Lets a tap through to the far hill.
                    IgnorePointer(child: scene),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (largeText && lines.isNotEmpty)
          _narrow(
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: ExcludeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 10,
                  children: [for (final l in lines.reversed) l.line],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _narrow(Widget child) => Center(
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: SteadyFlatSections.margin,
        ),
        child: child,
      ),
    ),
  );
}

class _Title extends StatelessWidget {
  const _Title({required this.trailing});

  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 6,
            children: [
              Semantics(
                header: true,
                // Shrinks beside the buttons at large text, never mid-word.
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    'This week',
                    key: const Key('weekTitle'),
                    style: context.steadyType.headline.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }
}

/// "Sun  Partly": a day and how it went.
class _DayLine extends StatelessWidget {
  const _DayLine({
    required this.date,
    required this.status,
    required this.isToday,
    required this.promised,
  });

  final DateTime date;
  final LoggingStatus? status;
  final bool isToday;
  final bool promised;

  @override
  Widget build(BuildContext context) {
    final colors = context.steadyColors;
    final style = context.steadyType.body.copyWith(fontSize: 16, height: 1.15);
    final tonight = isToday && status == null;
    final day = Text(
      shortWeekday(date),
      style: style.copyWith(
        fontWeight: FontWeight.w600,
        color: tonight ? colors.accentTealHover : colors.textPrimary,
      ),
    );
    final answer = Text(
      switch (status) {
        LoggingStatus.logged => checkInLabel(
          CheckInStatus.logged,
          promised: promised,
        ),
        LoggingStatus.partial => checkInLabel(
          CheckInStatus.partial,
          promised: promised,
        ),
        LoggingStatus.skipped => checkInLabel(
          CheckInStatus.skipped,
          promised: promised,
        ),
        null => isToday ? 'Tonight' : 'No check-in',
      },
      style: style.copyWith(
        color: tonight ? colors.accentTealHover : colors.textSecondary,
      ),
    );
    return Row(
      children: [
        SizedBox(width: MediaQuery.textScalerOf(context).scale(46), child: day),
        Expanded(child: answer),
      ],
    );
  }
}
