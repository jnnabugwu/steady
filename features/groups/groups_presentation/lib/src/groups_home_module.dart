import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_presentation/src/group_view.dart';
import 'package:groups_presentation/src/groups_copy.dart';
import 'package:groups_presentation/src/groups_notices_view.dart';
import 'package:groups_presentation/src/groups_widgets.dart';
import 'package:groups_presentation/src/my_groups_controller.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// The Groups tab (#431): the person's groups along the top with a + to
/// start or join another, and the picked group ([GroupView]) under them. For
/// someone in none, "Stack with friends".
///
/// The groups are read again when the tab comes back up and when Steady
/// returns to the foreground: friends join and leave meanwhile. A read that
/// fails keeps the groups on screen, with what went wrong above them.
///
/// Someone banned never sees a way to start or join. Knows nothing about
/// routing (CLAUDE.md §5).
class GroupsHomeModule extends ConsumerStatefulWidget {
  /// Creates the tab.
  const GroupsHomeModule({
    required this.onStartRequested,
    required this.onJoinRequested,
    required this.onGroupRequested,
    required this.onInviteRequested,
    required this.onManageRequested,
    required this.onSettingsRequested,
    required this.onConsentRequested,
    required this.contactEmail,
    required this.onEmailRequested,
    this.groupId,
    super.key,
  });

  /// The group to show, or `null` for their first.
  final String? groupId;

  /// "Start a group".
  final VoidCallback onStartRequested;

  /// "Join with a code".
  final VoidCallback onJoinRequested;

  /// They picked one of their groups, by its ID.
  final void Function(String groupId) onGroupRequested;

  /// "Invite friends", to the group with that ID.
  final void Function(String groupId) onInviteRequested;

  /// "Manage group", for the group with that ID.
  final void Function(String groupId) onManageRequested;

  /// The header's gear.
  final VoidCallback onSettingsRequested;

  /// Shows the consent screen: for someone already in groups whose consent
  /// isn't on this iPhone (a reinstall). Their groups load by themselves
  /// once they agree.
  final Future<bool> Function() onConsentRequested;

  /// Where someone banned can write.
  final String contactEmail;

  /// Opens an email quoting the ban's code.
  final void Function(String? appealCode) onEmailRequested;

  @override
  ConsumerState<GroupsHomeModule> createState() => _GroupsHomeModuleState();
}

class _GroupsHomeModuleState extends ConsumerState<GroupsHomeModule> {
  late final AppLifecycleListener _lifecycle;

  /// Whether the tab is the one on screen: the shell turns the tickers of
  /// the others off.
  bool? _onScreen;

