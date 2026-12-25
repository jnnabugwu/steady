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

/// Join a group (mockup 5): the invite code, your name, Join group. Consent
/// and the limit come first ([GroupEntryGate]).
///
/// A code for a group they're already in opens that group. Knows nothing
/// about routing (CLAUDE.md §5): [onJoined] gets the group's ID.
class JoinGroupModule extends ConsumerWidget {
  /// Creates the screen.
  const JoinGroupModule({
    required this.onJoined,
    required this.onConsentRequested,
    required this.onBack,
    required this.onSeeGroups,
    required this.contactEmail,
    required this.onEmailRequested,
    super.key,
  });

  /// They're in the group.
  final void Function(String groupId) onJoined;

  /// Shows the consent screen and answers whether they agreed.
  final Future<bool> Function() onConsentRequested;

  /// Leaves without joining.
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
    busy: ref.watch(joinGroupControllerProvider).isLoading,
    child: GroupEntryGate(
      limitText: GroupsCopy.limitJoin,
      onConsentRequested: onConsentRequested,
      onBack: onBack,
      onSeeGroups: onSeeGroups,
      contactEmail: contactEmail,
      onEmailRequested: onEmailRequested,
      builder: (context, mine, block) => _JoinForm(
        mine: mine,
        onJoined: onJoined,
        onBlocked: block,
        onConsentRequested: onConsentRequested,
      ),
    ),
  );
}

class _JoinForm extends ConsumerStatefulWidget {
  const _JoinForm({
    required this.mine,
    required this.onJoined,
    required this.onBlocked,
    required this.onConsentRequested,
  });

  final MyGroups mine;
  final void Function(String groupId) onJoined;
  final void Function(GroupsFailure failure) onBlocked;
  final Future<bool> Function() onConsentRequested;

  @override
  ConsumerState<_JoinForm> createState() => _JoinFormState();
}

class _JoinFormState extends ConsumerState<_JoinForm> {
  final _code = TextEditingController();
  late final _yourName = TextEditingController(text: widget.mine.myName);

  @override
  void dispose() {
    _code.dispose();
    _yourName.dispose();
    super.dispose();
  }

  bool get _ready =>
      _code.text.trim().isNotEmpty && _yourName.text.trim().isNotEmpty;

  Future<void> _join() async {
    if (!_ready) return;
    await ref
        .read(joinGroupControllerProvider.notifier)
        .joinGroup(
          code: _code.text,
          yourName: _yourName.text,
          mine: widget.mine,
        );
    if (!mounted) return;
    switch (ref.read(joinGroupControllerProvider)) {
      case AsyncData(value: final group?):
        widget.onJoined(group.id);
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
    final state = ref.watch(joinGroupControllerProvider);
    // Done counts too: a tap while the screen closes does nothing.
    final busy = state.isLoading || state.value != null;
    final error = busy ? null : state.error;
    final codeProblem = switch (error) {
      GroupsInviteInvalidFailure(:final message) => message,
      GroupsGroupFullFailure(:final message) =>
        '$message ${GroupsCopy.fullLater}',
      _ => null,
    };
    void edited() => setState(() {});
    return SteadyLoading(
      loading: state.isLoading,
      label: GroupsCopy.joining,
      child: Column(
        key: const Key('joinGroupForm'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 20,
        children: [
          const GroupsHeading(GroupsCopy.joinTitle),
          GroupsField(
            fieldKey: const Key('joinGroupCode'),
            label: GroupsCopy.code,
            controller: _code,
            enabled: !busy,
            onChanged: edited,
            problem: codeProblem,
            isCode: true,
            textInputAction: TextInputAction.next,
          ),
          GroupsField(
            fieldKey: const Key('joinGroupYourName'),
            label: GroupsCopy.yourName,
            controller: _yourName,
            enabled: !busy,
            onChanged: edited,
            maxLength: groupsMemberNameMaxLength,
            hint: widget.mine.myName == null
                ? GroupsCopy.yourNameHint
                : GroupsCopy.yourNameEverywhere,
            problem: error is GroupsInvalidNameFailure ? error.message : null,
            textInputAction: TextInputAction.done,
            onSubmitted: () => unawaited(_join()),
          ),
          if (error != null &&
              codeProblem == null &&
              error is! GroupsInvalidNameFailure)
            GroupsProblem(
              error,
              onConsentRequested: () => unawaited(widget.onConsentRequested()),
            ),
          GroupsButton.primary(
            GroupsCopy.join,
            key: const Key('joinGroupJoin'),
            onPressed: busy || !_ready ? null : () => unawaited(_join()),
          ),
        ],
      ),
    );
  }
}
