import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_presentation/src/groups_manage_copy.dart';
import 'package:groups_presentation/src/groups_manage_widgets.dart';
import 'package:groups_presentation/src/groups_widgets.dart';
import 'package:groups_presentation/src/manage_group_controller.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// Reports the name of a member or a group (#412): one of four reasons and
/// nothing to type, then "Sent. We'll look within 2 days."
class GroupReportForm extends ConsumerStatefulWidget {
  /// Creates the form about the member called [aboutId].
  const GroupReportForm.member(this.aboutId, {super.key}) : aboutGroup = false;

  /// Creates the form about the group called [aboutId].
  const GroupReportForm.group(this.aboutId, {super.key}) : aboutGroup = true;

  /// Who or what it's about.
  final String aboutId;

  /// Whether that's a group.
  final bool aboutGroup;

  @override
  ConsumerState<GroupReportForm> createState() => _GroupReportFormState();
}

class _GroupReportFormState extends ConsumerState<GroupReportForm> {
  GroupReportReason? _reason;

  void _send(GroupReportReason reason) {
    final reports = ref.read(
      groupReportControllerProvider(widget.aboutId).notifier,
    );
    unawaited(
      widget.aboutGroup
          ? reports.reportGroup(reason)
          : reports.reportMember(reason),
    );
  }

  @override
  Widget build(BuildContext context) {
    final report = ref.watch(groupReportControllerProvider(widget.aboutId));
    final sent = report.value ?? false;
    final reason = _reason;
    return SteadyLoading(
      loading: report.isLoading,
      label: GroupsManageCopy.sendingReport,
      child: GroupsSection(
        title: GroupsManageCopy.report,
        hint: sent
            ? null
            : widget.aboutGroup
            ? GroupsManageCopy.reportGroupHint
            : GroupsManageCopy.reportMemberHint,
        children: sent
            ? const [
                GroupsFieldProblem(
                  GroupsManageCopy.reportSent,
                  key: Key('groupReportSent'),
                ),
              ]
            : [
                for (final choice in GroupReportReason.values)
                  GroupsRow.choice(
                    key: Key('groupReport_${choice.name}'),
                    label: GroupsManageCopy.reason(choice),
                    selected: choice == reason,
                    onPressed: report.isLoading
                        ? null
                        : () => setState(() => _reason = choice),
                  ),
                if (report case AsyncError(:final error))
                  GroupsFieldProblem(
                    GroupsManageCopy.problem(error),
                    key: const Key('groupReportProblem'),
                  ),
                GroupsButton.secondary(
                  GroupsManageCopy.sendReport,
                  key: const Key('groupReportSend'),
                  onPressed: reason == null || report.isLoading
                      ? null
                      : () => _send(reason),
                ),
              ],
      ),
    );
  }
}
