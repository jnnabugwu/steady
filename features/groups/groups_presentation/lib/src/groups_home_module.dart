import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_presentation/src/groups_copy.dart';
import 'package:groups_presentation/src/groups_widgets.dart';
import 'package:groups_presentation/src/my_groups_controller.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// The way into Groups (#410): "Stack with friends" for someone in none
/// (mockup 1), or their groups. Made to be what the Groups tab shows (#431);
/// until then nothing links to its route.
///
/// Someone banned never sees a way to start or join. Knows nothing about
/// routing (CLAUDE.md §5).
class GroupsHomeModule extends ConsumerWidget {
  /// Creates the screen.
  const GroupsHomeModule({
    required this.onStartRequested,
    required this.onJoinRequested,
    required this.onGroupRequested,
    required this.onConsentRequested,
    required this.contactEmail,
    required this.onEmailRequested,
    this.onBack,
    super.key,
  });

  /// "Start a group".
  final VoidCallback onStartRequested;

  /// "I have a code".
  final VoidCallback onJoinRequested;

  /// One of their groups, by its ID.
  final void Function(String groupId) onGroupRequested;

  /// Shows the consent screen: for someone already in groups whose consent
  /// isn't on this iPhone (a reinstall). Their groups load by themselves
  /// once they agree.
  final Future<bool> Function() onConsentRequested;

  /// Where someone banned can write.
  final String contactEmail;

  /// Opens an email quoting the ban's code.
  final void Function(String? appealCode) onEmailRequested;

  /// Goes back, or `null` in a tab.
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groups = ref.watch(myGroupsProvider);
    return GroupsPage(
      title: GroupsCopy.title,
      onBack: onBack,
      child: SteadyLoading(
        loading: groups.isLoading,
        label: GroupsCopy.loadingGroups,
        skeleton: const _HomeSkeleton(),
        child: switch (groups) {
          AsyncValue(error: GroupsBannedFailure(:final appealCode)) =>
            GroupsBannedView(
              appealCode: appealCode,
              contactEmail: contactEmail,
              onEmailRequested: onEmailRequested,
            ),
          // The server doesn't know them any more: they can start over.
          AsyncValue(error: final GroupsNotAMemberFailure gone) => _intro(
            notice: gone.message,
          ),
          AsyncValue(hasError: true, :final error) => GroupsProblem(
            error,
            onConsentRequested: () => unawaited(onConsentRequested()),
            onTryAgain: groups.isLoading
                ? null
                : () => ref.invalidate(myGroupsProvider),
          ),
          AsyncValue(:final value?) =>
            value.groups.isEmpty ? _intro() : _list(value.groups),
          _ => null,
        },
      ),
    );
  }

  List<Widget> _ways({required bool primary}) => [
    if (primary)
      GroupsButton.primary(
        GroupsCopy.start,
        key: const Key('groupsStart'),
        onPressed: onStartRequested,
      )
    else
      GroupsButton.secondary(
        GroupsCopy.start,
        key: const Key('groupsStart'),
        onPressed: onStartRequested,
      ),
    const SizedBox(height: 10),
    GroupsButton.secondary(
      GroupsCopy.haveCode,
      key: const Key('groupsHaveCode'),
      onPressed: onJoinRequested,
    ),
  ];

  Widget _intro({String? notice}) => GroupsMessage(
    key: const Key('groupsIntro'),
    title: GroupsCopy.introTitle,
    text: GroupsCopy.intro,
    children: [
      if (notice != null) ...[
        GroupsFieldProblem(notice, key: const Key('groupsProblem')),
        const SizedBox(height: 16),
      ],
      ..._ways(primary: true),
    ],
  );

  Widget _list(List<FriendGroup> groups) => Column(
    key: const Key('groupsList'),
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const GroupsHeading(GroupsCopy.yourGroups),
      const SizedBox(height: 16),
      for (final (i, group) in groups.indexed) ...[
        _GroupRow(
          key: Key('groupsRow_$i'),
          group: group,
          onPressed: () => onGroupRequested(group.id),
        ),
        const SizedBox(height: 10),
      ],
      const SizedBox(height: 14),
      ..._ways(primary: false),
    ],
  );
}

/// One of their groups: its name, how many are in it, and a chevron.
class _GroupRow extends StatelessWidget {
  const _GroupRow({required this.group, required this.onPressed, super.key});

  final FriendGroup group;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      button: true,
      child: Clickable(
        onPressed: onPressed,
        child: GlassCard(
          child: Row(
            spacing: 12,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(group.name, style: SteadyType.cardTitle),
                    Text(
                      GroupsCopy.groupSummary(group),
                      style: SteadyType.body,
                    ),
                  ],
                ),
              ),
              const Icon(
                LucideIcons.chevronRight,
                color: SteadyColors.textTertiary,
              ),
            ],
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
    spacing: 14,
    children: [
      SteadySkeleton.line(widthFactor: 0.6, height: 32),
      SteadySkeleton.card(lines: 1),
      SteadySkeleton.card(lines: 1),
    ],
  );
}
