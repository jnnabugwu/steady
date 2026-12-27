import 'dart:async';

import 'package:flutter/foundation.dart' show setEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_presentation/src/group_shelves.dart';
import 'package:groups_presentation/src/group_waves_controller.dart';
import 'package:groups_presentation/src/group_week_controller.dart';
import 'package:groups_presentation/src/groups_week_copy.dart';
import 'package:groups_presentation/src/groups_widgets.dart';
import 'package:groups_presentation/src/my_groups_controller.dart';
import 'package:groups_presentation/src/providers.dart';
import 'package:groups_presentation/src/wave_extra_view.dart';
import 'package:groups_presentation/src/wave_sheet.dart';
import 'package:groups_presentation/src/your_stickers.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// [group]'s week (#411, #493): everyone's stones as a stack each in one
/// landscape ([GroupShelves]), then today's waves from friends, each with
/// Wave back.
///
/// Spans the screen, and insets its own words. The page behind it is the
/// sky, and what follows it stands on its ground.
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
      skeleton: const GroupShelvesSkeleton(),
      child: shown == null && !loading.hasError
          ? null
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (loading.hasError)
                  _inset(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 16,
                      children: [
                        if (shown != null)
                          Text(
                            GroupsWeekCopy.lastLoaded(
                              shown.loadedAt,
                              use24Hour: MediaQuery.alwaysUse24HourFormatOf(
                                context,
                              ),
                            ),
                            key: const Key('groupWeekLastLoaded'),
                            style: context.steadyType.body,
                          ),
                        GroupsProblem(
                          loading.error,
                          onConsentRequested: null,
                          onTryAgain: loading.isLoading ? null : _readAgain,
                        ),
                        const SizedBox.shrink(),
                      ],
                    ),
                  ),
                if (shown != null) ..._week(shown.week, today, waves),
              ],
            ),
    );
  }

  List<Widget> _week(
    GroupWeek week,
    DateTime today,
    Map<String, ReceivedWave> waves,
  ) {
    final sent = ref.watch(sentWavesProvider).value;
    final friends = [
      for (final person in week.startingWith(widget.memberId))
        if (person.memberId != widget.memberId) person,
    ];
    final canWave =
        sent != null && friends.any((f) => !sent.waved.containsKey(f.memberId));
    return [
      GroupShelves(
        week: week,
        memberId: widget.memberId,
        today: today,
        sent: sent,
        onWave: _wave,
      ),
      _inset(
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final friend in friends)
              if (waves[friend.memberId] case final received?)
                _WaveRow(
                  friend: friend,
                  received: received,
                  sent: sent,
                  onWaveBack: () => _wave(friend),
                ),
            if (canWave)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  GroupsWeekCopy.tapToWave,
                  key: const Key('groupTapToWave'),
                  style: context.steadyType.body,
                ),
              ),
            const SizedBox(height: 12),
            Text(
              GroupsWeekCopy.whatAStoneMeans,
              key: const Key('groupWeekMeaning'),
              style: context.steadyType.body,
            ),
          ],
        ),
      ),
    ];
  }

  void _wave(PersonWeek person) => unawaited(
    showWaveSheet(
      context,
      groupId: _groupId,
      memberId: person.memberId,
      name: person.name,
      ownId: widget.memberId,
    ),
  );

  Widget _inset(Widget child) => GroupsInset(child: child);
}

/// "Sam waved at you", what came with it, and Wave back.
class _WaveRow extends StatelessWidget {
  const _WaveRow({
    required this.friend,
    required this.received,
    required this.sent,
    required this.onWaveBack,
  });

  final PersonWeek friend;
  final ReceivedWave received;

  /// `null` until it's known who they waved at.
  final WavesSent? sent;
  final VoidCallback onWaveBack;

  @override
  Widget build(BuildContext context) {
    final id = friend.memberId;
    final colors = context.steadyColors;
    final waved = sent?.waved.containsKey(id) ?? false;
    final ready = sent != null && !sent!.sending.contains(id);
    final large = MediaQuery.textScalerOf(context).scale(16) > 16 * 1.5;

    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 2,
      children: [
        Text(
          GroupsWeekCopy.wavedAtYou(friend.name, today: received.isToday),
          key: Key('groupWavedAtYou_$id'),
          style: context.steadyType.body.copyWith(
            fontSize: 17,
            height: 1.35,
            fontWeight: FontWeight.w600,
            color: colors.textPrimary,
          ),
        ),
        if (received.wave.extra case final extra?)
          WaveExtraView(extra, key: Key('groupWaveCarried_$id')),
      ],
    );
    // Under the stack too, where a screen reader hears it.
    final Widget back = waved
        ? ExcludeSemantics(
            child: Text(
              GroupsWeekCopy.waved,
              style: context.steadyType.body.copyWith(
                color: colors.accentTealHover,
              ),
            ),
          )
        : Semantics(
            button: true,
            enabled: ready,
            label: '${GroupsWeekCopy.waveBack} at ${friend.name}',
            onTap: ready ? onWaveBack : null,
            excludeSemantics: true,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: PrimaryButton(
                key: Key('groupWaveBack_$id'),
                onPressed: ready ? onWaveBack : null,
                child: const Text(GroupsWeekCopy.waveBack),
              ),
            ),
          );
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.borderSubtleStrong)),
      ),
      child: large
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [words, back],
            )
          : Row(
              spacing: 12,
              children: [
                Expanded(child: words),
                back,
              ],
            ),
    );
  }
}
