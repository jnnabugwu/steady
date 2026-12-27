import 'dart:async';

import 'package:flutter/foundation.dart' show setEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_presentation/src/group_waves_controller.dart';
import 'package:groups_presentation/src/group_week_controller.dart';
import 'package:groups_presentation/src/groups_copy.dart';
import 'package:groups_presentation/src/groups_week_copy.dart';
import 'package:groups_presentation/src/groups_widgets.dart';
import 'package:groups_presentation/src/my_groups_controller.dart';
import 'package:groups_presentation/src/providers.dart';
import 'package:groups_presentation/src/wave_extra_view.dart';
import 'package:groups_presentation/src/wave_sheet.dart';
import 'package:groups_presentation/src/your_stickers.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// [group]'s week (#411): everyone's stones as a stack each, two across, the
/// person first and then as people joined, with a Wave under each friend.
///
/// Everything is the server's answer, the person's own stack too, so it's
/// what their friends see. A day with no stone is a faint slot, whoever's it
/// is and whatever the reason. When the week can't be read again, the last
/// one stays, with its time.
///
/// Read again when the screen comes back up; on resume and after a check-in
/// `GroupsWeekSync` does it, once the person's stones are sent.
class GroupWeekView extends ConsumerStatefulWidget {
  /// Creates the view.
  const GroupWeekView({required this.group, required this.memberId, super.key});

  /// Which group.
  final FriendGroup group;

  /// The person's own member ID.
  final String? memberId;

  @override
  ConsumerState<GroupWeekView> createState() => _GroupWeekViewState();
}

class _GroupWeekViewState extends ConsumerState<GroupWeekView> {
  /// Whether this is on screen: another tab, or a screen over this one,
  /// turns its tickers off.
  bool? _onScreen;

  String get _groupId => widget.group.id;

  @override
  void initState() {
    super.initState();
    _afterFrame(_readWaves);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final onScreen = TickerMode.valuesOf(context).enabled;
    if (_onScreen == false && onScreen) _afterFrame(_readAgain);
    // They went somewhere else without sending the new sticker (#474).
    if (_onScreen == true && !onScreen) {
      _afterFrame(ref.read(stickerToSendProvider.notifier).endStickerChoice);
    }
    _onScreen = onScreen;
  }

  @override
  void didUpdateWidget(GroupWeekView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.group.id == widget.group.id &&
        !setEquals(
          {for (final member in oldWidget.group.members) member.id},
          {for (final member in widget.group.members) member.id},
        )) {
      // Someone joined or left since the week was read.
      _afterFrame(_readAgain);
    }
  }

  void _afterFrame(VoidCallback run) =>
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) run();
      });

  void _readWaves() =>
      unawaited(ref.read(groupWavesProvider.notifier).refreshWaves());

  void _readAgain() {
    ref.invalidate(groupWeekProvider(_groupId));
    _readWaves();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(groupWeekProvider(_groupId), (_, now) {
      // No longer in it, or in any: the tab says so once it has read their
      // groups again.
      if (now is AsyncError && !canShowLastGroupWeek(now.error)) {
        ref.invalidate(myGroupsProvider);
      }
    });
    final loading = ref.watch(groupWeekProvider(_groupId));
    final last = ref.watch(
      lastGroupWeeksProvider.select((weeks) => weeks[_groupId]),
    );
    final today = ref.watch(groupsTodayProvider);
    final waves = {
      for (final received in ref.watch(groupWavesProvider))
        // Yesterday's stay in the notification center, not here.
        if (received.noticedOn == today &&
            received.wave.groupIds.contains(_groupId))
          received.wave.memberId: received,
    };
    final unopened = ref
        .watch(groupWavesProvider)
        .any((w) => !w.opened && w.wave.groupIds.contains(_groupId));
    if ((_onScreen ?? true) && unopened) {
      _afterFrame(
        () => unawaited(
          ref.read(groupWavesProvider.notifier).openWavesIn(_groupId),
        ),
      );
    }
    final shown = !loading.hasError || canShowLastGroupWeek(loading.error)
        ? last
        : null;
    return SteadyLoading(
      loading: loading.isLoading,
      label: GroupsWeekCopy.loading,
      skeleton: const _WeekSkeleton(),
      child: shown == null && !loading.hasError
          ? null
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 16,
              children: [
                if (loading.hasError) ...[
                  if (shown != null)
                    Text(
                      GroupsWeekCopy.lastLoaded(
                        shown.loadedAt,
                        use24Hour: MediaQuery.alwaysUse24HourFormatOf(context),
                      ),
                      key: const Key('groupWeekLastLoaded'),
                      style: context.steadyType.body,
                    ),
                  GroupsProblem(
                    loading.error,
                    onConsentRequested: null,
                    onTryAgain: loading.isLoading ? null : _readAgain,
                  ),
                ],
                if (shown != null) ...[
                  _People(
                    week: shown.week,
                    memberId: widget.memberId,
                    today: today,
                    waves: waves,
                    sent: ref.watch(sentWavesProvider).value,
                    onWave: (person) => unawaited(
                      showWaveSheet(
                        context,
                        groupId: _groupId,
                        memberId: person.memberId,
                        name: person.name,
                      ),
                    ),
                  ),
                  Text(
                    GroupsWeekCopy.whatAStoneMeans,
                    key: const Key('groupWeekMeaning'),
                    style: context.steadyType.body,
                  ),
                ],
              ],
            ),
    );
  }
}