  /// Whether the + shows Start and Join under the groups.
  bool _adding = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _readAgain);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final onScreen = TickerMode.valuesOf(context).enabled;
    if (_onScreen == false && onScreen) {
      // Not during the build that brought the tab back.
      WidgetsBinding.instance.addPostFrameCallback((_) => _readAgain());
    }
    _onScreen = onScreen;
  }

  @override
  void didUpdateWidget(GroupsHomeModule oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.groupId != widget.groupId) _adding = false;
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _readAgain() {
    if (mounted) ref.invalidate(myGroupsProvider);
  }

  @override
  Widget build(BuildContext context) {
    final groups = ref.watch(myGroupsProvider);
    return Scaffold(
      child: SingleChildScrollView(
        key: const Key('groupsScroll'),
        // The shell's padding clears the tab bar (CLAUDE.md §5, "Tabs").
        padding: EdgeInsets.fromLTRB(
          18,
          MediaQuery.paddingOf(context).top + 16,
          18,
          MediaQuery.paddingOf(context).bottom + 8,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: GroupsPage.maxWidth),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Expanded(child: GroupsHeading(GroupsCopy.title)),
                    GlassIconButton(
                      key: const Key('groupsSettings'),
                      icon: LucideIcons.settings,
                      semanticLabel: GroupsCopy.settings,
                      onPressed: widget.onSettingsRequested,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SteadyLoading(
                  loading: groups.isLoading,
                  label: GroupsCopy.loadingGroups,
                  skeleton: const _HomeSkeleton(),
                  child: _content(groups),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget? _content(AsyncValue<MyGroups> groups) => switch (groups) {
    AsyncValue(error: GroupsBannedFailure(:final appealCode)) =>
      GroupsBannedView(
        appealCode: appealCode,
        contactEmail: widget.contactEmail,
        onEmailRequested: widget.onEmailRequested,
      ),
    // The server doesn't know them any more: they can start over.
    AsyncValue(error: final GroupsNotAMemberFailure gone) => _intro(
      notice: gone.message,
    ),
    // Nothing shows without consent, even what was read before.
    AsyncValue(error: GroupsConsentNotGivenFailure()) => _problem(groups),
    AsyncValue(hasError: true, :final value?) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        _problem(groups),
        ?_groups(value, loading: groups.isLoading),
      ],
    ),
    AsyncValue(hasError: true) => _problem(groups),
    AsyncValue(:final value?) => _groups(value, loading: groups.isLoading),
    _ => null,
  };

  Widget _problem(AsyncValue<MyGroups> groups) => GroupsProblem(
    groups.error,
    onConsentRequested: () => unawaited(widget.onConsentRequested()),
    onTryAgain: groups.isLoading ? null : _readAgain,
  );

  /// The switcher and the picked group. `null` while a group they just
  /// started or joined is still being read.
  Widget? _groups(MyGroups mine, {required bool loading}) {
    final picked = switch (widget.groupId) {
      final id? => mine.byId(id),
      null => mine.groups.firstOrNull,
    };
    final gone = widget.groupId != null && picked == null;
    if (gone && loading) return null;
    // Taken out for being away: the notice above says that, and more.
    final explained = mine.leftGroups.any((left) => left.id == widget.groupId);
    final notice = gone && !explained
        ? const GroupsNotInGroupFailure().message
        : null;
    final notices = GroupsNoticesView(
      mine: mine,
      saidAlready: gone ? widget.groupId : null,
      onManageRequested: widget.onManageRequested,
    );
    if (mine.groups.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          notices,
          _intro(notice: notice),
        ],
      );
    }
    return Column(
      key: const Key('groupsList'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        notices,
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (i, group) in mine.groups.indexed)
              _GroupChip(
                key: Key('groupsRow_$i'),
                name: group.name,
                selected: group.id == picked?.id,
                onPressed: () => widget.onGroupRequested(group.id),
              ),
            GlassIconButton(
              key: const Key('groupsAdd'),
              icon: _adding ? LucideIcons.x : LucideIcons.plus,
              semanticLabel: _adding
                  ? GroupsCopy.closeAdd
                  : GroupsCopy.addGroup,
              onPressed: () => setState(() => _adding = !_adding),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (_adding) ...[
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: _ways(),
            ),
          ),
          const SizedBox(height: 16),
        ],
        if (notice != null)
          GroupsFieldProblem(notice, key: const Key('groupGone')),
        if (picked != null)
          GroupView(
            key: const Key('groupScreen'),
            group: picked,
            memberId: mine.memberId,
            onInviteRequested: () => widget.onInviteRequested(picked.id),
            onManageRequested: () => widget.onManageRequested(picked.id),
          ),
      ],
    );
  }

  List<Widget> _ways() => [
    GroupsButton.primary(
      GroupsCopy.start,
      key: const Key('groupsStart'),
      onPressed: () => _leaveTo(widget.onStartRequested),
    ),
    const SizedBox(height: 10),
    GroupsButton.secondary(
      GroupsCopy.haveCode,
      key: const Key('groupsHaveCode'),
      onPressed: () => _leaveTo(widget.onJoinRequested),
    ),
  ];

  void _leaveTo(VoidCallback open) {
    setState(() => _adding = false);
    open();
  }

  Widget _intro({String? notice}) => Column(
    key: const Key('groupsIntro'),
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (notice != null)
        GroupsFieldProblem(notice, key: const Key('groupsProblem')),
      const SizedBox(height: 24),
      // Standing on the card.
      const Padding(
        padding: EdgeInsets.only(left: 20),
        child: Align(
          alignment: Alignment.centerLeft,
          child: SteadyTortoise(size: 96),
        ),
      ),
      GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                GroupsCopy.introTitle,
                style: context.steadyType.cardTitle,
              ),
            ),
            const SizedBox(height: 8),
            Text(GroupsCopy.intro, style: context.steadyType.body),
            const SizedBox(height: 20),
            ..._ways(),
            const SizedBox(height: 16),
            Text(GroupsCopy.friendsSee, style: context.steadyType.body),
          ],
        ),
      ),
    ],
  );
}

/// One of their groups in the switcher: teal while it's the one shown.
class _GroupChip extends StatelessWidget {
  const _GroupChip({
    required this.name,
    required this.selected,
    required this.onPressed,
    super.key,
  });

  final String name;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    inMutuallyExclusiveGroup: true,
    child: Clickable(
      onPressed: onPressed,
      child: Container(
        constraints: const BoxConstraints(
          minHeight: GlassIconButton.size,
          minWidth: GlassIconButton.size,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: selected
              ? context.steadyColors.accentTealTint(0.18)
              : context.steadyColors.glassControlFill,
          border: Border.all(
            color: selected
                ? context.steadyColors.accentTealTint(0.4)
                : context.steadyColors.glassControlBorder,
          ),
          borderRadius: BorderRadius.circular(GlassIconButton.size / 2),
        ),
        child: Text(
          name,
          style: context.steadyType.body.copyWith(
            color: selected
                ? context.steadyColors.accentTealHover
                : context.steadyColors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    ),
  );
}

class _HomeSkeleton extends StatelessWidget {
  const _HomeSkeleton();

  @override
  Widget build(BuildContext context) => const Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 16,
    children: [
      SteadySkeleton.line(widthFactor: 0.6, height: GlassIconButton.size),
      SteadySkeleton.card(lines: 3),
    ],
  );
}
