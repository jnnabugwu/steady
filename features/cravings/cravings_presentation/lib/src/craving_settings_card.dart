import 'dart:async';

import 'package:cravings_presentation/src/craving_history_controller.dart';
import 'package:cravings_presentation/src/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// ANAD's eating disorders helpline page (US; checked 2026-10-23). The
/// research's "when and how to point to help" names ANAD for the US; NEDA's
/// own helpline closed in 2023.
final Uri anadHelplineUri = Uri.parse(
  'https://anad.org/get-support/eating-disorders-helpline/',
);

/// Settings' "Cravings" card (iPhone only): where craving check-ins are
/// kept, "Delete craving history" (asks first), and a gentle, always-there
/// pointer to help (docs/research/craving_support.md §4). An offer, not a
/// flag: it's shown to everyone, never triggered by what was logged.
///
/// Renders nothing unless [cravingSupportAvailableProvider] is `true`. The
/// app layer composes it into the settings screen's `sections`.
class CravingSettingsCard extends ConsumerStatefulWidget {
  /// Creates the card.
  const CravingSettingsCard({super.key});

  @override
  ConsumerState<CravingSettingsCard> createState() =>
      _CravingSettingsCardState();
}

class _CravingSettingsCardState extends ConsumerState<CravingSettingsCard> {
  // Pure UI state (CLAUDE.md §4): whether the help link failed to open.
  bool _linkFailed = false;

  Future<void> _confirmAndDelete() async {
    final confirmed = await showOverlay<bool>(
      context,
      const DialogConfiguration(),
      builder: (context) => SteadyAlertDialog(
        title: const Text('Delete craving history?'),
        content: const Text(
          'This removes every craving check-in on this iPhone. It can’t be '
          'undone.',
        ),
        actions: [
          OutlineButton(
            key: const Key('cravingDeleteCancel'),
            onPressed: () => unawaited(closeOverlay<bool>(context, false)),
            child: const Text('Cancel'),
          ),
          DestructiveButton(
            key: const Key('cravingDeleteConfirm'),
            onPressed: () => unawaited(closeOverlay<bool>(context, true)),
            child: const Text('Delete'),
          ),
        ],
      ),
    ).future;
    if (confirmed != true || !mounted) return;
    await ref
        .read(cravingHistoryControllerProvider.notifier)
        .deleteCravingHistory();
  }

  Future<void> _openHelp() async {
    setState(() => _linkFailed = false);
    bool opened;
    try {
      opened = await ref.read(cravingLinkOpenerProvider)(anadHelplineUri);
    } on Object {
      opened = false;
    }
    if (mounted && !opened) setState(() => _linkFailed = true);
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(cravingSupportAvailableProvider)) {
      return const SizedBox.shrink();
    }
    final history = ref.watch(cravingHistoryControllerProvider);
    final destructive = Theme.of(context).colorScheme.destructive;
    final status = switch (history) {
      AsyncData(value: true) => 'Craving history deleted.',
      AsyncError() => "Couldn't delete craving history. Try again.",
      _ => null,
    };

    return SteadyCard(
      key: const Key('cravingSettingsCard'),
      // Nothing new to show while deleting: the bar on the card, and the
      // button disabled at its size (docs/ux_practices.md, "Loading").
      child: SteadyLoading(
        loading: history.isLoading,
        label: 'Deleting craving history',
        barOffset: SteadyLoading.barOffsetInPadding(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Cravings', style: context.steadyType.cardTitle),
            const SizedBox(height: 8),

            SteadyLink(
              'Delete craving history',
              key: const Key('cravingDeleteHistoryButton'),
              onPressed: history.isLoading
                  ? null
                  : () => unawaited(_confirmAndDelete()),
              color: destructive,
            ),
            if (status != null) ...[
              const SizedBox(height: 8),
              Text(
                status,
                key: const Key('cravingDeleteStatus'),
                style: context.steadyType.body,
              ),
            ],
            const SizedBox(height: 8),
            Text(
              'If food ever feels out of control, ANAD’s free eating '
              'disorders helpline is open on weekdays at 1-888-375-7767.',
              key: const Key('cravingHelpLine'),
              style: context.steadyType.body,
            ),
            const SizedBox(height: 4),
            Text(
              'In a crisis, call or text 988.',
              style: context.steadyType.body,
            ),

            SteadyLink(
              'ANAD helpline',
              key: const Key('cravingHelpLink'),
              onPressed: () => unawaited(_openHelp()),
              chevron: true,
            ),
            if (_linkFailed) ...[
              const SizedBox(height: 8),
              Text(
                "Couldn't open the link. ANAD's helpline is at anad.org.",
                key: const Key('cravingHelpLinkError'),
                style: context.steadyType.body,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
