import 'dart:async';

import 'package:failures/failures.dart';
import 'package:flutter/services.dart' show TextInputAction;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_presentation/src/group_report_form.dart';
import 'package:groups_presentation/src/group_screen.dart';
import 'package:groups_presentation/src/groups_copy.dart';
import 'package:groups_presentation/src/groups_manage_copy.dart';
import 'package:groups_presentation/src/groups_manage_widgets.dart';
import 'package:groups_presentation/src/groups_widgets.dart';
import 'package:groups_presentation/src/manage_group_controller.dart';
import 'package:groups_presentation/src/my_groups_controller.dart';
import 'package:groups_presentation/src/providers.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// Manage group (#412). Everyone: their own name, who's in it and who runs
/// it, the rules, reporting a name, and leaving. Only whoever runs it: the
/// group's name, the invite code, removing someone, how long someone can be
/// away and who takes over.
///
/// Someone tapped, or the group's name to report, opens in place, and Back
/// returns here. Knows nothing about routing (CLAUDE.md §5).
class ManageGroupModule extends ConsumerStatefulWidget {
  /// Creates the screen for the group called [groupId].
  const ManageGroupModule({
    required this.groupId,
    required this.onInviteRequested,
    required this.onRulesRequested,
    required this.onLeft,
    required this.onBack,
    required this.onConsentRequested,
    required this.contactEmail,
    required this.onEmailRequested,
    super.key,
  });

  /// Which group.
  final String groupId;

  /// "Invite friends", which makes a code when none works.
  final VoidCallback onInviteRequested;

  /// "Group rules".
  final VoidCallback onRulesRequested;

  /// They left, or turn out not to be in it: goes to their groups.
  final VoidCallback onLeft;

  /// Goes back to the group.
  final VoidCallback onBack;

  /// As in [GroupScreen].
  final Future<bool> Function() onConsentRequested;

  /// As in [GroupsBannedView].
  final String contactEmail;

  /// As in [GroupsBannedView].
  final void Function(String? appealCode) onEmailRequested;

  @override
  ConsumerState<ManageGroupModule> createState() => _ManageGroupModuleState();
}

class _ManageGroupModuleState extends ConsumerState<ManageGroupModule> {
  /// Who was tapped, or the group itself to report its name, or `null` for
  /// the main list.
  String? _open;

  ManageGroupControllerProvider get _provider =>
      manageGroupControllerProvider(widget.groupId);
  ManageGroupController get _controller => ref.read(_provider.notifier);

  void _close() => setState(() => _open = null);

  Future<void> _leave(FriendGroup group, MyGroups mine) async {
    final sure = await confirmInGroups(
      context,
      title: GroupsManageCopy.leaveTitle(group),
      body: GroupsManageCopy.leaveBody(
        group,
        me: mine.memberId,
        isLast: mine.groups.length == 1,
      ),
      confirm: GroupsManageCopy.leave,
    );
    if (!sure || !mounted) return;
    if (await _controller.leaveGroup() && mounted) widget.onLeft();
  }

  Future<void> _remove(GroupMember member) async {
    final sure = await confirmInGroups(
      context,
      title: GroupsManageCopy.removeTitle(member.name),
      body: GroupsManageCopy.removeBody,
      confirm: GroupsManageCopy.removeConfirm,
    );
    if (!sure || !mounted) return;
    if (await _controller.removeMember(member.id) && mounted) _close();
  }

