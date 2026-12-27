/// The notification center's screen and the bell that opens it (#480).
library;

import 'dart:async';

import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:food_log_presentation/food_log_presentation.dart'
    show FoodLogCopy, foodNumber;
import 'package:groups_presentation/groups_presentation.dart';
import 'package:metrics_presentation/metrics_presentation.dart'
    show recapWeekLabel;
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:steady/notifications.dart';
import 'package:ui_kit/ui_kit.dart';

/// The words. Calm: nothing is missed, and nobody is behind.
abstract final class NotificationsCopy {
  /// The screen's title.
  static const String title = 'Notifications';

  /// What hasn't been seen before.
  static const String fresh = 'New';

  /// The rest.
  static const String earlier = 'Earlier';

  /// Nothing to list.
  static const String quiet = 'All quiet';

  /// Under [quiet], for someone in a group.
  static const String quietBody =
      'When a friend waves or something changes in your groups, it’s here. '
      'You could be the first to wave today.';

  /// Its button.
  static const String seeGroups = 'See your groups';

  /// For someone in no group.
  static const String inviteTitle = 'Better with company';

  /// Under [inviteTitle].
  static const String inviteBody =
      'Your friends are working on something too. Start a small group, wave '
      'when they show up, and help each other keep going.';

  /// Its button.
  static const String invite = 'Stack with friends';

  /// Under the list, while a wave is in it.
  static const String wavesStay = 'Waves stay here through the next day.';
}

/// Today's bell, beside the gear. It carries a small stone while something
/// in the list is new, and renders nothing where there's no notification
/// center (the Mac).
class NotificationBell extends ConsumerWidget {
  /// Creates the bell.
  const NotificationBell({required this.onPressed, super.key});

  /// Opens the notification center.
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(notificationsSupportAvailableProvider)) {
      return const SizedBox.shrink();
    }
    final marked = hasNewNotifications(ref);
    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: GlassIconButton(
        key: const Key('notificationBell'),
        icon: LucideIcons.bell,
        marked: marked,
        semanticLabel: marked ? 'Notifications, new' : 'Notifications',
        onPressed: onPressed,
      ),
    );
  }
}

/// `/notifications`. What's new when it's opened is marked seen at once, and
/// stays under New until the screen closes.
class NotificationsPage extends ConsumerStatefulWidget {
  /// Creates the page.
  const NotificationsPage({
    required this.onClosed,
    required this.onOpen,
    required this.onGroupsRequested,
    super.key,
  });

  /// Back.
  final VoidCallback onClosed;

  /// Opens what a row is about.
  final void Function(SteadyNotification notification) onOpen;

  /// Opens the Groups tab, from the invite or the quiet state.
  final VoidCallback onGroupsRequested;

