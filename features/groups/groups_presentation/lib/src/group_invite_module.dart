import 'dart:async';

import 'package:failures/failures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_presentation/src/group_invite_controller.dart';
import 'package:groups_presentation/src/groups_copy.dart';
import 'package:groups_presentation/src/groups_widgets.dart';
import 'package:groups_presentation/src/my_groups_controller.dart';
import 'package:groups_presentation/src/providers.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// Invite friends (mockup 4): the group's code, Share invite, Copy code and
/// Done. For whoever runs the group.
///
/// Opening it again shows the same code while it works. One that works but
/// isn't on this iPhone is said, and a new one is made only when the person
/// chooses to turn that one off.
///
/// Knows nothing about routing (CLAUDE.md §5).
class GroupInviteModule extends ConsumerStatefulWidget {
  /// Creates the screen for the group called [groupId].
  const GroupInviteModule({
    required this.groupId,
    required this.onDone,
    required this.onConsentRequested,
    required this.contactEmail,
    required this.onEmailRequested,
    required this.linkFor,
    super.key,
  });

  /// Which group.
  final String groupId;

  /// "Done", and the back button.
  final VoidCallback onDone;

  /// Shows the consent screen, and answers whether they agreed.
  final Future<bool> Function() onConsentRequested;

  /// Where someone banned can write.
  final String contactEmail;

  /// Opens an email quoting the ban's code.
  final void Function(String? appealCode) onEmailRequested;

  /// The link that opens Join with a code filled in (#413), shared with the
  /// code. Gets `GroupInvite.displayCode`.
  final Uri Function(String code) linkFor;

  @override
  ConsumerState<GroupInviteModule> createState() => _GroupInviteModuleState();
}

class _GroupInviteModuleState extends ConsumerState<GroupInviteModule> {
  final GlobalKey _shareKey = GlobalKey();
  bool _copied = false;
  bool _shareFailed = false;

  GroupInviteControllerProvider get _provider =>
      groupInviteControllerProvider(widget.groupId);

  Future<void> _share(GroupInvite invite) async {
    final box = _shareKey.currentContext?.findRenderObject() as RenderBox?;
    final result = await ref.read(groupInviteSharerProvider)(
      GroupsCopy.shareText(
        invite,
        ref.read(groupsClockProvider)(),
        widget.linkFor(invite.displayCode),
      ),
      origin: box == null ? null : box.localToGlobal(Offset.zero) & box.size,
    );
    if (mounted) setState(() => _shareFailed = result is Err);
  }

  Future<void> _copy(GroupInvite invite) async {
    await Clipboard.setData(ClipboardData(text: invite.displayCode));
    if (mounted) setState(() => _copied = true);
  }

  Future<void> _askConsent() async {
    if (await widget.onConsentRequested() && mounted) ref.invalidate(_provider);
  }

  @override
  Widget build(BuildContext context) {
    final invite = ref.watch(_provider);
    final name = ref.watch(myGroupsProvider).value?.byId(widget.groupId)?.name;
    final busy = invite.isLoading;
    return GroupsPage(
      title: GroupsCopy.title,
      onBack: widget.onDone,
      child: SteadyLoading(
        loading: busy,
        label: GroupsCopy.loadingInvite,
        skeleton: const _InviteSkeleton(),
        child: switch (invite) {
          _ when busy => null,
          AsyncData(:final value) => _invite(value, name),
          AsyncError(error: GroupsBannedFailure(:final appealCode)) =>
            GroupsBannedView(
              appealCode: appealCode,
              contactEmail: widget.contactEmail,
              onEmailRequested: widget.onEmailRequested,
            ),
          AsyncError(error: GroupsInviteElsewhereFailure(:final message)) =>
            _elsewhere(message),
          AsyncError(:final error) => _problem(error),
          _ => null,
        },
      ),
    );
  }

  Widget _framed(List<Widget> children) => Column(
    key: const Key('groupInviteScreen'),
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 16,
    children: [
      const GroupsHeading(GroupsCopy.invite),
      ...children,
      GroupsButton.secondary(
        GroupsCopy.done,
        key: const Key('groupInviteDone'),
        onPressed: widget.onDone,
      ),
    ],
  );

  Widget _invite(GroupInvite invite, String? name) {
    final now = ref.watch(groupsClockProvider)();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        _framed([
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 10,
              children: [
                const Center(child: SteadyTortoise(size: 110)),
                if (name != null)
                  Text(
                    name,
                    style: context.steadyType.cardTitle,
                    textAlign: TextAlign.center,
                  ),
                _Code(invite.displayCode),
                Text(
                  GroupsCopy.worksFor(invite.expiresAt, now),
                  style: context.steadyType.body,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          if (_shareFailed)
            const GroupsFieldProblem(
              GroupsCopy.shareFailed,
              key: Key('groupInviteShareFailed'),
            ),
          KeyedSubtree(
            key: _shareKey,
            child: GroupsButton.primary(
              GroupsCopy.share,
              key: const Key('groupInviteShare'),
              onPressed: () => unawaited(_share(invite)),
            ),
          ),
          Semantics(
            liveRegion: _copied,
            child: GroupsButton.secondary(
              _copied ? GroupsCopy.copied : GroupsCopy.copy,
              key: const Key('groupInviteCopy'),
              onPressed: () => unawaited(_copy(invite)),
            ),
          ),
        ]),
        Text(GroupsCopy.anyone, style: context.steadyType.body),
      ],
    );
  }

  Widget _elsewhere(String message) => _framed([
    GroupsFieldProblem(message, key: const Key('groupInviteElsewhere')),
    Text(GroupsCopy.replaceWarning, style: context.steadyType.body),
    GroupsButton.primary(
      GroupsCopy.makeNewCode,
      key: const Key('groupInviteReplace'),
      onPressed: () => unawaited(ref.read(_provider.notifier).replaceInvite()),
    ),
  ]);

  Widget _problem(Object error) => _framed([
    GroupsProblem(
      error,
      onConsentRequested: () => unawaited(_askConsent()),
      onTryAgain: switch (error) {
        // Asking again can't change these.
        GroupsNotRunnerFailure() ||
        GroupsNotInGroupFailure() ||
        GroupsNotAMemberFailure() => null,
        _ => () => ref.invalidate(_provider),
      },
    ),
  ]);
}

/// The code, large, on one line at any text size, and spelled out by
/// VoiceOver.
class _Code extends StatelessWidget {
  const _Code(this.code);

  final String code;

  @override
  Widget build(BuildContext context) => Semantics(
    label:
        '${GroupsCopy.code}: ${code.replaceAll('-', '').split('').join(' ')}',
    excludeSemantics: true,
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        code,
        key: const Key('groupInviteCode'),
        maxLines: 1,
        style: context.steadyType.headline.copyWith(
          letterSpacing: 2,
          color: context.steadyColors.accentTeal,
        ),
      ),
    ),
  );
}

class _InviteSkeleton extends StatelessWidget {
  const _InviteSkeleton();

  @override
  Widget build(BuildContext context) => const Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 16,
    children: [
      SteadySkeleton.line(widthFactor: 0.6, height: 32),
      SteadySkeleton.box(height: 240, radius: SteadyRadii.card),
      SteadySkeleton.box(height: 52),
      SteadySkeleton.box(height: 52),
    ],
  );
}
