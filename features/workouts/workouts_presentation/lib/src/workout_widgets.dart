import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';
import 'package:workouts_presentation/src/workout_copy.dart';

/// A pill the person taps to choose, shared by the plan, links and setup
/// screens. [round] makes it a circle (a day of the week).
class WorkoutChip extends StatelessWidget {
  /// Creates a chip.
  const WorkoutChip({
    required this.label,
    required this.selected,
    required this.onPressed,
    this.semanticsLabel,
    this.round = false,
    super.key,
  });

  /// The chip's text.
  final String label;

  /// Whether it's chosen.
  final bool selected;

  /// Called on tap, or `null` to disable it.
  final VoidCallback? onPressed;

  /// What VoiceOver says instead of [label], e.g. "Monday" for "M".
  final String? semanticsLabel;

  /// A circle rather than a pill.
  final bool round;

  @override
  Widget build(BuildContext context) {
    final text = Text(
      label,
      style: TextStyle(
        fontFamily: SteadyType.fontFamily,
        fontFamilyFallback: SteadyType.fontFamilyFallback,
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: selected
            ? context.steadyColors.textPrimary
            : context.steadyColors.textSecondary,
      ),
    );
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      enabled: onPressed != null,
      label: semanticsLabel ?? label,
      onTap: onPressed,
      excludeSemantics: true,
      child: Clickable(
        onPressed: onPressed,
        enabled: onPressed != null,
        mouseCursor: const WidgetStatePropertyAll(SystemMouseCursors.click),
        decoration: WidgetStatePropertyAll(
          BoxDecoration(
            color: selected
                ? context.steadyColors.accentTealTint(0.16)
                : context.steadyColors.glassControlFill,
            borderRadius: BorderRadius.circular(SteadyRadii.pill),
            border: Border.all(
              color: selected
                  ? context.steadyColors.accentTealTint(0.65)
                  : context.steadyColors.glassControlBorder,
            ),
          ),
        ),
        padding: WidgetStatePropertyAll(
          round
              ? EdgeInsets.zero
              : const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        ),
        child: round
            ? SizedBox.square(dimension: 44, child: Center(child: text))
            : text,
      ),
    );
  }
}

/// A screen's frame: title, a back button and a centred scrolling column
/// (480 px at most), like the saved foods screen.
class WorkoutScreen extends StatelessWidget {
  /// Creates the frame.
  const WorkoutScreen({
    required this.title,
    required this.onBack,
    required this.screenKey,
    required this.children,
    super.key,
  });

  /// The app bar's title.
  final String title;

  /// Back to where it was opened from.
  final VoidCallback? onBack;

  /// The list's key.
  final Key screenKey;

  /// The screen's content.
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      headers: [
        AppBar(
          title: Text(title),
          leading: [
            if (onBack != null)
              Semantics(
                label: WorkoutCopy.back,
                button: true,
                excludeSemantics: true,
                child: IconButton.ghost(
                  key: const Key('workoutBack'),
                  icon: const Icon(LucideIcons.chevronLeft),
                  onPressed: onBack,
                ),
              ),
          ],
        ),
      ],
      child: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: ListView(
              key: screenKey,
              padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
              children: children,
            ),
          ),
        ),
      ),
    );
  }
}

/// A small upper-case heading above a group.
class WorkoutEyebrow extends StatelessWidget {
  /// Creates the heading.
  const WorkoutEyebrow(this.text, {super.key});

  /// Its text, upper-cased on screen.
  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text.toUpperCase(), style: context.steadyType.eyebrow);
}