  @override
  ConsumerState<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends ConsumerState<NotificationsPage> {
  /// Ids that were new while this screen was open.
  final Set<String> _new = {};
  Failure? _waveFailure;

  @override
  void initState() {
    super.initState();
    if (ref.read(groupsSupportAvailableProvider)) {
      _afterFrame(
        () => unawaited(ref.read(groupWavesProvider.notifier).refreshWaves()),
      );
    }
  }

  void _afterFrame(VoidCallback run) =>
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) run();
      });

  Future<void> _waveBack(String memberId) async {
    setState(() => _waveFailure = null);
    final result = await ref.read(sentWavesProvider.notifier).waveAt(memberId);
    if (!mounted) return;
    if (result case Err(:final failure)) {
      setState(() => _waveFailure = failure);
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = steadyNotifications(ref);
    final seen = ref.watch(notificationsSeenProvider).value;
    // Only what's in front of the person counts as seen, not what arrives
    // while a review or the recap is open over this.
    if (seen != null && (ModalRoute.of(context)?.isCurrent ?? true)) {
      final unseen = {
        for (final item in items)
          if (!item.metElsewhere && !seen.contains(item.id)) item.id,
      };
      if (unseen.isNotEmpty) {
        _new.addAll(unseen);
        _afterFrame(
          () => unawaited(
            ref
                .read(notificationsSeenProvider.notifier)
                .markNotificationsSeen(unseen),
          ),
        );
      }
    }
    final fresh = [...items.where((item) => _new.contains(item.id))];
    final earlier = [...items.where((item) => !_new.contains(item.id))];
    final groups = ref.watch(groupsSupportAvailableProvider);
    final invite = groups && inAGroup(ref) == false;

    return Scaffold(
      child: SafeArea(
        child: ListView(
          key: const Key('notificationsScroll'),
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: GlassIconButton(
                key: const Key('notificationsBack'),
                icon: LucideIcons.chevronLeft,
                semanticLabel: 'Back',
                onPressed: widget.onClosed,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 18, 4, 0),
              child: Semantics(
                header: true,
                child: Text(
                  NotificationsCopy.title,
                  style: context.steadyType.headline,
                ),
              ),
            ),
            if (fresh.isNotEmpty) ..._section(NotificationsCopy.fresh, fresh),
            if (_waveFailure case final failure?)
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 12, 4, 0),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    GroupsCopy.problem(failure),
                    key: const Key('notificationsWaveProblem'),
                    style: context.steadyType.body,
                  ),
                ),
              ),
            if (earlier.isNotEmpty)
              ..._section(NotificationsCopy.earlier, earlier),
            if (items.any((item) => item is WaveNotification))
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Text(
                  NotificationsCopy.wavesStay,
                  textAlign: TextAlign.center,
                  style: context.steadyType.body.copyWith(
                    fontSize: 13,
                    color: context.steadyColors.textTertiary,
                  ),
                ),
              ),
            if (invite)
              _Invite(
                // With nothing above it, it's the whole screen.
                alone: items.isEmpty,
                onPressed: widget.onGroupsRequested,
              )
            else if (items.isEmpty)
              _Quiet(onGroups: groups ? widget.onGroupsRequested : null),
          ],
        ),
      ),
    );
  }

  List<Widget> _section(String title, List<SteadyNotification> items) => [
    Padding(
      padding: const EdgeInsets.fromLTRB(4, 24, 4, 9),
      child: Semantics(
        header: true,
        child: Text(
          title,
          style: context.steadyType.body.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
    ),
    GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, item) in items.indexed) ...[
            if (i > 0)
              SizedBox(
                height: 1,
                child: ColoredBox(color: context.steadyColors.glassBorder),
              ),
            _row(item, i),
          ],
        ],
      ),
    ),
  ];

  Widget _row(SteadyNotification item, int index) {
    final (Widget lead, String title, String detail) = switch (item) {
      WaveNotification(:final received, :final groupName) => (
        _NameStone(name: received.wave.name, index: index),
        GroupsWeekCopy.wavedAtYou(received.wave.name, today: received.isToday),
        // What came with it, then the group, which the row opens.
        [?GroupsWeekCopy.sentYou(received.wave.extra), ?groupName].join(' · '),
      ),
      GroupNoticeNotification(:final notice) => (
        _LeadIcon(LucideIcons.users, context.steadyColors.accentTealHover),
        notice.groupName ?? 'Your name',
        notice.text,
      ),
      MealReadyNotification(:final createdAt, :final kcal) => (
        _LeadIcon(LucideIcons.soup, context.steadyColors.caloriesEaten),
        FoodLogCopy.readyTitle(createdAt),
        'About ${foodNumber(kcal)} cal, not counted until you check it',
      ),
      RecapNotification(:final week) => (
        _LeadIcon(LucideIcons.chartColumn, context.steadyColors.caloriesBurned),
        'Your weekly recap',
        recapWeekLabel(week),
      ),
      AnnouncementNotification(:final announcement) => (
        const SteadyTortoise(size: 26, stones: 0),
        announcement.title,
        'From ${announcement.signedBy ?? 'Steady'}',
      ),
    };
    return _NotificationRow(
      key: Key('notification_${item.id}'),
      lead: lead,
      title: title,
      detail: detail,
      onPressed: () => widget.onOpen(item),
      action: switch (item) {
        WaveNotification(:final received) => _WaveBack(
          memberId: received.wave.memberId,
          name: received.wave.name,
          sent: ref.watch(sentWavesProvider).value,
          onPressed: () => unawaited(_waveBack(received.wave.memberId)),
        ),
        _ => null,
      },
    );
  }
}

/// One row: what happened, as a button that opens it, and beside it (under
/// it with large text) the [action] if it has one.
class _NotificationRow extends StatelessWidget {
  const _NotificationRow({
    required this.lead,
    required this.title,
    required this.detail,
    required this.onPressed,
    required this.action,
    super.key,
  });

  final Widget lead;
  final String title;
  final String? detail;
  final VoidCallback onPressed;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final action = this.action;
    final large = MediaQuery.textScalerOf(context).scale(16) > 16 * 1.5;
    final words = Semantics(
      button: true,
      label: [title, ?detail].join('. '),
      onTap: onPressed,
      excludeSemantics: true,
      child: Clickable(
        onPressed: onPressed,
        mouseCursor: const WidgetStatePropertyAll(SystemMouseCursors.click),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 72),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              spacing: 13,
              children: [
                SizedBox(width: 46, child: Center(child: lead)),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    spacing: 2,
                    children: [
                      Text(
                        title,
                        style: context.steadyType.body.copyWith(
                          fontSize: 16,
                          height: 1.25,
                          fontWeight: FontWeight.w600,
                          color: context.steadyColors.textPrimary,
                        ),
                      ),
                      if (detail case final detail?)
                        Text(
                          detail,
                          style: context.steadyType.body.copyWith(
                            fontSize: 14,
                            height: 1.3,
                          ),
                        ),
                    ],
                  ),
                ),
                if (action == null)
                  Icon(
                    LucideIcons.chevronRight,
                    size: 18,
                    color: context.steadyColors.textTertiary,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    if (action == null) return words;
    if (large) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          words,
          Padding(padding: const EdgeInsets.only(bottom: 12), child: action),
        ],
      );
    }
    return Row(
      spacing: 10,
      children: [
        Expanded(child: words),
        action,
      ],
    );
  }
}

