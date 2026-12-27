import 'package:flutter/rendering.dart' show OrdinalSortKey;
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_presentation/src/group_waves_controller.dart';
import 'package:groups_presentation/src/groups_copy.dart';
import 'package:groups_presentation/src/groups_week_copy.dart';
import 'package:groups_presentation/src/groups_widgets.dart';
import 'package:groups_presentation/src/person_cairn.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// Everyone's stacks in one landscape (#493): the person first, at the front,
/// then friends as they joined, never by how much. Three to a shelf, the
/// shelves behind standing on the hill, so a full group of eight has three.
///
/// A friend's stack and name are one button: tap it to wave. Once they've
/// been waved at today, "Waved" is under their name instead.
///
/// The page behind it is the sky ([SteadyLandscape.onSky]).
class GroupShelves extends StatelessWidget {
  /// Creates the landscape.
  const GroupShelves({
    required this.week,
    required this.memberId,
    required this.today,
    required this.sent,
    required this.onWave,
    super.key,
  });

  /// The group's week.
  final GroupWeek week;

  /// The person's own member ID.
  final String? memberId;

  /// The app's today.
  final DateTime today;

  /// `null` until it's known who they waved at.
  final WavesSent? sent;

  /// A friend's stack was tapped.
  final void Function(PersonWeek person) onWave;

  static const _front = Size(.76, .74);
  static const _behind = Size(.62, .6);

  /// Between a shelf's names and the stacks in front of them.
  static const _gap = 18.0;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    // Fewer with large text, so names aren't cut short.
    final across = switch (scaler.scale(16) / 16) {
      > 2.2 => 1,
      > 1.5 => 2,
      _ => 3,
    };
    // A name and, under it, "Waved".
    final names = scaler.scale(15) * 1.35 + scaler.scale(13) * 1.35 + 8;
    final people = week.startingWith(memberId);
    final shelves = [
      for (var i = 0; i < people.length; i += across)
        people.sublist(i, (i + across).clamp(0, people.length)),
    ];
    final behind = shelves.length - 1;
    final step = PersonCairn.heightAt(_behind) + names + _gap;

    return SteadyLandscape(
      onSky: true,
      underground: names,
      hillHeight: behind == 0
          ? SteadyLandscape.lowHill
          // A little over their feet, so they stand in it.
          : PersonCairn.heightAt(_front) + _gap + names + (behind - 1) * step,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: GroupsPage.maxWidth),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: LayoutBuilder(
              builder: (context, box) => Column(
                spacing: _gap,
                children: [
                  for (var s = behind; s >= 0; s--)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final (i, person) in shelves[s].indexed)
                          SizedBox(
                            width: box.maxWidth / across,
                            child: _Place(
                              key: Key('groupMember_${s * across + i}'),
                              order: s * across + i,
                              week: week,
                              person: person,
                              memberId: memberId,
                              today: today,
                              scale: s == 0 ? _front : _behind,
                              namesHeight: names,
                              sent: sent,
                              onWave: () => onWave(person),
                            ),
                          ),
                        if (people.length == 1)
                          const Padding(
                            padding: EdgeInsets.only(left: 12),
                            child: _Company(height: _front),
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Charles, beside someone who's on their own.
class _Company extends StatelessWidget {
  const _Company({required this.height});

  final Size height;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: PersonCairn.heightAt(height) + 4,
    child: const Align(
      alignment: Alignment.bottomCenter,
      child: SteadyTortoise(size: 72, stones: 0),
    ),
  );
}

/// One person's place on a shelf: their stack over their name.
class _Place extends StatelessWidget {
  const _Place({
    required this.order,
    required this.week,
    required this.person,
    required this.memberId,
    required this.today,
    required this.scale,
    required this.namesHeight,
    required this.sent,
    required this.onWave,
    super.key,
  });

  /// Where they come when read out: the front shelf first.
  final int order;
  final GroupWeek week;
  final PersonWeek person;
  final String? memberId;
  final DateTime today;
  final Size scale;
  final double namesHeight;
  final WavesSent? sent;
  final VoidCallback onWave;

  @override
  Widget build(BuildContext context) {
    final id = person.memberId;
    final isYou = id == memberId;
    final waved = !isYou && (sent?.waved.containsKey(id) ?? false);
    final ready =
        !isYou && !waved && sent != null && !sent!.sending.contains(id);
    final colors = context.steadyColors;

    final place = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        PersonCairn(
          week: week,
          person: person,
          memberId: memberId,
          today: today,
          scale: scale,
        ),
        SizedBox(
          height: namesHeight,
          // The stack's sentence says whose it is.
          child: ExcludeSemantics(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
              child: Column(
                children: [
                  Text(
                    isYou ? GroupsCopy.you : person.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.steadyType.body.copyWith(
                      height: 1.35,
                      color: colors.textPrimary,
                      fontWeight: isYou ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                  if (waved)
                    Text(
                      GroupsWeekCopy.waved,
                      key: Key('groupWaved_$id'),
                      maxLines: 1,
                      style: context.steadyType.body.copyWith(
                        fontSize: 13,
                        height: 1.35,
                        color: colors.accentTealHover,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
    if (isYou) {
      return Semantics(sortKey: OrdinalSortKey(order.toDouble()), child: place);
    }
    return Semantics(
      sortKey: OrdinalSortKey(order.toDouble()),
      container: true,
      button: !waved,
      enabled: waved ? null : ready,
      label: [
        GroupsWeekCopy.spokenStack(
          name: person.name,
          week: week,
          person: person,
          today: today,
        ),
        if (waved)
          GroupsWeekCopy.wavedAt(person.name, extra: sent?.waved[id])
        else
          GroupsWeekCopy.waveAt(person.name),
      ].join(' '),
      onTap: ready ? onWave : null,
      excludeSemantics: true,
      child: GestureDetector(
        key: Key('groupWave_$id'),
        behavior: HitTestBehavior.opaque,
        onTap: ready ? onWave : null,
        child: place,
      ),
    );
  }
}

/// The landscape with nobody in it yet, while the week is read.
class GroupShelvesSkeleton extends StatelessWidget {
  /// Creates it.
  const GroupShelvesSkeleton({super.key});

  @override
  Widget build(BuildContext context) => SteadyLandscape(
    onSky: true,
    underground: 44,
    child: Column(
      children: [
        SizedBox(
          height: PersonCairn.heightAt(GroupShelves._front),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              SteadySkeleton.box(width: 80, height: 90),
              SteadySkeleton.box(width: 80, height: 90),
              SteadySkeleton.box(width: 80, height: 90),
            ],
          ),
        ),
        const SizedBox(height: 44),
      ],
    ),
  );
}
