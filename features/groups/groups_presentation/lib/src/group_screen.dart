import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_presentation/src/groups_copy.dart';
import 'package:groups_presentation/src/groups_widgets.dart';
import 'package:groups_presentation/src/my_groups_controller.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// The frame of a screen about one group the person is in (#412): [builder]
/// once it's read, and otherwise what's in the way: still loading, no
/// consent on this iPhone, a ban, a failure, or a group they aren't in.
class GroupScreen extends ConsumerWidget {
  /// Creates the frame for the group called [groupId].
  const GroupScreen({
    required this.groupId,
    required this.title,
    required this.onBack,
    required this.onSeeGroups,
    required this.onConsentRequested,
    required this.contactEmail,
    required this.onEmailRequested,
    required this.builder,
    this.saving,
    super.key,
  });

  /// Which group.
  final String groupId;

  /// The app bar's title.
  final String title;

  /// Goes back.
  final VoidCallback onBack;

  /// Goes to the person's groups, when this isn't one of them any more.
  final VoidCallback onSeeGroups;

  /// Shows the consent screen and answers whether they agreed.
  final Future<bool> Function() onConsentRequested;

  /// As in [GroupsBannedView].
  final String contactEmail;

  /// As in [GroupsBannedView].
  final void Function(String? appealCode) onEmailRequested;

  /// The label of what's being sent, or `null` when nothing is: the bar
  /// shows, and leaving waits.
  final String? saving;

  /// The screen for the group, one of the person's groups.
  final Widget Function(FriendGroup group, MyGroups mine) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groups = ref.watch(myGroupsProvider);
    return GroupsPage(
      title: title,
      onBack: onBack,
      busy: saving != null,
      child: SteadyLoading(
        loading: groups.isLoading || saving != null,
        label: saving ?? GroupsCopy.loadingGroups,
        skeleton: const _Skeleton(),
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
            final group? => builder(group, value),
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
}

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) => const Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 16,
    children: [
      SteadySkeleton.line(widthFactor: 0.5, height: 32),
      SteadySkeleton.card(lines: 3),
      SteadySkeleton.card(),
    ],
  );
}
