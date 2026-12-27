import 'package:shadcn_flutter/shadcn_flutter.dart';

import 'package:ui_kit/src/steady_palette.dart';

/// A section's title on a screen with no cards (#492), read as a heading,
/// with room for a [SteadyLink] at the end.
class SteadySectionTitle extends StatelessWidget {
  /// Creates a title reading [text].
  const SteadySectionTitle(this.text, {this.trailing, super.key});

  /// The title.
  final String text;

  /// At the end of the line, or `null` for nothing.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final title = Semantics(
      header: true,
      child: Text(text, style: context.steadyType.cardTitle),
    );
    final end = trailing;
    if (end == null) return title;
    return Row(
      children: [
        Expanded(child: title),
        end,
      ],
    );
  }
}

/// Words that do something: teal, with no fill or border, 44 px tall.
class SteadyLink extends StatelessWidget {
  /// Creates a link reading [text].
  const SteadyLink(
    this.text, {
    required this.onPressed,
    this.color,
    this.chevron = false,
    this.atEnd = false,
    super.key,
  });

  /// What it says.
  final String text;

  /// Tapped, or `null` while it can't be.
  final VoidCallback? onPressed;

  /// The words' color, or `null` for the link teal.
  final Color? color;

  /// Whether a chevron follows the words: it opens a screen.
  final bool chevron;

  /// Whether it's at the end of a line, so short words end with it.
  final bool atEnd;

  @override
  Widget build(BuildContext context) {
    final color = this.color ?? context.steadyColors.accentTealHover;
    return Semantics(
      button: true,
      enabled: onPressed != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPressed,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: atEnd
                ? MainAxisAlignment.end
                : MainAxisAlignment.start,
            spacing: 4,
            children: [
              Flexible(
                child: Text(
                  text,
                  style: context.steadyType.body.copyWith(
                    fontSize: 16,
                    height: 1.3,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
              ),
              if (chevron)
                Icon(LucideIcons.chevronRight, size: 16, color: color),
            ],
          ),
        ),
      ),
    );
  }
}

/// One line of a list on a screen with no cards (#492): a label, a value at
/// the end, and a hairline under it. With [onPressed] it's a button, with a
/// chevron.
class SteadyRow extends StatelessWidget {
  /// Creates a row for [label].
  const SteadyRow({
    required this.label,
    this.detail,
    this.value,
    this.valueColor,
    this.leading,
    this.trailing,
    this.onPressed,
    this.divider = true,
    this.semanticsLabel,
    super.key,
  });

  /// What the row is.
  final String label;

  /// Smaller, under [label].
  final String? detail;

  /// At the end of the line, such as "1,240 cal".
  final String? value;

  /// [value]'s color, or `null` for the main text's.
  final Color? valueColor;

  /// Before [label], such as an icon.
  final Widget? leading;

  /// After [value], in the chevron's place.
  final Widget? trailing;

  /// Tapped, or `null` for a row that isn't a button.
  final VoidCallback? onPressed;

  /// Whether there's a hairline under it: not for the last of a list.
  final bool divider;

  /// Read instead of the label, detail and value.
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.steadyColors;
    final body = context.steadyType.body.copyWith(height: 1.3);
    final value = this.value;
    final detail = this.detail;
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      spacing: 2,
      children: [
        Text(
          label,
          style: body.copyWith(fontSize: 16, color: colors.textPrimary),
        ),
        if (detail != null) Text(detail, style: body.copyWith(fontSize: 14)),
      ],
    );
    final end = value == null
        ? null
        : Text(
            value,
            style: context.steadyType.metricValue.copyWith(
              fontSize: 17,
              color: valueColor ?? colors.textPrimary,
            ),
          );
    // The value goes under the label once large text leaves too little room
    // beside it.
    final large = MediaQuery.textScalerOf(context).scale(16) > 22;
    final row = DecoratedBox(
      decoration: BoxDecoration(
        border: divider
            ? Border(bottom: BorderSide(color: colors.borderSubtle))
            : null,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            spacing: 12,
            children: [
              ?leading,
              Expanded(
                child: end == null || !large
                    ? words
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [words, end],
                      ),
              ),
              if (end != null && !large) end,
              if (trailing != null)
                trailing!
              else if (this.onPressed != null)
                Icon(
                  LucideIcons.chevronRight,
                  size: 16,
                  color: colors.textMuted,
                ),
            ],
          ),
        ),
      ),
    );
    final onPressed = this.onPressed;
    final read = semanticsLabel;
    if (onPressed == null) {
      if (trailing != null) return row;
      return read == null
          ? MergeSemantics(child: row)
          : Semantics(
              container: true,
              label: read,
              excludeSemantics: true,
              child: row,
            );
    }
    final button = Semantics(
      container: true,
      button: true,
      label: read,
      excludeSemantics: read != null,
      onTap: onPressed,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPressed,
        child: row,
      ),
    );
    // One thing to read, unless there's something else to tap in it.
    return trailing == null ? MergeSemantics(child: button) : button;
  }
}
