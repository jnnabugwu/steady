import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_presentation/src/delete_group_data_controller.dart';
import 'package:groups_presentation/src/groups_manage_copy.dart';
import 'package:groups_presentation/src/groups_manage_widgets.dart';
import 'package:groups_presentation/src/providers.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// Settings → Groups (#412, iPhone only): what Steady's server keeps, and
/// "Delete my group data", which asks once more.
///
/// Always there where Groups are bound, whoever is asking: it works without
/// consent, while Groups are switched off, and for someone in no group,
/// whose name the server may still have. It sends nothing until they
/// confirm. Renders nothing where Groups aren't bound (the Mac).
class GroupsSettingsCard extends ConsumerWidget {
  /// Creates the card.
  const GroupsSettingsCard({this.children = const [], super.key});

  /// Other Groups settings, between what's kept and deleting it: the wave
  /// notifications switch (#414).
  final List<Widget> children;

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final sure = await confirmInGroups(
      context,
      title: GroupsManageCopy.deleteTitle,
      body: GroupsManageCopy.deleteBody,
      confirm: GroupsManageCopy.deleteConfirm,
    );
    if (!sure || !context.mounted) return;
    await ref
        .read(deleteGroupDataControllerProvider.notifier)
        .deleteGroupData();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(groupsSupportAvailableProvider)) {
      return const SizedBox.shrink();
    }
    final deleting = ref.watch(deleteGroupDataControllerProvider);
    final destructive = Theme.of(context).colorScheme.destructive;
    final status = switch (deleting) {
      AsyncData(value: true) => GroupsManageCopy.deleted,
      AsyncError(:final error) => GroupsManageCopy.deleteProblem(error),
      _ => null,
    };
    return SteadyCard(
      key: const Key('groupsSettingsCard'),
      child: SteadyLoading(
        loading: deleting.isLoading,
        label: GroupsManageCopy.deleting,
        barOffset: SteadyLoading.barOffsetInPadding(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              GroupsManageCopy.settingsTitle,
              style: SteadyType.cardTitle,
            ),
            for (final line in const [
              GroupsManageCopy.settingsIntro,
              GroupsConsent.keeps,
              GroupsConsent.howLong,
            ]) ...[
              const SizedBox(height: 8),
              Text(line, style: SteadyType.body),
            ],
            for (final child in children) ...[
              const SizedBox(height: 16),
              child,
            ],
            const SizedBox(height: 16),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: OutlineButton(
                key: const Key('groupsDeleteData'),
                leading: Icon(LucideIcons.trash2, color: destructive),
                onPressed: deleting.isLoading
                    ? null
                    : () => unawaited(_delete(context, ref)),
                child: Text(
                  GroupsManageCopy.deleteData,
                  style: TextStyle(color: destructive),
                ),
              ),
            ),
            if (status != null) ...[
              const SizedBox(height: 8),
              Semantics(
                liveRegion: true,
                child: Text(
                  status,
                  key: const Key('groupsDeleteStatus'),
                  style: SteadyType.body,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
