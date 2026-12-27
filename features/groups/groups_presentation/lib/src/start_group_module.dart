import 'dart:async';

import 'package:flutter/services.dart' show TextInputAction;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_presentation/src/group_entry_controllers.dart';
import 'package:groups_presentation/src/group_entry_gate.dart';
import 'package:groups_presentation/src/groups_copy.dart';
import 'package:groups_presentation/src/groups_widgets.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// Start a group (mockup 3): your name, the group's name, Create group.
/// Consent and the limit come first ([GroupEntryGate]).
///
/// Knows nothing about routing (CLAUDE.md §5): [onStarted] gets the new
/// group's ID, and the app shows its invite.
class StartGroupModule extends ConsumerWidget {
  /// Creates the screen.
  const StartGroupModule({
    required this.onStarted,
    required this.onConsentRequested,
    required this.onBack,
    required this.onSeeGroups,
    required this.contactEmail,
    required this.onEmailRequested,
    super.key,
  });

  /// The group was started.
  final void Function(String groupId) onStarted;

  /// Shows the consent screen and answers whether they agreed.
  final Future<bool> Function() onConsentRequested;

  /// Leaves without starting one.
  final VoidCallback onBack;

  /// Goes to the person's groups, from the limit.
  final VoidCallback onSeeGroups;

  /// Where someone banned can write.
  final String contactEmail;

  /// Opens an email quoting the ban's code.
  final void Function(String? appealCode) onEmailRequested;

  @override
  Widget build(BuildContext context, WidgetRef ref) => GroupsPage(
    title: GroupsCopy.title,
    onBack: onBack,
    busy: ref.watch(startGroupControllerProvider).isLoading,
    child: GroupEntryGate(
      limitText: GroupsCopy.limitStart,
      onConsentRequested: onConsentRequested,
      onBack: onBack,
      onSeeGroups: onSeeGroups,
      contactEmail: contactEmail,
      onEmailRequested: onEmailRequested,
      builder: (context, mine, block) => _StartForm(
        mine: mine,
        onStarted: onStarted,
        onBlocked: block,
        onConsentRequested: onConsentRequested,
      ),
    ),
  );
}

class _StartForm extends ConsumerStatefulWidget {
  const _StartForm({
    required this.mine,
    required this.onStarted,
    required this.onBlocked,
    required this.onConsentRequested,
  });

  final MyGroups mine;
  final void Function(String groupId) onStarted;
  final void Function(GroupsFailure failure) onBlocked;
  final Future<bool> Function() onConsentRequested;

  @override
  ConsumerState<_StartForm> createState() => _StartFormState();
}

class _StartFormState extends ConsumerState<_StartForm> {
  late final _yourName = TextEditingController(text: widget.mine.myName);
  final _groupName = TextEditingController();

  @override
  void dispose() {
    _yourName.dispose();
    _groupName.dispose();
    super.dispose();
  }

  bool get _ready =>
      _yourName.text.trim().isNotEmpty && _groupName.text.trim().isNotEmpty;

  Future<void> _create() async {
    if (!_ready) return;
    await ref
        .read(startGroupControllerProvider.notifier)
        .startGroup(
          yourName: _yourName.text,
          groupName: _groupName.text,
          mine: widget.mine,
        );
    if (!mounted) return;
    switch (ref.read(startGroupControllerProvider)) {
      case AsyncData(value: final group?):
        widget.onStarted(group.id);
      case AsyncError(
        error: final GroupsFailure failure &&
            (GroupsLimitFailure() || GroupsBannedFailure()),
      ):
        widget.onBlocked(failure);
      case _:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(startGroupControllerProvider);
    // Done counts too: a tap while the screen closes does nothing.
    final busy = state.isLoading || state.value != null;
    final error = busy ? null : state.error;
    void edited() => setState(() {});
    return SteadyLoading(
      loading: state.isLoading,
      label: GroupsCopy.creating,
      child: Column(
        key: const Key('startGroupForm'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 20,
        children: [
          const GroupsHeading(GroupsCopy.start),
          GroupsField(
            fieldKey: const Key('startGroupYourName'),
            label: GroupsCopy.yourName,
            controller: _yourName,
            enabled: !busy,
            onChanged: edited,
            maxLength: groupsMemberNameMaxLength,
            hint: widget.mine.myName == null
                ? GroupsCopy.yourNameHint
                : GroupsCopy.yourNameEverywhere,
            problem: error is GroupsInvalidNameFailure ? error.message : null,
            textInputAction: TextInputAction.next,
          ),
          GroupsField(
            fieldKey: const Key('startGroupName'),
            label: GroupsCopy.groupName,
            controller: _groupName,
            enabled: !busy,
            onChanged: edited,
            maxLength: groupNameMaxLength,
            problem: error is GroupsInvalidGroupNameFailure
                ? error.message
                : null,
            textInputAction: TextInputAction.done,
            onSubmitted: () => unawaited(_create()),
          ),
          Text(GroupsCopy.changeLater, style: context.steadyType.body),
          if (error != null &&
              error is! GroupsInvalidNameFailure &&
              error is! GroupsInvalidGroupNameFailure)
            GroupsProblem(
              error,
              onConsentRequested: () => unawaited(widget.onConsentRequested()),
            ),
          GroupsButton.primary(
            GroupsCopy.create,
            key: const Key('startGroupCreate'),
            onPressed: busy || !_ready ? null : () => unawaited(_create()),
          ),
        ],
      ),
    );
  }
}
