import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// What the + sheet offers (#229), in its order (docs/technical_decisions.md,
/// "Barcode, nutrition labels and saved foods ship in 1.2.0, free", item 4).
/// Saved foods join with #237.
enum AddSheetChoice {
  /// Snap a photo (paid; #230).
  photo,

  /// Describe it (paid): Log food.
  describe,

  /// Search foods (free; #285): saved and recent foods, then Open Food
  /// Facts.
  search,

  /// Scan a barcode (free; #238): VisionKit, then Open Food Facts.
  barcode,

  /// Read a label (free; #239): the camera and Vision on the iPhone.
  label,

  /// Add by hand (free).
  byHand,

  /// "Having a craving?" (iPhone only).
  craving,

  /// "Import a Cal AI PDF".
  importPdf,
}

/// The + sheet (#229): the ways to log food, then "Having a craving?" and
/// "Import a Cal AI PDF", which moved in from Today and Week.
///
/// [savedFoods] is the "Saved and recent" section after Add by hand
/// (`SavedFoodsSection`, #237), or `null` for none.
///
/// Its rows scroll when they're taller than the screen.
///
/// Callbacks only (CLAUDE.md §5). A `null` callback leaves its row out:
/// [onPhotoRequested] until Snap a photo exists (#230), and
/// [onCravingRequested] where craving support isn't bound, and
/// [onLabelRequested] where reading a label isn't (#239), and
/// [onBarcodeRequested] where scanning a barcode isn't (#238), and
/// [onSearchRequested] where searching isn't (#285). The paid rows
/// (Snap a photo, Describe it) carry the Subscription badge while
/// [needsSubscription]; opening them is free (the paywall comes at
/// Estimate). Built from `shadcn_flutter` and `ui_kit` only.
class AddSheet extends StatelessWidget {
  /// Creates the sheet.
  const AddSheet({
    required this.onDescribeRequested,
    required this.onAddByHandRequested,
    required this.onImportRequested,
    required this.onClosed,
    this.onPhotoRequested,
    this.onSearchRequested,
    this.onBarcodeRequested,
    this.onLabelRequested,
    this.onCravingRequested,
    this.needsSubscription = false,
    this.savedFoods,
    super.key,
  });

  /// Saved and recent foods, logged in one tap (#237), or `null`.
  final Widget? savedFoods;

  /// Snap a photo, or `null` for no row.
  final VoidCallback? onPhotoRequested;

  /// Describe it.
  final VoidCallback onDescribeRequested;

  /// Search foods, or `null` for no row.
  final VoidCallback? onSearchRequested;

  /// Scan a barcode, or `null` for no row.
  final VoidCallback? onBarcodeRequested;

  /// Read a label, or `null` for no row.
  final VoidCallback? onLabelRequested;

  /// Add by hand.
  final VoidCallback onAddByHandRequested;

  /// "Having a craving?", or `null` for no row.
  final VoidCallback? onCravingRequested;

  /// "Import a Cal AI PDF".
  final VoidCallback onImportRequested;

  /// Close, or a tap outside.
  final VoidCallback onClosed;

  /// Whether this Apple Account has no active subscription.
  final bool needsSubscription;

