import 'package:checkin_presentation/src/check_in_format.dart';
import 'package:checkin_presentation/src/date_labels.dart';
import 'package:checkin_presentation/src/week_card_controller.dart';
import 'package:checkin_presentation/src/week_card_data.dart';
import 'package:checkin_presentation/src/week_promise_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// "Weeks before" on the Week tab (#493): up to three earlier weeks' stacks,
/// newest first, over the Friday each began on.
///
/// A week with no check-ins is left out, never shown as an empty one. With
/// none to show it takes no space, so it **owns the space above it**.
/// It spans the width it's given, and insets its own words.
class WeeksBefore extends ConsumerWidget {
  /// Creates the row of stacks before the week [today] is in.
  const WeeksBefore({
    required this.today,
    this.skipLastWeek = false,
    super.key,
  });

  /// The app's today; normalized to midnight.
  final DateTime today;

  /// Whether to start a week earlier: last week is already on screen, on the
  /// far hill.
  final bool skipLastWeek;

  static const _count = 3;
  static const _scale = Size(.58, .62);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final friday = weekCardStart(DateTime(today.year, today.month, today.day));
    final first = skipLastWeek ? 2 : 1;
    final weeks = [
      for (var back = first; back < first + _count; back++)
        ?ref
            .watch(
              weekCardControllerProvider(
                DateTime(friday.year, friday.month, friday.day - 7 * back),
              ),
            )
            .value,
    ].where((week) => week.days.any((d) => d.status != null)).toList();
    if (weeks.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: SteadyFlatSections.spacing),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(
              horizontal: SteadyFlatSections.margin,
            ),
            child: SteadySectionTitle('Weeks before'),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (var i = 0; i < _count; i++)
                Expanded(
                  child: i < weeks.length
                      ? _Stack(
                          week: weeks[i],
                          promised:
                              ref.watch(
                                weekPromiseProvider(weeks[i].days.first.date),
                              ) !=
                              null,
                        )
                      : const SizedBox.shrink(),
                ),
            ],
          ),
          ColoredBox(
            color: context.steadyColors.hill,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                children: [
                  for (var i = 0; i < _count; i++)
                    Expanded(
                      child: i < weeks.length
                          ? ExcludeSemantics(
                              child: Text(
                                _date(weeks[i]),
                                textAlign: TextAlign.center,
                                style: context.steadyType.body.copyWith(
                                  color: context.steadyColors.textSecondary,
                                ),
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _date(WeekCardData week) {
  final date = week.days.first.date;
  return '${shortMonth(date)} ${date.day}';
}

class _Stack extends StatelessWidget {
  const _Stack({required this.week, required this.promised});

  final WeekCardData week;
  final bool promised;

  @override
  Widget build(BuildContext context) {
    final headline = weekHeadline(
      week.days.map((d) => d.status),
      promised: promised,
    );
    return Center(
      child: CairnWeek(
        days: [
          for (final d in week.days)
            CairnDay(
              label: weekdayLetter(d.date),
              fullName: fullWeekday(d.date),
              status: d.status,
            ),
        ],
        width: 110 * WeeksBefore._scale.width + 8,
        seed: boulderSeed(week.days.first.date),
        promised: promised,
        letters: false,
        scale: WeeksBefore._scale,
        spokenLabel: 'Week of ${_date(week)}, $headline',
      ),
    );
  }
}
