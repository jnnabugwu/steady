import 'package:groups_domain/groups_domain.dart';
import 'package:groups_presentation/src/groups_copy.dart';
import 'package:groups_presentation/src/groups_manage_copy.dart';
import 'package:groups_presentation/src/groups_widgets.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// One group, under its name on the Groups tab (#410, #431): who's in it.
/// With only the person in it, "It's quiet in here" and Invite friends
/// (mockup 6). Everyone's stones come with #411.
/// Everyone can open Manage group (#412).
///
/// Only whoever runs the group can invite, so only they see the button.
class GroupView extends StatelessWidget {
  /// Creates the view of [group].
  const GroupView({
    required this.group,
    required this.memberId,
    required this.onInviteRequested,
    required this.onManageRequested,
    super.key,
  });

  /// Which group.
  final FriendGroup group;

  /// The person's own member ID.
  final String? memberId;

  /// "Invite friends".
  final VoidCallback onInviteRequested;

  /// "Manage group".
  final VoidCallback onManageRequested;

  @override
  Widget build(BuildContext context) {
    final alone = group.members.length <= 1;
    // Themselves first, then the longest-standing, as the server has them.
    final members = [
      ...group.members.where((m) => m.id == memberId),
      ...group.members.where((m) => m.id != memberId),
    ];
    final invite = GroupsButton.primary(
      GroupsCopy.invite,
      key: const Key('groupInvite'),
      onPressed: onInviteRequested,
    );
    return Column(
      key: const Key('groupScreen'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 14,
            children: [
              for (final (i, member) in members.indexed)
                _MemberRow(
                  key: Key('groupMember_$i'),
                  member: member,
                  isYou: member.id == memberId,
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (alone)
          GlassCard(
            key: const Key('groupQuiet'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(child: SteadyTortoise(size: 110)),
                const SizedBox(height: 14),
                const Text(
                  GroupsCopy.quietTitle,
                  style: SteadyType.cardTitle,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                const Text(
                  GroupsCopy.quiet,
                  style: SteadyType.body,
                  textAlign: TextAlign.center,
                ),
                if (group.youRunIt) ...[const SizedBox(height: 18), invite],
              ],
            ),
          )
        else if (group.youRunIt)
          invite,
        const SizedBox(height: 10),
        GroupsButton.secondary(
          GroupsManageCopy.manage,
          key: const Key('groupManage'),
          onPressed: onManageRequested,
        ),
      ],
    );
  }
}

/// Someone in the group: their name, whether it's the person themselves, and
/// whether they run it.
class _MemberRow extends StatelessWidget {
  const _MemberRow({required this.member, required this.isYou, super.key});

  final GroupMember member;
  final bool isYou;

  @override
  Widget build(BuildContext context) {
    final about = [
      if (isYou) GroupsCopy.you,
      if (member.runsGroup) GroupsCopy.runsGroup,
    ].join(' · ');
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 2,
        children: [
          Text(
            member.name,
            style: SteadyType.body.copyWith(
              color: SteadyColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (about.isNotEmpty) Text(about, style: SteadyType.body),
        ],
      ),
    );
  }
}
