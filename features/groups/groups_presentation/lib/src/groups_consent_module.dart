import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_presentation/src/groups_consent_controller.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// The Groups consent screen (mockup 2): what friends see, what they never
/// see, what Steady's server keeps, and that wave notifications are on. The
/// words are [GroupsConsent]'s.
///
/// Shown before someone starts or joins their first group. **Nothing is
/// sent before "Agree and continue"**, which records agreement to
/// [GroupsConsent.currentVersion] and then calls [onConsentGiven]. **Not
/// now** ([onNotNow], also the close button) changes nothing.
///
/// Knows nothing about routing (CLAUDE.md §5).
class GroupsConsentModule extends ConsumerWidget {
  /// Creates the consent screen.
  const GroupsConsentModule({
    required this.onConsentGiven,
    required this.onNotNow,
    required this.onPrivacyPolicyRequested,
    super.key,
  });

  /// Called once the agreement is saved.
  final void Function() onConsentGiven;

  /// Called by "Not now" or the close button. Nothing was changed.
  final void Function() onNotNow;

  /// Opens Steady's privacy policy.
  final void Function() onPrivacyPolicyRequested;

  /// Keeps the text phone-width on a wide window.
  static const double maxWidth = 480;

  Future<void> _agree(WidgetRef ref) async {
    await ref.read(groupsConsentGivenProvider.notifier).giveGroupsConsent();
    if (!ref.context.mounted) return;
    if (isGroupsConsentGiven(ref.read(groupsConsentGivenProvider))) {
      onConsentGiven();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final consent = ref.watch(groupsConsentGivenProvider);
    final saving = consent.isLoading;

    return SteadyFlatSections(
      child: Scaffold(
        headers: [
          AppBar(
            backgroundColor: context.steadyColors.bgScreen,
            leading: [
              Semantics(
                label: 'Close',
                button: true,
                child: IconButton.ghost(
                  key: const Key('groupsConsentClose'),
                  icon: const Icon(LucideIcons.x),
                  // Not mid-save: the answer being written is the one shown.
                  onPressed: saving ? null : onNotNow,
                ),
              ),
            ],
            title: const Text('Groups'),
          ),
        ],
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            key: const Key('groupsConsentScroll'),
            padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: maxWidth),
                child: Column(
                  key: const Key('groupsConsentScreen'),
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        GroupsConsent.title,
                        style: context.steadyType.headline,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const _Section(
                      title: GroupsConsent.sharedTitle,
                      lines: GroupsConsent.shared,
                    ),
                    const SizedBox(height: SteadyFlatSections.spacing),
                    const _Section(
                      title: GroupsConsent.neverSharedTitle,
                      lines: GroupsConsent.neverShared,
                    ),
                    const SizedBox(height: SteadyFlatSections.spacing),
                    const _Section(
                      title: GroupsConsent.keptTitle,
                      lines: GroupsConsent.kept,
                    ),
                    const SizedBox(height: SteadyFlatSections.spacing),
                    const _Section(
                      title: GroupsConsent.wavesTitle,
                      lines: [GroupsConsent.waves],
                      bullets: false,
                    ),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 44),
                        child: GhostButton(
                          key: const Key('groupsConsentPrivacy'),
                          onPressed: onPrivacyPolicyRequested,
                          trailing: const Icon(LucideIcons.chevronRight),
                          child: const Text(GroupsConsent.privacyPolicy),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (consent case AsyncError()) ...[
                      Text(
                        "Couldn't save that on this iPhone. Try again.",
                        key: const Key('groupsConsentError'),
                        style: context.steadyType.body,
                      ),
                      const SizedBox(height: 12),
                    ],
                    ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 52),
                      child: PrimaryButton(
                        key: const Key('groupsConsentAgree'),
                        onPressed: saving ? null : () => unawaited(_agree(ref)),
                        child: const Center(child: Text(GroupsConsent.agree)),
                      ),
                    ),
                    const SizedBox(height: 10),
                    ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 52),
                      child: OutlineButton(
                        key: const Key('groupsConsentNotNow'),
                        onPressed: saving ? null : onNotNow,
                        child: const Center(child: Text(GroupsConsent.notNow)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A card with a heading and its lines, bulleted unless there's only prose.
class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.lines,
    this.bullets = true,
  });

  final String title;
  final List<String> lines;
  final bool bullets;

  @override
  Widget build(BuildContext context) => GlassCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: context.steadyType.cardTitle.copyWith(
              color: context.steadyColors.textPrimary,
            ),
          ),
        ),
        for (final line in lines)
          if (bullets)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 10,
              children: [
                ExcludeSemantics(
                  child: Text('•', style: context.steadyType.body),
                ),
                Expanded(child: Text(line, style: context.steadyType.body)),
              ],
            )
          else
            Text(line, style: context.steadyType.body),
      ],
    ),
  );
}
