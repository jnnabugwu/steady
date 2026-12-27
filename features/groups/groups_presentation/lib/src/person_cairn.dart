import 'package:flutter/widgets.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_presentation/src/groups_week_copy.dart';
import 'package:ui_kit/ui_kit.dart';

/// One person's week in a group as a stack (#411, #493), read out as a
/// sentence. The person's own is the stack on Today; a friend's has a
/// stone color of its own, by when they joined.
///
/// A day with no stone is a faint slot, whoever's it is and whatever the
/// reason.
class PersonCairn extends StatelessWidget {
  /// Creates [person]'s stack in [week].
  const PersonCairn({
    required this.week,
    required this.person,
    required this.memberId,
    required this.today,
    this.scale = const Size(1, 1),
    super.key,
  });

  /// The group's week.
  final GroupWeek week;

  /// Whose stack.
  final PersonWeek person;

  /// The member ID of the person holding the phone.
  final String? memberId;

  /// The app's today.
  final DateTime today;

  /// The boulders' size, as in [CairnWeek.scale].
  final Size scale;

  /// [scale]'s height for the stack, whatever the days hold.
  static double heightAt(Size scale) => CairnWeek.stackHeight * scale.height;

  @override
  Widget build(BuildContext context) {
    final isYou = person.memberId == memberId;
    final tints = context.steadyColors.boulderTints;
    final place = week
        .startingWith(memberId)
        .indexWhere((p) => p.memberId == person.memberId);
    return CairnWeek(
      width: CairnWeek.boulders.first.width * scale.width + 8,
      scale: scale,
      letters: false,
      quietGaps: true,
      seed: boulderSeed(
        GroupsWeekCopy.daysOf(week).first,
        who: isYou ? '' : person.memberId,
      ),
      color: isYou ? null : tints[place % tints.length],
      spokenLabel: GroupsWeekCopy.spokenStack(
        name: isYou ? null : person.name,
        week: week,
        person: person,
        today: today,
      ),
      days: [
        for (final day in GroupsWeekCopy.daysOf(week))
          CairnDay(
            label: GroupsWeekCopy.weekday(day)[0],
            fullName: GroupsWeekCopy.weekday(day),
            isToday: day == today,
            status: switch (person.stones[day]) {
              GroupStone.logged => LoggingStatus.logged,
              GroupStone.partial => LoggingStatus.partial,
              null => null,
            },
          ),
      ],
    );
  }
}
