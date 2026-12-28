import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_presentation/src/food_estimate_consent_controller.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// The food-estimate consent screen (App Store 5.1.2): what an estimate
/// sends (the photo, or the words typed or said), to whom (Steady's server,
/// then Anthropic) and what never leaves the iPhone, before anything is
/// sent. The words are [FoodEstimateConsent]'s; one consent covers photos
/// and descriptions.
///
/// Shown the first time someone asks for an estimate, after the paywall
/// (the app's `unlockFoodEstimate`), and when Settings → Food estimates is
/// turned on. **Nothing is sent before "Allow and continue"**, which
/// records agreement to [FoodEstimateConsent.currentVersion]
/// (`giveFoodEstimateConsent`) and then calls [onConsentGiven]. **Not now**
/// ([onNotNow], also the close button) leaves estimates off and changes
/// nothing; adding by hand works either way.
///
/// Anthropic's retention terms are said in full, with the privacy policy
/// linked under them ([onPrivacyPolicyRequested]).
///
/// Knows nothing about routing (CLAUDE.md §5): the app layer decides where
/// each answer goes. Built from `shadcn_flutter` and `ui_kit` only.
class FoodEstimateConsentModule extends ConsumerWidget {
  /// Creates the consent screen.
  const FoodEstimateConsentModule({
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

  Future<void> _allow(WidgetRef ref) async {
    await ref
        .read(foodEstimateConsentGivenProvider.notifier)
        .giveFoodEstimateConsent();
    if (!ref.context.mounted) return;
    if (isFoodEstimateConsentGiven(
      ref.read(foodEstimateConsentGivenProvider),
    )) {
      onConsentGiven();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final consent = ref.watch(foodEstimateConsentGivenProvider);
    final saving = consent.isLoading;
    final primary = context.steadyType.body.copyWith(
      color: context.steadyColors.textPrimary,
    );

    return Scaffold(
      headers: [
        AppBar(
          backgroundColor: context.steadyColors.bgScreen,
          leading: [
            Semantics(
              label: 'Close',
              button: true,
              child: IconButton.ghost(
                key: const Key('foodConsentClose'),
                icon: const Icon(LucideIcons.x),
                // Not mid-save: the answer being written is the one shown.
                onPressed: saving ? null : onNotNow,
              ),
            ),
          ],
          title: const Text('Log food'),
        ),
      ],
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          key: const Key('foodConsentScroll'),
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: maxWidth),
              child: Column(
                key: const Key('foodConsentScreen'),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      FoodEstimateConsent.title,
                      style: context.steadyType.headline,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(FoodEstimateConsent.intro, style: primary),
                  const SizedBox(height: 12),
                  for (final line in FoodEstimateConsent.staysOnPhone)
                    Padding(
                      padding: const EdgeInsets.only(left: 4, bottom: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 10,
                        children: [
                          ExcludeSemantics(
                            child: Text('•', style: context.steadyType.body),
                          ),
                          Expanded(
                            child: Text(line, style: context.steadyType.body),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 8),
                  Text(
                    FoodEstimateConsent.retention,
                    key: const Key('foodConsentRetention'),
                    style: context.steadyType.body,
                  ),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 44),
                      child: GhostButton(
                        key: const Key('foodConsentPrivacy'),
                        onPressed: onPrivacyPolicyRequested,
                        trailing: const Icon(LucideIcons.chevronRight),
                        child: const Text(FoodEstimateConsent.privacyPolicy),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    FoodEstimateConsent.closing,
                    style: context.steadyType.body,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    FoodEstimateConsent.byHand,
                    style: context.steadyType.body,
                  ),
                  const SizedBox(height: 28),
                  if (consent case AsyncError()) ...[
                    Text(
                      "Couldn't save that on this iPhone. Try again.",
                      key: const Key('foodConsentError'),
                      style: context.steadyType.body,
                    ),
                    const SizedBox(height: 12),
                  ],
                  SizedBox(
                    height: 52,
                    child: PrimaryButton(
                      key: const Key('foodConsentAllow'),
                      onPressed: saving ? null : () => unawaited(_allow(ref)),
                      child: const Center(
                        child: Text(FoodEstimateConsent.allow),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 52,
                    child: OutlineButton(
                      key: const Key('foodConsentNotNow'),
                      onPressed: saving ? null : onNotNow,
                      child: const Center(
                        child: Text(FoodEstimateConsent.notNow),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
