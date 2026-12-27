import 'dart:ui' show ImageFilter;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:food_log_presentation/src/food_log_copy.dart';
import 'package:food_log_presentation/src/pending_meals.dart';
import 'package:food_log_presentation/src/providers.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// The in-app banner that says an estimate came back while Steady was on
/// screen (#231; `docs/ux_practices.md`, "Work that takes a while runs in
/// the background"): "Your lunch estimate is ready. Check it, then it's
/// saved to Apple Health." with one action, Review ([onReview]), and a
/// close.
///
/// The app lays it over every screen, at the top. It shows for the meal in
/// [readyEstimateBannerProvider] while that meal is still ready, and goes
/// when the person reviews it, closes it, or the meal leaves (reviewed or
/// discarded from its row). Calm, no sound, no number judged. Renders
/// nothing where food logging isn't bound (the Mac).
class FoodEstimateReadyBanner extends ConsumerWidget {
  /// Creates the banner.
  const FoodEstimateReadyBanner({required this.onReview, super.key});

  /// Opens the meal's review, by its id.
  final ValueChanged<String> onReview;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(foodLogSupportAvailableProvider)) {
      return const SizedBox.shrink();
    }
    final mealId = ref.watch(readyEstimateBannerProvider);
    final meals = ref.watch(pendingMealsProvider).value ?? const [];
    final meal = meals
        .where(
          (meal) => meal.id == mealId && meal.status == PendingMealStatus.ready,
        )
        .firstOrNull;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return AnimatedSwitcher(
      duration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 220),
      child: meal == null
          ? const SizedBox.shrink(key: Key('foodReadyBannerHidden'))
          : SafeArea(
              key: Key('foodReadyBanner-${meal.id}'),
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: Semantics(
                      liveRegion: true,
                      container: true,
                      child: _BannerSurface(
                        key: const Key('foodReadyBanner'),
                        child: Row(
                          spacing: 10,
                          children: [
                            Expanded(
                              child: Text(
                                FoodLogCopy.readyBanner(meal.meal.createdAt),
                                key: const Key('foodReadyBannerText'),
                                style: context.steadyType.body.copyWith(
                                  color: context.steadyColors.textPrimary,
                                ),
                              ),
                            ),
                            PrimaryButton(
                              key: const Key('foodReadyBannerReview'),
                              onPressed: () {
                                ref
                                    .read(readyEstimateBannerProvider.notifier)
                                    .dismissReadyEstimate();
                                onReview(meal.id);
                              },
                              child: const Text(FoodLogCopy.reviewEstimate),
                            ),
                            Semantics(
                              label: FoodLogCopy.closeBanner,
                              button: true,
                              excludeSemantics: true,
                              child: IconButton.ghost(
                                key: const Key('foodReadyBannerClose'),
                                icon: const Icon(LucideIcons.x, size: 18),
                                onPressed: ref
                                    .read(readyEstimateBannerProvider.notifier)
                                    .dismissReadyEstimate,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}

/// The banner's surface. It floats over whatever screen is open, so it
/// blurs and fills what's behind it like the tab bar and the announcement
/// box do; a [GlassCard] is translucent and unreadable over content.
class _BannerSurface extends StatelessWidget {
  const _BannerSurface({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.all(Radius.circular(SteadyRadii.card)),
      boxShadow: [FloatingSurface.shadow(context)],
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(SteadyRadii.card),
      child: BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: FloatingSurface.blurSigma,
          sigmaY: FloatingSurface.blurSigma,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: context.steadyColors.floatingFill,
            borderRadius: BorderRadius.circular(SteadyRadii.card),
            border: Border.all(color: context.steadyColors.glassControlBorder),
          ),
          child: Padding(padding: const EdgeInsets.all(16), child: child),
        ),
      ),
    ),
  );
}
