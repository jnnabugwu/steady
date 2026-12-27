import 'package:checkin_presentation/src/date_labels.dart';
import 'package:checkin_presentation/src/week_card_controller.dart';
import 'package:checkin_presentation/src/week_card_data.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ui_kit/ui_kit.dart';

/// This week's stack, small, for the top of a sheet (#493). Only a picture:
/// a screen reader has the real one on Today and the Week tab.
class SmallWeekStack extends ConsumerWidget {
  /// Creates the stack of the week holding [today].
  const SmallWeekStack({required this.today, super.key});

  /// The app's today.
  final DateTime today;

  static const _scale = Size(.62, .56);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final friday = weekCardStart(today);
    final week = ref.watch(weekCardControllerProvider(friday)).value;
    return ExcludeSemantics(
      child: SizedBox(
        width: 110 * _scale.width + 8,
        height: CairnWeek.stackHeight * _scale.height,
        child: week == null
            ? null
            : CairnWeek(
                days: [
                  for (final d in week.days)
                    CairnDay(
                      label: weekdayLetter(d.date),
                      fullName: fullWeekday(d.date),
                      status: d.status,
                      isToday: d.date == today,
                    ),
                ],
                width: 110 * _scale.width + 8,
                seed: boulderSeed(friday),
                letters: false,
                scale: _scale,
              ),
      ),
    );
  }
}
