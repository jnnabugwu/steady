import 'package:flutter/widgets.dart';

/// Closes the keyboard when the person taps outside the field they're typing
/// in (#382).
///
/// iOS's number pad has no Done key, so without this there's no way to put
/// it away. It's one widget around the whole app (`ShadcnApp.router`'s
/// `builder`), not a copy per screen.
///
/// The tap is only seen where nothing else wants it: a field keeps its focus
/// when tapped (so moving between fields doesn't close and reopen the
/// keyboard), and a button under the finger still gets its tap first time.
/// What's typed stays where it is; only the focus goes.
class DismissKeyboardOnTap extends StatelessWidget {
  /// Wraps [child].
  const DismissKeyboardOnTap({required this.child, super.key});

  /// What the tap is listened for over: usually the whole app.
  final Widget child;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.translucent,
    onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
    child: child,
  );
}