/// Everyone's card, two across; one across with large text, or for someone
/// on their own.
class _People extends StatelessWidget {
  const _People({
    required this.week,
    required this.memberId,
    required this.today,
    required this.waves,
    required this.sent,
    required this.onWave,
  });

  final GroupWeek week;
  final String? memberId;
  final DateTime today;
  final Map<String, ReceivedWave> waves;
  final WavesSent? sent;
  final void Function(PersonWeek person) onWave;

  static const double _gap = 12;

  @override
  Widget build(BuildContext context) {
    final people = week.startingWith(memberId);
    final tints = context.steadyColors.boulderTints;
    final cards = [
      for (final (i, person) in people.indexed)
        _PersonCard(
          key: Key('groupMember_$i'),
          week: week,
          person: person,
          isYou: person.memberId == memberId,
          // Yours is the cairn's own grey; friends' have a faint tint.
          tint: person.memberId == memberId ? null : tints[i % tints.length],
          today: today,
          received: waves[person.memberId],
          sent: sent,
          onWave: () => onWave(person),
        ),
    ];
    final large = MediaQuery.textScalerOf(context).scale(16) > 16 * 1.5;
    if (large || cards.length == 1) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: _gap,
        children: cards,
      );
    }
    return Column(
      spacing: _gap,
      children: [
        for (var i = 0; i < cards.length; i += 2)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: _gap,
              children: [
                Expanded(child: cards[i]),
                Expanded(
                  child: i + 1 < cards.length
                      ? cards[i + 1]
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// One person: their name, their stack, whether they waved, and Wave.
class _PersonCard extends StatelessWidget {
  const _PersonCard({
    required this.week,
    required this.person,
    required this.isYou,
    required this.tint,
    required this.today,
    required this.received,
    required this.sent,
    required this.onWave,
    super.key,
  });

  final GroupWeek week;
  final PersonWeek person;
  final bool isYou;

  /// Their boulders' grey, or `null` for the cairn's own.
  final Color? tint;
  final DateTime today;
  final ReceivedWave? received;

  /// `null` until it's known who they waved at.
  final WavesSent? sent;
  final VoidCallback onWave;

  @override
  Widget build(BuildContext context) => GlassCard(
    padding: const EdgeInsets.all(14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // The stack's sentence starts with whose it is.
        ExcludeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                person.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: context.steadyType.body.copyWith(
                  color: context.steadyColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (isYou) Text(GroupsCopy.you, style: context.steadyType.body),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Center(child: _stack()),
        if (received case final received?) ...[
          const SizedBox(height: 12),
          Text(
            GroupsWeekCopy.wavedAtYou(person.name, today: received.isToday),
            key: Key('groupWavedAtYou_${person.memberId}'),
            style: context.steadyType.body.copyWith(
              color: context.steadyColors.accentTealHover,
            ),
          ),
          if (received.wave.extra case final extra?) ...[
            const SizedBox(height: 4),
            WaveExtraView(
              extra,
              key: Key('groupWaveCarried_${person.memberId}'),
            ),
          ],
        ],
        if (!isYou) ...[const SizedBox(height: 12), _button()],
      ],
    ),
  );

  Widget _stack() => FittedBox(
    fit: BoxFit.scaleDown,
    // The day letters sit in fixed rows; screen readers get the sentence.
    child: MediaQuery.withNoTextScaling(
      child: CairnWeek(
        width: 132,
        quietGaps: true,
        // Your own stack here is the one on Today.
        seed: boulderSeed(
          GroupsWeekCopy.daysOf(week).first,
          who: isYou ? '' : person.memberId,
        ),
        color: tint,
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
      ),
    ),
  );

  Widget _button() {
    final id = person.memberId;
    if (sent?.waved case final waved? when waved.containsKey(id)) {
      return _Waved(name: person.name, extra: waved[id]);
    }
    final ready = sent != null && !sent!.sending.contains(id);
    final onPressed = ready ? onWave : null;
    return Semantics(
      button: true,
      enabled: ready,
      label: GroupsWeekCopy.waveAt(person.name),
      onTap: onPressed,
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: OutlineButton(
          key: Key('groupWave_$id'),
          onPressed: onPressed,
          child: const Center(child: Text(GroupsWeekCopy.wave)),
        ),
      ),
    );
  }
}

/// In Wave's place once they've waved at [name] today, with what they sent.
class _Waved extends StatelessWidget {
  const _Waved({required this.name, required this.extra});

  final String name;
  final WaveExtra? extra;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: GroupsWeekCopy.wavedAt(name, extra: extra),
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 2,
          children: [
            Text(GroupsWeekCopy.waved, style: context.steadyType.body),
            if (extra case final extra?)
              WaveExtraView(extra, align: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

class _WeekSkeleton extends StatelessWidget {
  const _WeekSkeleton();

  @override
  Widget build(BuildContext context) => const Row(
    spacing: 12,
    children: [
      Expanded(child: SteadySkeleton.card(lines: 6)),
      Expanded(child: SteadySkeleton.card(lines: 6)),
    ],
  );
}
