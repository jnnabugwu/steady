import 'dart:async';

import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:steady/usage_sharing.dart';
import 'package:ui_kit/ui_kit.dart';

/// Settings' "Usage sharing" section, on App Store and TestFlight installs:
/// what usage sharing sends, and the switch that turns it off
/// ([UsageSharingController]). Renders nothing where sharing isn't offered
/// (the Mac, a build without a PostHog key, an install whose source can't
/// be read), while the status is loading, and if it couldn't be read.
class UsageSharingCard extends ConsumerWidget {
  /// Creates the card.
  const UsageSharingCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sharing = ref.watch(usageSharingControllerProvider);
    final status = sharing.value;
    if (status == null || status == UsageSharingStatus.notOffered) {
      return const SizedBox.shrink();
    }
    final controller = ref.read(usageSharingControllerProvider.notifier);
    return SteadyCard(
      key: const Key('usageSharingCard'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MergeSemantics(
            child: SteadySectionTitle(
              'Usage sharing',
              trailing: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: Switch(
                  key: const Key('usageSharingSwitch'),
                  value: status == UsageSharingStatus.on,
                  onChanged: sharing.isLoading
                      ? null
                      : (on) => unawaited(
                          on
                              ? controller.turnOnUsageSharing()
                              : controller.turnOffUsageSharing(),
                        ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Anonymous events, like a check-in being saved, go to PostHog. '
            'Never your numbers, Health data, cravings or conversations with '
            'Charles.',
            style: context.steadyType.body,
          ),

          if (sharing case AsyncError(error: final Failure failure)) ...[
            const SizedBox(height: 12),
            Text(
              "Couldn't save that: ${failure.message}",
              key: const Key('usageSharingError'),
              style: context.steadyType.body,
            ),
          ],
        ],
      ),
    );
  }
}
