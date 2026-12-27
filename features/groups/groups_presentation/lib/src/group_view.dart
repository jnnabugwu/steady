import 'package:groups_domain/groups_domain.dart';
import 'package:groups_presentation/src/group_week_view.dart';
import 'package:groups_presentation/src/groups_copy.dart';
import 'package:groups_presentation/src/groups_manage_copy.dart';
import 'package:groups_presentation/src/groups_widgets.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// One group, under its name on the Groups tab (#410, #431): everyone's
/// stones this week ([GroupWeekView], #411). With only the person in it,
/// "It's quiet in here" and Invite friends (mockup 6). Everyone can open
/// Manage group (#412).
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
    final invite = GroupsButton.primary(
      GroupsCopy.invite,
      key: const Key('groupInvite'),
      onPressed: onInviteRequested,
    );
    return Column(
      key: const Key('groupScreen'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GroupWeekView(group: group, memberId: memberId),
        const SizedBox(height: 16),
        if (alone)
          GlassCard(
            key: const Key('groupQuiet'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(child: SteadyTortoise(size: 110)),
                const SizedBox(height: 14),
                Text(
                  GroupsCopy.quietTitle,
                  style: context.steadyType.cardTitle,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                Text(
                  GroupsCopy.quiet,
                  style: context.steadyType.body,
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
