import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_presentation/src/groups_copy.dart';
import 'package:groups_presentation/src/groups_widgets.dart';
import 'package:groups_presentation/src/my_groups_controller.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// One group (#410): its name and who's in it. With only the person in it,
/// "It's quiet in here" and Invite friends (mockup 6). Everyone's stones
/// come with #411, managing the group with #412.
///
/// Only whoever runs the group can invite, so only they see the button.
/// Knows nothing about routing (CLAUDE.md §5).
class GroupModule extends ConsumerWidget {
  /// Creates the screen for the group called [groupId].
  const GroupModule({
    required this.groupId,
    required this.onInviteRequested,
    required this.onSeeGroups,
    required this.onConsentRequested,
    required this.onBack,
    required this.contactEmail,
    required this.onEmailRequested,
    super.key,
  });

  /// Which group.
  final String groupId;

  /// "Invite friends".
  final VoidCallback onInviteRequested;

  /// Goes to the person's groups, when this isn't one of them any more.
  final VoidCallback onSeeGroups;

  /// As in `GroupsHomeModule`.
  final Future<bool> Function() onConsentRequested;

  /// Goes back.
  final VoidCallback onBack;

  /// Where someone banned can write.
  final String contactEmail;

  /// Opens an email quoting the ban's code.
  final void Function(String? appealCode) onEmailRequested;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groups = ref.watch(myGroupsProvider);
    return GroupsPage(
      title: GroupsCopy.title,
      onBack: onBack,
      child: SteadyLoading(
        loading: groups.isLoading,
        label: GroupsCopy.loadingGroups,
        skeleton: const _GroupSkeleton(),
        child: switch (groups) {
          AsyncValue(error: GroupsBannedFailure(:final appealCode)) =>
            GroupsBannedView(
              appealCode: appealCode,
              contactEmail: contactEmail,
              onEmailRequested: onEmailRequested,
            ),
          AsyncValue(error: GroupsNotAMemberFailure()) => _gone(),
          AsyncValue(hasError: true, :final error) => GroupsProblem(
            error,
            onConsentRequested: () => unawaited(onConsentRequested()),
            onTryAgain: groups.isLoading
                ? null
                : () => ref.invalidate(myGroupsProvider),
          ),
          AsyncValue(:final value?) => switch (value.byId(groupId)) {
            final group? => _group(group, value.memberId),
            // Just joined, and the list is still being read again.
            null => groups.isLoading ? null : _gone(),
          },
          _ => null,
        },
      ),
    );
  }

  Widget _gone() => Column(
    key: const Key('groupGone'),
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 16,
    children: [
      GroupsFieldProblem(const GroupsNotInGroupFailure().message),
      GroupsButton.secondary(
        GroupsCopy.seeGroups,
        key: const Key('groupSeeGroups'),
        onPressed: onSeeGroups,
      ),
    ],
  );

  Widget _group(FriendGroup group, String? me) {
    final alone = group.members.length <= 1;
    // Themselves first, then the longest-standing, as the server has them.
    final members = [
      ...group.members.where((m) => m.id == me),
      ...group.members.where((m) => m.id != me),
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
        GroupsHeading(group.name),
        const SizedBox(height: 16),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 14,
            children: [
              for (final (i, member) in members.indexed)
                _MemberRow(
                  key: Key('groupMember_$i'),
                  member: member,
                  isYou: member.id == me,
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

class _GroupSkeleton extends StatelessWidget {
  const _GroupSkeleton();

  @override
  Widget build(BuildContext context) => const Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 16,
    children: [
      SteadySkeleton.line(widthFactor: 0.5, height: 32),
      SteadySkeleton.card(lines: 1),
      SteadySkeleton.card(lines: 3),
    ],
  );
}