  Future<void> _chooseAway(int months) async {
    int? confirmed;
    // It asks again while more people would leave than they agreed to.
    while (!await _controller.chooseInactiveMonths(
      months,
      confirmedLeaving: confirmed,
    )) {
      if (!mounted) return;
      final failure = ref.read(_provider).failure;
      if (failure is! GroupsConfirmInactivityFailure) return;
      final sure = await confirmInGroups(
        context,
        title: GroupsManageCopy.awayConfirmTitle(months),
        body: GroupsManageCopy.awayConfirm(failure.wouldLeave),
        confirm: GroupsManageCopy.change,
      );
      if (!sure || !mounted) return;
      confirmed = failure.wouldLeave;
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(_provider);
    // Nothing can be changed while something is being sent, or while what it
    // changed is being read.
    final busy = state.sending != null || ref.watch(myGroupsProvider).isLoading;
    final now = ref.watch(groupsClockProvider)();
    final open = _open;
    return PopScope(
      // A swipe or a system back from someone returns to the list first.
      canPop: open == null,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && state.sending == null) _close();
      },
      child: GroupScreen(
        // Each part starts at its top.
        key: ValueKey(open),
        groupId: widget.groupId,
        title: GroupsManageCopy.manage,
        onBack: open == null ? widget.onBack : _close,
        onSeeGroups: widget.onLeft,
        onConsentRequested: widget.onConsentRequested,
        contactEmail: widget.contactEmail,
        onEmailRequested: widget.onEmailRequested,
        saving: state.sending == null ? null : GroupsManageCopy.saving,
        builder: (group, mine) => switch (open) {
          null => _all(group, mine, state, now, busy: busy),
          final id when id == group.id => _reportGroup(group),
          final id => _person(
            group,
            group.members.where((m) => m.id == id).firstOrNull,
            state,
            busy: busy,
          ),
        },
      ),
    );
  }

  /// What went wrong with [action], under it. A question
  /// ([GroupsConfirmInactivityFailure]) isn't something wrong.
  List<Widget> _problem(ManageGroupState state, ManageGroupAction action) => [
    if (state.failed == action &&
        state.failure is! GroupsConfirmInactivityFailure)
      GroupsFieldProblem(
        GroupsManageCopy.problem(state.failure),
        key: const Key('manageProblem'),
      ),
  ];

  Widget _all(
    FriendGroup group,
    MyGroups mine,
    ManageGroupState state,
    DateTime now, {
    required bool busy,
  }) {
    final running = group.running;
    // The part it belongs under has gone with running the group.
    final notRunner =
        !group.youRunIt && state.failure is GroupsNotRunnerFailure;
    return Column(
      key: const Key('manageGroup'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: SteadyFlatSections.spacing,
      children: [
        if (running == null) GroupsHeading(group.name),
        if (notRunner) ..._problem(state, state.failed!),
        _NameCard(
          key: const Key('manageYourName'),
          fieldKey: const Key('manageYourNameField'),
          saveKey: const Key('manageYourNameSave'),
          label: GroupsCopy.yourName,
          hint: GroupsManageCopy.yourNameHint,
          name: mine.myName ?? '',
          maxLength: groupsMemberNameMaxLength,
          busy: busy,
          saved: state.done == ManageGroupAction.yourName,
          failure: state.failed == ManageGroupAction.yourName
              ? state.failure
              : null,
          onSave: (name) => unawaited(_controller.renameYou(name)),
        ),
        if (running != null)
          _NameCard(
            key: const Key('manageGroupName'),
            fieldKey: const Key('manageGroupNameField'),
            saveKey: const Key('manageGroupNameSave'),
            label: GroupsCopy.groupName,
            name: group.name,
            maxLength: groupNameMaxLength,
            busy: busy,
            saved: state.done == ManageGroupAction.groupName,
            failure: state.failed == ManageGroupAction.groupName
                ? state.failure
                : null,
            onSave: (name) => unawaited(_controller.renameGroup(name)),
          ),
        _people(group, mine),
        if (running != null) ...[
          _invite(running, state, now, busy: busy),
          _away(group, state, busy: busy),
          if (group.members.length > 1)
            _next(group, running, mine.memberId, state, busy: busy),
        ],
        GroupsSection(
          title: GroupsManageCopy.rules,
          children: [
            GroupsRow(
              key: const Key('manageRules'),
              label: GroupsManageCopy.readRules,
              onPressed: widget.onRulesRequested,
            ),
            GroupsRow(
              key: const Key('manageReportGroup'),
              label: GroupsManageCopy.reportGroup,
              onPressed: () => setState(() => _open = group.id),
            ),
          ],
        ),
        ..._problem(state, ManageGroupAction.leave),
        GroupsButton.secondary(
          GroupsManageCopy.leave,
          key: const Key('manageLeave'),
          onPressed: busy ? null : () => unawaited(_leave(group, mine)),
        ),
      ],
    );
  }

  Widget _people(FriendGroup group, MyGroups mine) => GroupsSection(
    title: GroupsManageCopy.people,
    hint: switch (group) {
      FriendGroup(members: [_]) => null,
      FriendGroup(youRunIt: true) => GroupsManageCopy.peopleHintRunning,
      _ => GroupsManageCopy.peopleHint,
    },
    children: [
      for (final (i, member) in group.members.indexed)
        GroupsRow(
          key: Key('managePerson_$i'),
          label: member.name,
          about: _sentence(
            [
              if (member.id == mine.memberId) GroupsCopy.you,
              if (member.runsGroup) GroupsCopy.runsGroup,
            ].join(', '),
          ),
          onPressed: member.id == mine.memberId
              ? null
              : () => setState(() => _open = member.id),
        ),
    ],
  );

  Widget _invite(
    GroupRunning running,
    ManageGroupState state,
    DateTime now, {
    required bool busy,
  }) {
    final worksUntil = running.inviteExpiresAt;
    return GroupsSection(
      key: const Key('manageInvite'),
      title: GroupsManageCopy.invite,
      hint: worksUntil == null
          ? GroupsManageCopy.noInvite
          : GroupsCopy.worksFor(worksUntil, now),
      children: [
        ..._problem(state, ManageGroupAction.invite),
        GroupsButton.secondary(
          GroupsCopy.invite,
          key: const Key('manageInviteFriends'),
          onPressed: busy ? null : widget.onInviteRequested,
        ),
        if (worksUntil != null)
          GroupsButton.secondary(
            GroupsManageCopy.turnOffInvite,
            key: const Key('manageInviteOff'),
            onPressed: busy
                ? null
                : () => unawaited(_controller.turnOffInvite()),
          ),
      ],
    );
  }

  Widget _away(
    FriendGroup group,
    ManageGroupState state, {
    required bool busy,
  }) => GroupsSection(
    key: const Key('manageAway'),
    title: GroupsManageCopy.away,
    hint: GroupsManageCopy.awayHint,
    children: [
      for (final months in groupInactiveMonthChoices)
        GroupsRow.choice(
          key: Key('manageAway_$months'),
          label: GroupsManageCopy.months(months),
          selected: months == group.inactiveMonths,
          onPressed: busy || months == group.inactiveMonths
              ? null
              : () => unawaited(_chooseAway(months)),
        ),
      ..._problem(state, ManageGroupAction.away),
    ],
  );

  Widget _next(
    FriendGroup group,
    GroupRunning running,
    String? me,
    ManageGroupState state, {
    required bool busy,
  }) => GroupsSection(
    key: const Key('manageNext'),
    title: GroupsManageCopy.next,
    hint: GroupsManageCopy.nextHint,
    children: [
      for (final (i, member) in [
        null,
        ...group.members.where((m) => m.id != me),
      ].indexed)
        GroupsRow.choice(
          key: Key('manageNext_$i'),
          label: member?.name ?? GroupsManageCopy.nextLongest,
          selected: member?.id == running.nextMemberId,
          onPressed: busy || member?.id == running.nextMemberId
              ? null
              : () => unawaited(_controller.chooseNext(member?.id)),
        ),
      ..._problem(state, ManageGroupAction.next),
    ],
  );

  Widget _reportGroup(FriendGroup group) => Column(
    key: const Key('manageReport'),
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: SteadyFlatSections.spacing,
    children: [GroupsHeading(group.name), GroupReportForm.group(group.id)],
  );

  /// Someone who was tapped, or that they've gone since.
  Widget _person(
    FriendGroup group,
    GroupMember? member,
    ManageGroupState state, {
    required bool busy,
  }) => Column(
    key: const Key('managePerson'),
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: SteadyFlatSections.spacing,
    children: member == null
        ? [
            GroupsFieldProblem(
              const GroupsMemberGoneFailure().message,
              key: const Key('managePersonGone'),
            ),
            GroupsButton.secondary(
              GroupsCopy.done,
              key: const Key('managePersonDone'),
              onPressed: _close,
            ),
          ]
        : [
            GroupsHeading(member.name),
            GroupReportForm.member(member.id),
            ..._problem(state, ManageGroupAction.remove),
            if (group.youRunIt)
              GroupsButton.secondary(
                GroupsManageCopy.remove,
                key: const Key('manageRemove'),
                onPressed: busy ? null : () => unawaited(_remove(member)),
              ),
          ],
  );
}

