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

  /// "Log a workout" (#341, iPhone only): the workout week's screen.
  workout,
}

/// The + sheet (#229, grouped in #310): three tiles under "Log food", then
/// saved and recent foods, then "Having a craving?" and "Import a Cal AI
/// PDF", which moved in from Today and Week.
///
/// - **Photo** opens a short list in place: Snap a photo, Scan a barcode and
///   Read a label.
/// - **Describe** goes straight to Log food: nothing else to choose.
/// - **Search** opens a search row and Add by hand.
///
/// While Photo or Search is open, [savedFoods] is hidden; closed it's one row
/// of chips (`SavedFoodsSection(compact: true)`), or `null` for none.
///
/// Callbacks only (CLAUDE.md §5). A `null` callback leaves its option out:
/// [onPhotoRequested] until Snap a photo exists (#230), and
/// [onCravingRequested] where craving support isn't bound, and
/// [onLabelRequested] where reading a label isn't (#239), and
/// [onBarcodeRequested] where scanning a barcode isn't (#238), and
/// [onSearchRequested] where searching isn't (#285), and
/// [onWorkoutRequested] where the workout week isn't (#341; its row sits
/// under the food, above the links). The Photo tile goes
/// when all three of its options are gone. The paid options (Snap a photo,
/// Describe it) carry the Subscription badge while [needsSubscription];
/// opening them is free (the paywall comes at Estimate). Built from
/// `shadcn_flutter` and `ui_kit` only.
class AddSheet extends StatefulWidget {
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
    this.onWorkoutRequested,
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

  /// "Log a workout" (#341), or `null` where the workout week isn't bound.
  /// The app opens the workout week's screen: food_log never sees it.
  final VoidCallback? onWorkoutRequested;

  /// "Import a Cal AI PDF".
  final VoidCallback onImportRequested;

  /// Close, or a tap outside.
  final VoidCallback onClosed;

  /// Whether this Apple Account has no active subscription.
  final bool needsSubscription;

  @override
  State<AddSheet> createState() => _AddSheetState();
}

/// The tile whose list is open under the three tiles.
enum _OpenGroup { photo, search }

class _AddSheetState extends State<AddSheet> {
  _OpenGroup? _open;

  /// Domain event: AddSheetGroupToggled (local UI state only).
  void _toggle(_OpenGroup group) =>
      setState(() => _open = _open == group ? null : group);

