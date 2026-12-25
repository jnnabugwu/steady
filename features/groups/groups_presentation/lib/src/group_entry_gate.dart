import 'dart:async';

import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_presentation/src/groups_consent_controller.dart';
import 'package:groups_presentation/src/groups_copy.dart';
import 'package:groups_presentation/src/groups_widgets.dart';
import 'package:groups_presentation/src/my_groups_controller.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// What Start and Join do before their form shows, in this order:
///
/// 1. **Consent**, before anything is sent ([onConsentRequested]). "Not now"
///    leaves ([onBack]).
/// 2. **Their groups**, read again, so the limit is the server's and as of
///    now. Someone with no member yet sends nothing.
/// 3. **At the limit**, or banned: that's said, and no form is shown.
///
/// Then [builder] shows the form, which stays whatever is loaded later. It
/// calls `block` when the server answers with the limit or a ban after all.
class GroupEntryGate extends ConsumerStatefulWidget {
  /// Creates the gate.
  const GroupEntryGate({
    required this.limitText,
    required this.onConsentRequested,
    required this.onBack,
    required this.onSeeGroups,
    required this.contactEmail,
    required this.onEmailRequested,
    required this.builder,
    super.key,
  });

  /// What the limit screen says under its title.
  final String limitText;

  /// Shows the consent screen and answers whether they agreed.
  final Future<bool> Function() onConsentRequested;

  /// Leaves the screen.
  final VoidCallback onBack;

  /// Goes to the person's groups.
  final VoidCallback onSeeGroups;

  /// As in [GroupsBannedView].
  final String contactEmail;

  /// As in [GroupsBannedView].
  final void Function(String? appealCode) onEmailRequested;

  /// The form, for someone in these groups.
  final Widget Function(
    BuildContext context,
    MyGroups mine,
    void Function(GroupsFailure failure) block,
  )
  builder;

  @override
  ConsumerState<GroupEntryGate> createState() => _GroupEntryGateState();
}

class _GroupEntryGateState extends ConsumerState<GroupEntryGate> {
  /// `null` until their groups are read.
  Result<MyGroups>? _mine;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_open()));
  }

  Future<void> _open() async {
    if (!mounted) return;
    if (_mine != null) setState(() => _mine = null);
    if (!await readGroupsConsent(ref.read(groupsConsentGivenProvider.future))) {
      if (!mounted) return;
      final agreed = await widget.onConsentRequested();
      if (!mounted) return;
      if (!agreed) return widget.onBack();
    }
    if (!mounted) return;
    Result<MyGroups> mine;
    try {
      // Already being read for this screen? Then once is enough.
      if (!ref.read(myGroupsProvider).isLoading) {
        ref.invalidate(myGroupsProvider);
      }
      mine = Ok(await ref.read(myGroupsProvider.future));
    } on GroupsNotAMemberFailure {
      // Gone from the server: they start over, as a new member.
      mine = const Ok(MyGroups());
    } on Failure catch (failure) {
      mine = Err(failure);
    }
    if (mounted) setState(() => _mine = mine);
  }

  void _block(GroupsFailure failure) => setState(() => _mine = Err(failure));

  @override
  Widget build(BuildContext context) {
    // Keeps what was read for as long as this screen is open.
    ref.listen(myGroupsProvider, (_, _) {});
    final mine = _mine;
    return SteadyLoading(
      loading: mine == null,
      label: GroupsCopy.loadingGroups,
      skeleton: const _FormSkeleton(),
      child: switch (mine) {
        null => null,
        Ok(:final value) when value.atLimit => _limit(value.groupLimit),
        Ok(:final value) => widget.builder(context, value, _block),
        Err(failure: GroupsLimitFailure(:final groupLimit)) => _limit(
          groupLimit,
        ),
        Err(failure: GroupsBannedFailure(:final appealCode)) =>
          GroupsBannedView(
            appealCode: appealCode,
            contactEmail: widget.contactEmail,
            onEmailRequested: widget.onEmailRequested,
          ),
        Err(:final failure) => GroupsProblem(
          failure,
          // Both ways it starts over, and that asks for consent itself.
          onConsentRequested: () => unawaited(_open()),
          onTryAgain: () => unawaited(_open()),
        ),
      },
    );
  }

  Widget _limit(int? limit) => GroupsMessage(
    key: const Key('groupsLimit'),
    title: GroupsCopy.limitTitle(limit),
    text: widget.limitText,
    children: [
      GroupsButton.primary(
        GroupsCopy.seeGroups,
        key: const Key('groupsLimitSeeGroups'),
        onPressed: widget.onSeeGroups,
      ),
      const SizedBox(height: 10),
      GroupsButton.secondary(
        GroupsCopy.notNow,
        key: const Key('groupsLimitNotNow'),
        onPressed: widget.onBack,
      ),
    ],
  );
}

/// The form's shape: a heading and two labelled fields.
class _FormSkeleton extends StatelessWidget {
  const _FormSkeleton();

  @override
  Widget build(BuildContext context) => const Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 14,
    children: [
      SteadySkeleton.line(widthFactor: 0.7, height: 32),
      SizedBox(height: 4),
      SteadySkeleton.line(widthFactor: 0.3),
      SteadySkeleton.box(height: 40),
      SteadySkeleton.line(widthFactor: 0.3),
      SteadySkeleton.box(height: 40),
    ],
  );
}
