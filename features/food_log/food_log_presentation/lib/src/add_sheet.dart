import 'package:food_log_presentation/src/food_log_copy.dart';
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

  /// "Log a workout" (#341): where the workout week is bound.
  workout,

  /// "Create a meal" (#368): the Create a meal screen.
  createMeal,

  /// "Talk to Charles" (paid; #432): the coach, where it's bound.
  coach,

  /// "Having a craving?" (iPhone only).
  craving,
}

/// The + sheet (#229, grouped in #310): three tiles under "Add food", then
/// saved and recent foods, then four rows (#493): "Log a workout", "Create a
/// meal", "Talk to Charles" and "Having a craving?". The week's stack and
/// Charles stand at the top where there's room ([cairn]). The Cal AI import
/// is no longer here: it's in Settings (#370).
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
/// [onWorkoutRequested] where the workout week isn't (#341), and
/// [onCoachRequested] where the coach isn't (#432). The Photo tile goes when
/// all three of its options are gone, and the rows left close up. The paid
/// options (Snap a photo, Describe it, Talk to Charles) carry the Subscription
/// badge while [needsSubscription]; opening them is free (the paywall comes at
/// Estimate, or at starting a chat). Built from
/// `shadcn_flutter` and `ui_kit` only.
class AddSheet extends StatefulWidget {
  /// Creates the sheet.
  const AddSheet({
    required this.onDescribeRequested,
    required this.onAddByHandRequested,
    required this.onClosed,
    this.onPhotoRequested,
    this.onSearchRequested,
    this.onBarcodeRequested,
    this.onLabelRequested,
    this.onCreateMealRequested,
    this.onCoachRequested,
    this.onCravingRequested,
    this.onWorkoutRequested,
    this.needsSubscription = false,
    this.savedFoods,
    this.cairn,
    super.key,
  });

  /// The stack in the landscape at the top (#493), where there's room for
  /// one, or `null` for no landscape. This package never imports checkin; the
  /// app passes it.
  final Widget? cairn;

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

  /// "Create a meal" (#368), or `null` for no row.
  final VoidCallback? onCreateMealRequested;

  /// "Talk to Charles" (#432), or `null` for no row: where the coach
  /// isn't bound. This package never imports coach; the app wires it.
  final VoidCallback? onCoachRequested;

  /// "Having a craving?", or `null` for no row.
  final VoidCallback? onCravingRequested;