  @override
  Widget build(BuildContext context) {
    final photo = widget.onPhotoRequested;
    final search = widget.onSearchRequested;
    final barcode = widget.onBarcodeRequested;
    final label = widget.onLabelRequested;
    final craving = widget.onCravingRequested;
    final workout = widget.onWorkoutRequested;
    final hasPhotoGroup = photo != null || barcode != null || label != null;
    final open = hasPhotoGroup || _open != _OpenGroup.photo ? _open : null;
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
      // with a group open and the large text sizes).
      child: SingleChildScrollView(
        key: const Key('addSheetScroll'),
        padding: const EdgeInsets.fromLTRB(18, 14, 10, 10),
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
                    onPressed: widget.onClosed,
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(right: 8, top: 4),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 8,
                  children: [
                    if (hasPhotoGroup)
                      Expanded(
                        child: _Tile(
                          key: const Key('addSheetPhotoGroup'),
                          icon: LucideIcons.camera,
                          title: 'Photo',
                          detail: 'Snap, scan, label',
                          expanded: open == _OpenGroup.photo,
                          onPressed: () => _toggle(_OpenGroup.photo),
                        ),
                      ),
                    Expanded(
                      child: _Tile(
                        key: const Key('addSheetDescribe'),
                        icon: LucideIcons.mic,
                        title: 'Describe',
                        detail: 'Say or type',
                        paid: widget.needsSubscription,
                        onPressed: widget.onDescribeRequested,
                      ),
                    ),
                    Expanded(
                      child: _Tile(
                        key: const Key('addSheetSearchGroup'),
                        icon: LucideIcons.search,
                        title: 'Search',
                        detail: 'Find or add',
                        expanded: open == _OpenGroup.search,
                        onPressed: () => _toggle(_OpenGroup.search),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            if (open == _OpenGroup.photo) ...[
              if (photo != null)
                _Row(
                  key: const Key('addSheetPhoto'),
                  icon: LucideIcons.camera,
                  title: 'Snap a photo',
                  detail: 'Steady estimates it from the picture.',
                  paid: widget.needsSubscription,
                  onPressed: photo,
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
            ] else if (open == _OpenGroup.search) ...[
              if (search != null)
                _SearchField(
                  key: const Key('addSheetSearch'),
                  onPressed: search,
                ),
              _Row(
                key: const Key('addSheetByHand'),
                icon: LucideIcons.pencil,
                title: 'Add by hand',
                detail: 'Type in the calories yourself.',
                onPressed: widget.onAddByHandRequested,
              ),
            ] else
              ?widget.savedFoods,
            if (workout != null) ...[
              const Padding(
                padding: EdgeInsets.fromLTRB(0, 2, 8, 2),
                child: Divider(),
              ),
              _Row(
                key: const Key('addSheetWorkout'),
                icon: LucideIcons.dumbbell,
                title: 'Log a workout',
                detail: 'No watch needed. Kept on this iPhone.',
                onPressed: workout,
              ),
            ],
            const Padding(
              padding: EdgeInsets.fromLTRB(0, 2, 8, 2),
              child: Divider(),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Row(
                children: [
                  if (craving != null)
                    Expanded(
                      child: _Link(
                        key: const Key('addSheetCraving'),
                        icon: LucideIcons.heartHandshake,
                        title: 'Having a craving?',
                        onPressed: craving,
                      ),
                    ),
                  Expanded(
                    child: _Link(
                      key: const Key('addSheetImport'),
                      icon: LucideIcons.fileUp,
                      title: 'Import Cal AI PDF',
                      onPressed: widget.onImportRequested,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One of the three tiles. [expanded] is `null` for a tile that opens
/// nothing (Describe), else whether its list is open (a chevron shows it).
class _Tile extends StatelessWidget {
  const _Tile({
    required this.icon,
    required this.title,
    required this.detail,
    required this.onPressed,
    this.expanded,
    this.paid = false,
    super.key,
  });

  final IconData icon;
  final String title;
  final String detail;
  final VoidCallback onPressed;
  final bool? expanded;
  final bool paid;

  @override
  Widget build(BuildContext context) {
    final isOpen = expanded ?? false;
    return Semantics(
      button: true,
      expanded: expanded,
      label: paid ? '$title, ${PaidBadge.text}. $detail' : '$title. $detail',
      excludeSemantics: true,
      child: Clickable(
        onPressed: onPressed,
        mouseCursor: const WidgetStatePropertyAll(SystemMouseCursors.click),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 104),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: isOpen
                  ? SteadyColors.coachCardFill
                  : SteadyColors.glassControlFill,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: isOpen
                    ? SteadyColors.accentTeal
                    : SteadyColors.glassControlBorder,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 14, 10, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 10,
                children: [
                  Row(
                    children: [
                      Icon(
                        icon,
                        size: 24,
                        color: isOpen
                            ? SteadyColors.accentTeal
                            : SteadyColors.textSecondary,
                      ),
                      const Spacer(),
                      if (paid)
                        const PaidBadge(short: true)
                      else if (expanded != null)
                        Icon(
                          isOpen
                              ? LucideIcons.chevronUp
                              : LucideIcons.chevronDown,
                          size: 18,
                          color: SteadyColors.textSecondary,
                        ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 1,
                    children: [
                      Text(
                        title,
                        style: SteadyType.body.copyWith(
                          color: SteadyColors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(detail, style: SteadyType.body),
                    ],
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

/// The search row under the Search tile: looks like a field and opens the
/// Search foods screen, where the typing happens (#285).
class _SearchField extends StatelessWidget {
  const _SearchField({required this.onPressed, super.key});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 8, bottom: 6),
    child: Semantics(
      button: true,
      label: 'Search foods. Find a food or brand in Open Food Facts.',
      excludeSemantics: true,
      child: Clickable(
        onPressed: onPressed,
        mouseCursor: const WidgetStatePropertyAll(SystemMouseCursors.click),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: SteadyColors.glassControlFill,
              borderRadius: BorderRadius.circular(SteadyRadii.pill),
              border: Border.all(color: SteadyColors.accentTeal),
            ),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                spacing: 10,
                children: [
                  Icon(
                    LucideIcons.search,
                    size: 20,
                    color: SteadyColors.accentTeal,
                  ),
                  Expanded(
                    child: Text(
                      'Search a food or brand',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: SteadyType.body,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// A quiet link at the bottom: an icon and a short title.
class _Link extends StatelessWidget {
  const _Link({
    required this.icon,
    required this.title,
    required this.onPressed,
    super.key,
  });

  final IconData icon;
  final String title;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: title,
    excludeSemantics: true,
    child: Clickable(
      onPressed: onPressed,
      mouseCursor: const WidgetStatePropertyAll(SystemMouseCursors.click),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          spacing: 8,
          children: [
            Icon(icon, size: 20, color: SteadyColors.textSecondary),
            Flexible(child: Text(title, style: SteadyType.body)),
          ],
        ),
      ),
    ),
  );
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
