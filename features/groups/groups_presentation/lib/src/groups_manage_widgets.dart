import 'dart:async';

import 'package:groups_presentation/src/groups_manage_copy.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// A card with a heading, for one part of managing a group.
class GroupsSection extends StatelessWidget {
  /// Creates the card.
  const GroupsSection({
    required this.children,
    this.title,
    this.hint,
    super.key,
  });

  /// The heading.
  final String? title;

  /// Under it.
  final String? hint;

  /// The rest.
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => GlassCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        if (title case final title?)
          Semantics(
            header: true,
            child: Text(
              title,
              style: context.steadyType.cardTitle.copyWith(
                color: context.steadyColors.textPrimary,
              ),
            ),
          ),
        if (hint case final hint?) Text(hint, style: context.steadyType.body),
        ...children,
      ],
    ),
  );
}

/// A row that does something: [label], with [about] under it.
///
/// With [selected] it's one of several to pick from, and read so.
class GroupsRow extends StatelessWidget {
  /// Creates a row that opens something.
  const GroupsRow({
    required this.label,
    required this.onPressed,
    this.about = '',
    super.key,
  }) : selected = null;

  /// Creates one of several to pick from.
  const GroupsRow.choice({
    required this.label,
    required bool this.selected,
    required this.onPressed,
    super.key,
  }) : about = '';

  /// What it says.
  final String label;

  /// Under it, when there's something.
  final String about;

  /// Whether it's the one picked, or `null` when it isn't a choice.
  final bool? selected;

  /// What it does, or `null` when nothing (or not now).
  final VoidCallback? onPressed;

  static const double _minHeight = 44;

  @override
  Widget build(BuildContext context) {
    final icon = switch (selected) {
      null when onPressed == null => null,
      null => LucideIcons.chevronRight,
      true => LucideIcons.circleCheck,
      false => LucideIcons.circle,
    };
    return MergeSemantics(
      child: Semantics(
        button: selected != null || onPressed != null,
        enabled: onPressed != null || selected == null ? null : false,
        selected: selected,
        inMutuallyExclusiveGroup: selected == null ? null : true,
        child: Clickable(
          enabled: onPressed != null,
          onPressed: onPressed,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: _minHeight),
            child: Row(
              spacing: 12,
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      Text(
                        label,
                        style: context.steadyType.body.copyWith(
                          color: context.steadyColors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (about.isNotEmpty)
                        Text(about, style: context.steadyType.body),
                    ],
                  ),
                ),
                if (icon != null)
                  Icon(
                    icon,
                    color: selected ?? false
                        ? context.steadyColors.accentTeal
                        : context.steadyColors.textTertiary,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Asks before something that can't simply be undone: `true` only for
/// [confirm].
Future<bool> confirmInGroups(
  BuildContext context, {
  required String title,
  required String body,
  required String confirm,
}) async =>
    await showOverlay<bool>(
      context,
      const DialogConfiguration(),
      builder: (context) => ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 360,
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
        // Scrolls at large text sizes.
        child: SingleChildScrollView(
          child: SteadyAlertDialog(
            title: Text(title),
            content: Text(body, key: const Key('groupsConfirmBody')),
            // One under the other when they don't fit side by side.
            actions: [
              Flexible(
                child: Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlineButton(
                      key: const Key('groupsConfirmCancel'),
                      onPressed: () =>
                          unawaited(closeOverlay<bool>(context, false)),
                      child: const Text(GroupsManageCopy.cancel),
                    ),
                    DestructiveButton(
                      key: const Key('groupsConfirm'),
                      onPressed: () =>
                          unawaited(closeOverlay<bool>(context, true)),
                      child: Text(confirm),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ).future ??
    false;