/// A name that can be changed, with its own Save.
String _sentence(String text) =>
    text.isEmpty ? text : '${text[0].toUpperCase()}${text.substring(1)}';

class _NameCard extends StatefulWidget {
  const _NameCard({
    required this.fieldKey,
    required this.saveKey,
    required this.label,
    required this.name,
    required this.maxLength,
    required this.busy,
    required this.saved,
    required this.failure,
    required this.onSave,
    this.hint,
    super.key,
  });

  final Key fieldKey;
  final Key saveKey;
  final String label;
  final String? hint;

  /// The name now.
  final String name;
  final int maxLength;
  final bool busy;

  /// Whether the last change was this one, and worked.
  final bool saved;

  /// Why it didn't.
  final Failure? failure;
  final void Function(String name) onSave;

  @override
  State<_NameCard> createState() => _NameCardState();
}

class _NameCardState extends State<_NameCard> {
  late final _name = TextEditingController(text: widget.name);

  @override
  void didUpdateWidget(_NameCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Changed elsewhere: follow it, unless they're typing another.
    if (oldWidget.name != widget.name && _name.text == oldWidget.name) {
      _name.text = widget.name;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  bool get _changed {
    final typed = _name.text.trim();
    return typed.isNotEmpty && typed != widget.name;
  }

  void _save() {
    if (_changed && !widget.busy) widget.onSave(_name.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final problem = widget.failure;
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          GroupsField(
            fieldKey: widget.fieldKey,
            label: widget.label,
            controller: _name,
            enabled: !widget.busy,
            onChanged: () => setState(() {}),
            maxLength: widget.maxLength,
            hint: widget.hint,
            problem: problem == null ? null : GroupsManageCopy.problem(problem),
            textInputAction: TextInputAction.done,
            onSubmitted: _save,
          ),
          if (widget.saved && !_changed)
            const GroupsFieldProblem(
              GroupsManageCopy.saved,
              key: Key('manageSaved'),
            ),
          GroupsButton.secondary(
            GroupsManageCopy.save,
            key: widget.saveKey,
            onPressed: widget.busy || !_changed ? null : _save,
          ),
        ],
      ),
    );
  }
}
