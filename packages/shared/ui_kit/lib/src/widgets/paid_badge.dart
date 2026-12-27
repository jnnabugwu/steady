import 'package:shadcn_flutter/shadcn_flutter.dart';

import 'package:ui_kit/src/design_tokens.dart';
import 'package:ui_kit/src/steady_palette.dart';

/// A small pill marking what comes with Steady's subscription: the coach,
/// including the weekly coach check-in (docs/design/onboarding.md, "The
/// coach steps are marked paid").
///
/// The wording is [text], one constant: "Subscription", the paywall's own
/// word for it (#183). Never "Plus" or "upgrade": the coach is the main
/// thing Steady does, not an add-on.
///
/// Drawn in the coach card's colours (the teal tint), so it reads as part
/// of the coach rather than as a warning. Screen readers hear [text].
///
/// [short] draws "Paid" instead, for a place too narrow for the word
/// (the + sheet's tiles, #310). Screen readers still hear [text].
class PaidBadge extends StatelessWidget {
  /// Creates the badge.
  const PaidBadge({this.short = false, super.key});

  /// Whether to draw [shortText] instead of [text].
  final bool short;

  /// The badge's wording.
  static const text = 'Subscription';

  /// What [short] draws.
  static const shortText = 'Paid';

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: text,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: context.steadyColors.coachCardFill,
          borderRadius: BorderRadius.circular(SteadyRadii.pill),
          border: Border.all(color: context.steadyColors.coachCardBorder),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
          child: Text(
            short ? shortText : text,
            maxLines: 1,
            style: TextStyle(
              fontFamily: SteadyType.fontFamily,
              fontFamilyFallback: SteadyType.fontFamilyFallback,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.2,
              color: context.steadyColors.accentTealHover,
            ),
          ),
        ),
      ),
    );
  }
}
