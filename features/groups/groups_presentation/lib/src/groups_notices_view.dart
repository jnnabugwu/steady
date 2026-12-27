import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_presentation/src/groups_manage_copy.dart';
import 'package:groups_presentation/src/groups_notices_controller.dart';
import 'package:groups_presentation/src/groups_widgets.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// What the person is told about their groups, at the top of the Groups tab
/// (#412): taken out for being away, a name changed after a report, a group
/// they run now, and a group they're no longer in. Nothing when there's
/// nothing to say.
///
/// Each says what happened and what they can do, never who did it. A
/// changed name stays until they choose another; the rest go with "OK".
class GroupsNoticesView extends ConsumerStatefulWidget {
  /// Creates it for the groups just read.
  const GroupsNoticesView({
    required this.mine,
    required this.onManageRequested,
    this.saidAlready,
    super.key,
  });

  /// The person's groups.
  final MyGroups mine;

  /// "Choose a name": opens Manage group for one of their groups.
  final void Function(String groupId) onManageRequested;

  /// A group the screen itself already says they're not in.
  final String? saidAlready;

  @override
  ConsumerState<GroupsNoticesView> createState() => _GroupsNoticesViewState();
}

class _GroupsNoticesViewState extends ConsumerState<GroupsNoticesView> {
  @override
  void initState() {
    super.initState();
    _read();
  }

  @override
  void didUpdateWidget(GroupsNoticesView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mine != widget.mine) _read();
  }

  // After the frame: a provider can't change while widgets build.
  void _read() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted) return;
    ref
        .read(groupsNoticesProvider.notifier)
        .groupsRead(widget.mine, saidAlready: widget.saidAlready);
  });

  @override
  Widget build(BuildContext context) {
    final mine = widget.mine;
    final told = ref.watch(groupsNoticesProvider);
    final notices = ref.read(groupsNoticesProvider.notifier);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final notice in groupNoticesFor(mine, told))
          switch (notice) {
            GroupNotice(kind: GroupNoticeKind.left, :final groupId!) => _Notice(
              key: Key('groupsNoticeLeft_$groupId'),
              title: notice.groupName,
              text: notice.text,
              onPressed: () => notices.leftNoticeRead(groupId),
            ),
            GroupNotice(kind: GroupNoticeKind.gone, :final groupId!) => _Notice(
              key: Key('groupsNoticeGone_$groupId'),
              title: notice.groupName,
              text: notice.text,
              onPressed: () => notices.goneNoticeRead(groupId),
            ),
            GroupNotice(kind: GroupNoticeKind.tookOver, :final groupId!) =>
              _Notice(
                key: Key('groupsNoticeTookOver_$groupId'),
                title: notice.groupName,
                text: notice.text,
                onPressed: () => notices.tookOverNoticeRead(groupId),
              ),
            // A changed name: theirs, or the group's.
            GroupNotice(:final groupId, :final groupName) => _Notice(
              key: groupName == null
                  ? const Key('groupsNoticeNameReset')
                  : Key('groupsNoticeGroupReset_$groupId'),
              title: groupName,
              text: notice.text,
              action: GroupsManageCopy.chooseName,
              // In no group, the next one they start or join asks for a name.
              onPressed: groupId == null
                  ? null
                  : () => widget.onManageRequested(groupId),
            ),
          },
      ],
    );
  }
}

/// One notice, read out as one thing, with its button under it.
class _Notice extends StatelessWidget {
  const _Notice({
    required this.text,
    required this.onPressed,
    this.title,
    this.action = GroupsManageCopy.ok,
    super.key,
  });

  final String? title;
  final String text;
  final String action;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          MergeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 6,
              children: [
                if (title case final title?)
                  Text(title, style: context.steadyType.cardTitle),
                GroupsFieldProblem(text),
              ],
            ),
          ),
          if (onPressed != null)
            GroupsButton.secondary(
              action,
              key: const Key('groupsNoticeAction'),
              onPressed: onPressed,
            ),
        ],
      ),
    ),
  );
}