  /// "Log a workout" (#341), or `null` for no row: where the workout week
  /// isn't bound. This package never imports workouts; the app wires it.
  final VoidCallback? onWorkoutRequested;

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
    final actions = [
      if (widget.onWorkoutRequested case final workout?)
        (
          key: 'addSheetWorkout',
          icon: LucideIcons.dumbbell,
          title: 'Log a workout',
          paid: false,
          onPressed: workout,
        ),
      if (widget.onCreateMealRequested case final createMeal?)
        (
          key: 'addSheetCreateMeal',
          icon: LucideIcons.soup,
          title: FoodLogCopy.createMeal,
          paid: false,
          onPressed: createMeal,
        ),
      if (widget.onCoachRequested case final coach?)
        (
          key: 'addSheetCoach',
          icon: LucideIcons.messageSquare,
          title: 'Talk to Charles',
          paid: widget.needsSubscription,
          onPressed: coach,
        ),
      if (widget.onCravingRequested case final craving?)
        (
          key: 'addSheetCraving',
          icon: LucideIcons.leaf,
          title: 'Having a craving?',
          paid: false,
          onPressed: craving,
        ),
    ];
    final hasPhotoGroup = photo != null || barcode != null || label != null;
    final open = hasPhotoGroup || _open != _OpenGroup.photo ? _open : null;
    final group = [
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
          _SearchField(key: const Key('addSheetSearch'), onPressed: search),
        _Row(
          key: const Key('addSheetByHand'),
          icon: LucideIcons.pencil,
          title: 'Add by hand',
          detail: 'Type in the calories yourself.',
          onPressed: widget.onAddByHandRequested,
        ),
      ],
    ];
    final large = MediaQuery.textScalerOf(context).scale(16) > 16 * 1.3;
    final tiles = [
      if (hasPhotoGroup)
        _Tile(
          key: const Key('addSheetPhotoGroup'),
          icon: LucideIcons.camera,
          title: 'Photo',
          detail: 'Snap or scan',
          expanded: open == _OpenGroup.photo,
          wide: large,
          onPressed: () => _toggle(_OpenGroup.photo),
        ),
      _Tile(
        key: const Key('addSheetDescribe'),
        icon: LucideIcons.mic,
        title: 'Describe',
        detail: 'Say or type',
        paid: widget.needsSubscription,
        wide: large,
        onPressed: widget.onDescribeRequested,
      ),
      _Tile(
        key: const Key('addSheetSearchGroup'),
        icon: LucideIcons.search,
        title: 'Search',
        detail: 'Find or add',
        expanded: open == _OpenGroup.search,
        wide: large,
        onPressed: () => _toggle(_OpenGroup.search),
      ),
    ];
    final cairn = SteadySheetScene.fits(context) ? widget.cairn : null;
    final close = Semantics(
      label: 'Close',
      button: true,
      excludeSemantics: true,
      child: IconButton.ghost(
        key: const Key('addSheetClose'),
        icon: const Icon(LucideIcons.x),
        onPressed: widget.onClosed,
      ),
    );
    return SteadySheet(
      key: const Key('addSheet'),
      // Scrolls when its rows are taller than the screen (a small iPhone,
      // with a group open and the large text sizes).
      child: SingleChildScrollView(
        key: const Key('addSheetScroll'),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (cairn != null) SteadySheetScene(cairn: cairn, close: close),
            Padding(
              padding: EdgeInsets.fromLTRB(20, cairn == null ? 14 : 8, 12, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        'Add food',
                        style: context.steadyType.headline.copyWith(
                          fontSize: 24,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  if (cairn == null) close,
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              // One under the other once large text would break the words.
              child: large
                  ? Column(spacing: 8, children: tiles)
                  : IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 8,
                        children: [
                          for (final tile in tiles) Expanded(child: tile),
                        ],
                      ),
                    ),
            ),
            const SizedBox(height: 8),
            if (group.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(children: group),
              )
            else
              ?widget.savedFoods,
            if (actions.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: Column(
                  children: [
                    const Divider(),
                    for (final a in actions)
                      SteadyRow(
                        key: Key(a.key),
                        label: a.title,
                        semanticsLabel: a.paid
                            ? '${a.title}, ${PaidBadge.text}'
                            : a.title,
                        leading: Icon(
                          a.icon,
                          size: 22,
                          color: context.steadyColors.accentTealHover,
                        ),
                        trailing: a.paid ? const PaidBadge(short: true) : null,
                        divider: a != actions.last,
                        onPressed: a.onPressed,
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 12),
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
    this.wide = false,
    super.key,
  });

  final IconData icon;
  final String title;
  final String detail;
  final VoidCallback onPressed;
  final bool? expanded;
  final bool paid;

  /// The whole width, with its icon beside the words.
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final isOpen = expanded ?? false;
    final glyph = Icon(
      icon,
      size: 24,
      color: isOpen
          ? context.steadyColors.accentTeal
          : context.steadyColors.textSecondary,
    );
    final mark = paid
        ? const PaidBadge(short: true)
        : expanded == null
        ? null
        : Icon(
            isOpen ? LucideIcons.chevronUp : LucideIcons.chevronDown,
            size: 18,
            color: context.steadyColors.textSecondary,
          );
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 1,
      children: [
        Text(
          title,
          style: context.steadyType.body.copyWith(
            color: context.steadyColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        Text(detail, style: context.steadyType.body.copyWith(fontSize: 13)),
      ],
    );
    return Semantics(
      button: true,
      expanded: expanded,
      label: paid ? '$title, ${PaidBadge.text}. $detail' : '$title. $detail',
      excludeSemantics: true,
      child: Clickable(
        onPressed: onPressed,
        mouseCursor: const WidgetStatePropertyAll(SystemMouseCursors.click),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: wide ? 64 : 104),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: isOpen
                  ? context.steadyColors.coachCardFill
                  : context.steadyColors.glassControlFill,
              borderRadius: BorderRadius.circular(SteadyRadii.tile),
              border: Border.all(
                color: isOpen
                    ? context.steadyColors.accentTeal
                    : context.steadyColors.glassControlBorder,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 14, 10, 12),
              child: wide
                  ? Row(
                      spacing: 14,
                      children: [
                        glyph,
                        Expanded(child: words),
                        ?mark,
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 10,
                      children: [
                        Row(children: [glyph, const Spacer(), ?mark]),
                        words,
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
    padding: const EdgeInsets.only(bottom: 6),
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
              color: context.steadyColors.glassControlFill,
              borderRadius: BorderRadius.circular(SteadyRadii.pill),
              border: Border.all(color: context.steadyColors.accentTeal),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                spacing: 10,
                children: [
                  Icon(
                    LucideIcons.search,
                    size: 20,
                    color: context.steadyColors.accentTeal,
                  ),
                  Expanded(
                    child: Text(
                      'Search a food or brand',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.steadyType.body,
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
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            spacing: 14,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: context.steadyColors.glassControlFill,
                  shape: BoxShape.circle,
                ),
                child: SizedBox.square(
                  dimension: 40,
                  child: Icon(
                    icon,
                    size: 20,
                    color: context.steadyColors.textPrimary,
                  ),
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
                            style: context.steadyType.body.copyWith(
                              color: context.steadyColors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (paid) const PaidBadge(),
                      ],
                    ),
                    Text(detail, style: context.steadyType.body),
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
  barrierColor: context.steadyColors.sheetScrim,
  transitionDuration: const Duration(milliseconds: 220),
  pageBuilder: (context, _, _) {
    void choose(AddSheetChoice? choice) =>
        Navigator.of(context).maybePop(choice);
    final padding = MediaQuery.paddingOf(context);
    return Align(
      alignment: Alignment.bottomCenter,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          12,
          padding.top + 12,
          12,
          padding.bottom + 12,
        ),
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
