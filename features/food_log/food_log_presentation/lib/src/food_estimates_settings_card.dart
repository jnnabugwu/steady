import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_presentation/src/food_estimate_consent_controller.dart';
import 'package:food_log_presentation/src/providers.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// Settings' "Food estimates" card (iPhone only): the switch that turns
/// estimates on or off, and one line on what they send.
///
/// **The switch** shows whether consent for the current version is given
/// ([foodEstimateConsentGivenProvider], [isFoodEstimateConsentGiven]).
/// Turning it on calls [onConsentRequested], which the app wires to
/// `unlockFoodEstimate` (the paywall while not subscribed, then the
/// consent screen); nothing changes unless the person allows it there.
/// Turning it off withdraws at once (`withdrawFoodEstimateConsent`), so an
/// estimate waiting its turn is refused before it's sent. Adding by hand
/// works either way.
///
/// Renders nothing unless [foodLogSupportAvailableProvider] is `true`. The
/// app layer composes it into the settings screen's `sections`.
class FoodEstimatesSettingsCard extends ConsumerWidget {
  /// Creates the card.
  const FoodEstimatesSettingsCard({
    required this.onConsentRequested,
    super.key,
  });

  /// Called when the switch is turned on: open the consent screen (after
  /// the paywall, while not subscribed). The switch follows the answer by
  /// itself.
  final void Function() onConsentRequested;

  void _withdraw(WidgetRef ref) => unawaited(
    ref
        .read(foodEstimateConsentGivenProvider.notifier)
        .withdrawFoodEstimateConsent(),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(foodLogSupportAvailableProvider)) {
      return const SizedBox.shrink();
    }
    final consent = ref.watch(foodEstimateConsentGivenProvider);

    return SteadyCard(
      key: const Key('foodEstimatesSettingsCard'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Food estimates', style: context.steadyType.cardTitle),
          const SizedBox(height: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Switch(
              key: const Key('foodEstimatesSwitch'),
              value: isFoodEstimateConsentGiven(consent),
              onChanged: consent.isLoading
                  ? null
                  : (on) => on ? onConsentRequested() : _withdraw(ref),
              trailing: Text('Estimate meals', style: context.steadyType.body),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            FoodEstimateConsent.settingsLine,
            key: const Key('foodEstimatesLine'),
            style: context.steadyType.body,
          ),
          // A save that didn't work. Estimates are off here either way, so
          // the one retry is the safe one: saving "off" again.
          if (consent case AsyncError()) ...[
            const SizedBox(height: 8),
            Text(
              "Couldn't save that on this iPhone. Estimates are off for now; "
              'save it again so they stay off.',
              key: const Key('foodEstimatesError'),
              style: context.steadyType.body,
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 44,
              child: OutlineButton(
                key: const Key('foodEstimatesRetry'),
                onPressed: () => _withdraw(ref),
                child: const Text('Save again'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