  @override
  Widget build(BuildContext context) {
    final photo = onPhotoRequested;
    final craving = onCravingRequested;
    final search = onSearchRequested;
    final barcode = onBarcodeRequested;
    final label = onLabelRequested;
    // Opaque, unlike a glass card: it sits over Today, which mustn't show
    // through the rows.
    return DecoratedBox(
      key: const Key('addSheet'),
      decoration: BoxDecoration(
        color: SteadyColors.bgCard,
        borderRadius: BorderRadius.circular(SteadyRadii.card),
        border: Border.all(color: SteadyColors.glassBorder),
        boxShadow: const [GlassTabBar.shadow],
      ),
      // Scrolls when its rows are taller than the screen (a small iPhone,
      // with Snap a photo, Search foods and saved foods all there).
      child: SingleChildScrollView(
        key: const Key('addSheetScroll'),
        padding: const EdgeInsets.fromLTRB(18, 14, 10, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: const Text('Log food', style: SteadyType.cardTitle),
                  ),
                ),
                Semantics(
                  label: 'Close',
                  button: true,
                  excludeSemantics: true,
                  child: IconButton.ghost(
                    key: const Key('addSheetClose'),
                    icon: const Icon(LucideIcons.x),
                    onPressed: onClosed,
                  ),
                ),
              ],
            ),
            if (photo != null)
              _Row(
                key: const Key('addSheetPhoto'),
                icon: LucideIcons.camera,
                title: 'Snap a photo',
                detail: 'Steady estimates it from the picture.',
                paid: needsSubscription,
                onPressed: photo,
              ),
            _Row(
              key: const Key('addSheetDescribe'),
              icon: LucideIcons.mic,
              title: 'Describe it',
              detail: 'Say or type what you ate. Steady estimates it.',
              paid: needsSubscription,
              onPressed: onDescribeRequested,
            ),
            if (search != null)
              _Row(
                key: const Key('addSheetSearch'),
                icon: LucideIcons.search,
                title: 'Search foods',
                detail: 'Find a food or brand in Open Food Facts.',
                onPressed: search,
              ),
            if (barcode != null)
              _Row(
                key: const Key('addSheetBarcode'),
                icon: LucideIcons.scanBarcode,
                title: 'Scan a barcode',
                detail: 'Look up a packaged food in Open Food Facts.',
                onPressed: barcode,
              ),
            if (label != null)
              _Row(
                key: const Key('addSheetLabel'),
                icon: LucideIcons.scanText,
                title: 'Read a label',
                detail: 'Point the camera at the Nutrition Facts.',
                onPressed: label,
              ),
            _Row(
              key: const Key('addSheetByHand'),
              icon: LucideIcons.pencil,
              title: 'Add by hand',
              detail: 'Type in the calories yourself.',
              onPressed: onAddByHandRequested,
            ),
            ?savedFoods,
            const Padding(
              padding: EdgeInsets.fromLTRB(0, 6, 8, 6),
              child: Divider(),
            ),
            if (craving != null)
              _Row(
                key: const Key('addSheetCraving'),
                icon: LucideIcons.heartHandshake,
                title: 'Having a craving?',
                detail: 'Take a few minutes with it.',
                onPressed: craving,
              ),
            _Row(
              key: const Key('addSheetImport'),
              icon: LucideIcons.fileUp,
              title: 'Import a Cal AI PDF',
              detail: 'Bring in days you logged in Cal AI.',
              onPressed: onImportRequested,
            ),
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.icon,
    required this.title,
    required this.detail,
    required this.onPressed,
    this.paid = false,
    super.key,
  });

  final IconData icon;
  final String title;
  final String detail;
  final VoidCallback onPressed;
  final bool paid;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: paid ? '$title, ${PaidBadge.text}. $detail' : '$title. $detail',
    excludeSemantics: true,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Clickable(
        onPressed: onPressed,
        mouseCursor: const WidgetStatePropertyAll(SystemMouseCursors.click),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(0, 8, 8, 8),
          child: Row(
            spacing: 14,
            children: [
              DecoratedBox(
                decoration: const BoxDecoration(
                  color: SteadyColors.glassControlFill,
                  shape: BoxShape.circle,
                ),
                child: SizedBox.square(
                  dimension: 40,
                  child: Icon(icon, size: 20, color: SteadyColors.textPrimary),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Row(
                      spacing: 8,
                      children: [
                        Flexible(
                          child: Text(
                            title,
                            style: SteadyType.body.copyWith(
                              color: SteadyColors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (paid) const PaidBadge(),
                      ],
                    ),
                    Text(detail, style: SteadyType.body),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Shows the + sheet over everything (the shell and its bar), sliding up
/// from the bottom, and completes with the person's choice, or `null` when
/// it was closed. [builder] gets a `choose` to call with a choice (or
/// `null` to close); it builds the [AddSheet] with its callbacks bound to
/// it.
Future<AddSheetChoice?> showAddSheet(
  BuildContext context, {
  required Widget Function(
    BuildContext context,
    void Function(AddSheetChoice? choice) choose,
  )
  builder,
}) => showGeneralDialog<AddSheetChoice>(
  context: context,
  barrierDismissible: true,
  barrierLabel: 'Close',
  barrierColor: const Color(0x99000000),
  transitionDuration: const Duration(milliseconds: 220),
  pageBuilder: (context, _, _) {
    void choose(AddSheetChoice? choice) =>
        Navigator.of(context).maybePop(choice);
    final padding = MediaQuery.paddingOf(context);
    return Align(
      alignment: Alignment.bottomCenter,
      child: Padding(
        padding: EdgeInsets.fromLTRB(12, 0, 12, padding.bottom + 12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: builder(context, choose),
        ),
      ),
    );
  },
  transitionBuilder: (context, animation, _, child) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
    );
    return SlideTransition(
      position: Tween(
        begin: const Offset(0, 0.25),
        end: Offset.zero,
      ).animate(curved),
      child: FadeTransition(opacity: curved, child: child),
    );
  },
);
