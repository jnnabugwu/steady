import 'package:groups_domain/groups_domain.dart';
import 'package:groups_presentation/src/group_screen.dart';
import 'package:groups_presentation/src/groups_manage_copy.dart';
import 'package:groups_presentation/src/groups_manage_widgets.dart';
import 'package:groups_presentation/src/groups_widgets.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// Group rules (#412): the same for everyone, and "Running this group" for
/// whoever runs it. Nobody else is shown that part, so they aren't told that
/// a next person can be picked.
///
/// Knows nothing about routing (CLAUDE.md §5).
class GroupRulesModule extends StatelessWidget {
  /// Creates the screen for the group called [groupId].
  const GroupRulesModule({
    required this.groupId,
    required this.onBack,
    required this.onSeeGroups,
    required this.onConsentRequested,
    required this.contactEmail,
    required this.onEmailRequested,
    super.key,
  });

  /// Which group.
  final String groupId;

  /// Goes back.
  final VoidCallback onBack;

  /// As in [GroupScreen].
  final VoidCallback onSeeGroups;

  /// As in [GroupScreen].
  final Future<bool> Function() onConsentRequested;

  /// As in [GroupsBannedView].
  final String contactEmail;

  /// As in [GroupsBannedView].
  final void Function(String? appealCode) onEmailRequested;

  @override
  Widget build(BuildContext context) => GroupScreen(
    groupId: groupId,
    title: GroupsManageCopy.rules,
    onBack: onBack,
    onSeeGroups: onSeeGroups,
    onConsentRequested: onConsentRequested,
    contactEmail: contactEmail,
    onEmailRequested: onEmailRequested,
    builder: (group, _) => _rules(context, group),
  );

  static Widget _rules(BuildContext context, FriendGroup group) => Column(
    key: const Key('groupRules'),
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 16,
    children: [
      GroupsHeading(group.name),
      GroupsSection(
        title: GroupsManageCopy.rules,
        children: _lines(context, GroupsManageCopy.generalRules(group)),
      ),
      if (group.youRunIt)
        GroupsSection(
          key: const Key('groupRulesRunning'),
          title: GroupsManageCopy.running,
          children: _lines(context, GroupsManageCopy.runningRules),
        ),
    ],
  );

  static List<Widget> _lines(BuildContext context, List<String> rules) => [
    for (final rule in rules)
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [
          ExcludeSemantics(child: Text('•', style: context.steadyType.body)),
          Expanded(child: Text(rule, style: context.steadyType.body)),
        ],
      ),
  ];
}
