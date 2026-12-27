import 'package:shadcn_flutter/shadcn_flutter.dart';

import 'package:ui_kit/src/design_tokens.dart';
import 'package:ui_kit/src/steady_palette.dart';

/// Steady's progress bar (`docs/ux_practices.md`, "Loading: a progress bar
/// and a skeleton"): a thin [SteadyColors.accentTeal] bar across the top of
/// the area that's loading, over shadcn_flutter's [LinearProgressIndicator].
///
/// - [value] `null` is indeterminate: there are no real steps (a single
///   read from disk or HealthKit). Never pass a made-up percentage.
/// - [value] 0 to 1 is determinate: the steps are real (pages of a PDF).
///   For stages that can't be measured inside, use
///   `SteadyStagedProgressBar`, which eases toward each stage's mark.
///
/// Screen readers get [label] ("Loading your week") and, when determinate,
/// the value as a percentage. The bar stays with Reduce Motion on: it's the
/// one sign that something is happening.
///
/// Screens usually don't place it themselves: `SteadyLoading` shows it with
/// the 300 ms / 500 ms timing.
class SteadyProgressBar extends StatelessWidget {
  /// Creates a progress bar read as [label]; indeterminate unless [value]
  /// is given.
  const SteadyProgressBar({required this.label, this.value, super.key})
    : assert(
        value == null || (value >= 0 && value <= 1),
        'SteadyProgressBar value runs from 0 to 1.',
      );

  /// What VoiceOver reads: "Loading" and what's loading, e.g. "Loading
  /// your week".
  final String label;

  /// How far along, 0 to 1, or `null` for indeterminate.
  final double? value;

  /// The bar's height.
  static const double height = 3;

  /// The track behind the bar: the teal at 0.18.
  static Color trackColor(BuildContext context) =>
      context.steadyColors.accentTealTint(0.18);

  /// The value VoiceOver reads for a determinate bar ("40%"), or `null`.
  static String? semanticsValueFor(double? value) =>
      value == null ? null : '${(value * 100).round()}%';

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: label,
      value: semanticsValueFor(value),
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: LinearProgressIndicator(
          value: value,
          theme: LinearProgressIndicatorTheme(
            color: context.steadyColors.accentTeal,
            backgroundColor: trackColor(context),
            minHeight: height,
            borderRadius: BorderRadius.circular(height / 2),
          ),
        ),
      ),
    );
  }
}