/// "Wave back", once a day like the group's own Wave, and "Waved" only once
/// it was sent.
class _WaveBack extends StatelessWidget {
  const _WaveBack({
    required this.memberId,
    required this.name,
    required this.sent,
    required this.onPressed,
  });

  final String memberId;
  final String name;

  /// `null` until it's known who they waved at.
  final WavesSent? sent;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final waved = sent?.waved.containsKey(memberId) ?? false;
    final ready = sent != null && !waved && !sent!.sending.contains(memberId);
    final onPressed = ready ? this.onPressed : null;
    final key = Key('waveBack_$memberId');
    final words = Text(waved ? GroupsWeekCopy.waved : GroupsWeekCopy.waveBack);
    return Semantics(
      button: true,
      enabled: ready,
      label: waved
          ? GroupsWeekCopy.wavedAt(name)
          : '${GroupsWeekCopy.waveBack} at $name',
      onTap: onPressed,
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: waved
            ? OutlineButton(key: key, child: words)
            : PrimaryButton(key: key, onPressed: onPressed, child: words),
      ),
    );
  }
}

/// A friend's first letter on a stone.
class _NameStone extends StatelessWidget {
  const _NameStone({required this.name, required this.index});

  final String name;
  final int index;

  static List<Color> _stones(BuildContext context) => [
    context.steadyColors.caloriesEaten,
    context.steadyColors.steps,
    context.steadyColors.caloriesBurned,
  ];

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 46,
    height: 34,
    child: DecoratedBox(
      decoration: ShapeDecoration(
        color: _stones(context)[index % 3],
        shape: const OvalBorder(),
      ),
      child: Center(
        child: Text(
          name.characters.firstOrNull?.toUpperCase() ?? '',
          textScaler: TextScaler.noScaling,
          style: context.steadyType.body.copyWith(
            fontSize: 16,
            height: 1,
            fontWeight: FontWeight.w700,
            color: context.steadyColors.bgBase,
          ),
        ),
      ),
    ),
  );
}

class _LeadIcon extends StatelessWidget {
  const _LeadIcon(this.icon, this.color);

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Icon(icon, size: 23, color: color);
}

/// For someone in no group: what one is good for, and the way to it. Under
/// the list, or the whole screen when there's no list.
class _Invite extends StatelessWidget {
  const _Invite({required this.alone, required this.onPressed});

  final bool alone;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final words = _Words(
      key: const Key('notificationsInvite'),
      stones: 3,
      size: alone ? 130 : 84,
      title: NotificationsCopy.inviteTitle,
      body: NotificationsCopy.inviteBody,
      button: NotificationsCopy.invite,
      primary: true,
      onPressed: onPressed,
    );
    return Padding(
      padding: EdgeInsets.only(top: alone ? 72 : 24),
      child: alone ? words : GlassCard(child: words),
    );
  }
}

/// Nothing to list, for someone in a group.
class _Quiet extends StatelessWidget {
  const _Quiet({required this.onGroups});

  final VoidCallback? onGroups;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 72),
    child: _Words(
      key: const Key('notificationsQuiet'),
      stones: 3,
      size: 130,
      title: NotificationsCopy.quiet,
      body: onGroups == null ? null : NotificationsCopy.quietBody,
      button: NotificationsCopy.seeGroups,
      primary: false,
      onPressed: onGroups,
    ),
  );
}

/// Charles, a title, a line and a button.
class _Words extends StatelessWidget {
  const _Words({
    required this.stones,
    required this.size,
    required this.title,
    required this.body,
    required this.button,
    required this.primary,
    required this.onPressed,
    super.key,
  });

  final int stones;
  final double size;
  final String title;
  final String? body;
  final String button;
  final bool primary;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      SteadyTortoise(size: size, stones: stones),
      const SizedBox(height: 20),
      Semantics(
        header: true,
        child: Text(
          title,
          textAlign: TextAlign.center,
          style: context.steadyType.cardTitle,
        ),
      ),
      if (body case final body?) ...[
        const SizedBox(height: 8),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 310),
          child: Text(
            body,
            textAlign: TextAlign.center,
            style: context.steadyType.body,
          ),
        ),
      ],
      if (onPressed != null) ...[
        const SizedBox(height: 18),
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: primary
              ? PrimaryButton(
                  key: const Key('notificationsGroups'),
                  onPressed: onPressed,
                  child: Text(button),
                )
              : OutlineButton(
                  key: const Key('notificationsGroups'),
                  onPressed: onPressed,
                  child: Text(button),
                ),
        ),
      ],
    ],
  );
}
