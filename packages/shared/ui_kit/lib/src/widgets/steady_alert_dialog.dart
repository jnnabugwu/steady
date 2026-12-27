import 'package:shadcn_flutter/shadcn_flutter.dart';

import 'package:ui_kit/src/design_tokens.dart';

/// shadcn's [AlertDialog] with [SteadyRadii.card] corners.
///
/// The dialog takes its corners from the theme and nothing else
/// (`radiusXxl`), so this sets the theme for the dialog's own surface and
/// puts the app's back for what's inside it.
class SteadyAlertDialog extends StatelessWidget {
  /// Creates a dialog.
  const SteadyAlertDialog({this.title, this.content, this.actions, super.key});

  /// The heading.
  final Widget? title;

  /// What it says.
  final Widget? content;

  /// Its buttons.
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget inside(Widget child) => Theme(data: theme, child: child);
    return Theme(
      // radiusXxl is the multiplier times 24.
      data: theme.copyWith(radius: () => SteadyRadii.card / 24),
      child: AlertDialog(
        title: title == null ? null : inside(title!),
        content: content == null ? null : inside(content!),
        actions: [
          for (final action in actions ?? const <Widget>[])
            // A Flexible has to stay the row's own child.
            if (action is Flexible)
              Flexible(
                key: action.key,
                flex: action.flex,
                fit: action.fit,
                child: inside(action.child),
              )
            else
              inside(action),
        ],
      ),
    );
  }
}
