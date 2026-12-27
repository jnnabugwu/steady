import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:food_log_presentation/src/food_log_copy.dart';
import 'package:food_log_presentation/src/saved_foods.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// How long the undo banner stays up.
const foodLoggedBannerDuration = Duration(seconds: 6);

OverlayEntry? _shownBanner;

/// Shows the undo banner (#237) over everything, [bottom] above the
/// screen's bottom edge (the app passes the tab bar's height): "Logged
/// Oatmeal", with **Undo**, which removes what [logged] saved from Apple
/// Health. It goes after [foodLoggedBannerDuration], or a moment after an
/// undo. A new banner replaces one still showing. [onUndone] runs once the
/// food is removed, so the app re-reads what depends on Health.
void showFoodLoggedBanner(
  BuildContext context,
  QuickLogged logged, {
  required double bottom,
  VoidCallback? onUndone,
}) {
  _shownBanner?.remove();
  late final OverlayEntry entry;
  entry = OverlayEntry(
    // Only the card takes taps: the rest of the screen stays usable.
    builder: (context) => Align(
      alignment: Alignment.bottomCenter,
      child: Padding(
        padding: EdgeInsets.fromLTRB(12, 0, 12, bottom),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: FoodLoggedBanner(
            logged: logged,
            onUndone: onUndone,
            onDismissed: () {
              if (_shownBanner == entry) {
                entry.remove();
                _shownBanner = null;
              }
            },
          ),
        ),
      ),
    ),
  );
  _shownBanner = entry;
  Overlay.of(context, rootOverlay: true).insert(entry);
}

/// The undo banner's card (#237): what was logged, and **Undo**. Calls
/// [onDismissed] when its time is up. Undo deletes [logged]'s entries from
/// Apple Health (`QuickLogController.undoQuickLog`), says so, then goes.
class FoodLoggedBanner extends ConsumerStatefulWidget {
  /// Creates the banner.
  const FoodLoggedBanner({
    required this.logged,
    required this.onDismissed,
    this.onUndone,
    super.key,
  });

  /// What one tap logged.
  final QuickLogged logged;

  /// Called when it should go.
  final VoidCallback onDismissed;

  /// Called once the food was removed from Health.
  final VoidCallback? onUndone;

  @override
  ConsumerState<FoodLoggedBanner> createState() => _FoodLoggedBannerState();
}

class _FoodLoggedBannerState extends ConsumerState<FoodLoggedBanner> {
  Timer? _timer;
  bool? _undone;

  @override
  void initState() {
    super.initState();
    _dismissAfter(foodLoggedBannerDuration);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _dismissAfter(Duration wait) {
    _timer?.cancel();
    _timer = Timer(wait, widget.onDismissed);
  }

  Future<void> _undo() async {
    _timer?.cancel();
    final undone = await ref
        .read(quickLogControllerProvider.notifier)
        .undoQuickLog(widget.logged);
    if (!mounted) return;
    setState(() => _undone = undone);
    if (undone) widget.onUndone?.call();
    _dismissAfter(Duration(seconds: undone ? 2 : 4));
  }

  @override
  Widget build(BuildContext context) {
    final undoing = ref.watch(quickLogControllerProvider).isLoading;
    final text = switch (_undone) {
      null => FoodLogCopy.logged(widget.logged.name),
      true => FoodLogCopy.undone,
      false => FoodLogCopy.undoFailed,
    };
    return Semantics(
      liveRegion: true,
      container: true,
      child: DecoratedBox(
        key: const Key('foodLoggedBanner'),
        decoration: BoxDecoration(
          color: context.steadyColors.bgCard,
          borderRadius: BorderRadius.circular(SteadyRadii.tile),
          border: Border.all(color: context.steadyColors.glassBorder),
          boxShadow: [FloatingSurface.shadow(context)],
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 8, 8),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Row(
              spacing: 8,
              children: [
                Icon(
                  LucideIcons.check,
                  size: 18,
                  color: context.steadyColors.accentTeal,
                ),
                Expanded(
                  child: Text(
                    text,
                    key: const Key('foodLoggedBannerText'),
                    style: context.steadyType.body.copyWith(
                      color: context.steadyColors.textPrimary,
                    ),
                  ),
                ),
                if (_undone == null)
                  GhostButton(
                    key: const Key('foodLoggedUndo'),
                    onPressed: undoing ? null : () => unawaited(_undo()),
                    child: const Text(FoodLogCopy.undo),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
