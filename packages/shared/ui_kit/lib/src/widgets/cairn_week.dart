import 'dart:math' as math;

import 'package:shadcn_flutter/shadcn_flutter.dart';

import 'package:ui_kit/src/design_tokens.dart';
import 'package:ui_kit/src/steady_palette.dart';
import 'package:ui_kit/src/widgets/boulder.dart';
import 'package:ui_kit/src/widgets/logging_status_indicator.dart';

/// One day of the 7-day window that [CairnWeek] stacks.
@immutable
class CairnDay {
  /// Creates a day. [label] is the short letter beside the stone ("F"),
  /// [fullName] the spoken name used in the semantics label ("Friday").
  const CairnDay({
    required this.label,
    required this.fullName,
    this.status,
    this.isToday = false,
    this.caloriesEaten,
  });

  /// Short day letter drawn beside the stone, e.g. `'F'`.
  final String label;

  /// Full day name for screen readers, e.g. `'Friday'`.
  final String fullName;

  /// The day's check-in status, or null when it hasn't been checked in yet.
  final LoggingStatus? status;

  /// Whether this is today. Today's letter is teal, and its stone drops into
  /// place when [status] goes from null to a value.
  final bool isToday;

  /// Calories eaten that day, drawn beside the stone, or null for none.
  final int? caloriesEaten;
}

/// The week as a cairn (§10; boulders since #491). Each day of the 7-day
/// window is a grey boulder resting on the one before; the first day of the
/// window sits at the bottom.
///
/// - A day that went well is a full boulder and a partly one is smaller.
///   **A "Not today" is still a boulder**, small and darker, never removed:
///   the stack never falls (product doc §1, no shame visuals).
/// - Today, before check-in, is a dashed teal outline. Answered, it's a
///   slightly different grey from the rest.
/// - An earlier day with no answer has no boulder, only a faint place that
///   the next one rests on.
/// - Days after today have nothing yet but a faint letter.
/// - Smaller boulders let the ones above settle, and their letters with
///   them, inside a height that never changes ([stackHeight]).
/// - A boulder's shape comes from [seed] and its place in the week, so a
///   week never changes shape between launches ([boulderSeed]).
///
/// - When any day has [CairnDay.caloriesEaten], a column of tan numbers
///   sits right of the stones, one per day that has a value ([width] plus
///   [caloriesWidth] in all). A day without one, or still to come, shows
///   none: never a zero.
///
/// When today's status goes from null to a value, today's stone drops into
/// place (slides down and fades in over [dropDuration]); with reduced motion
/// on (`MediaQuery.disableAnimationsOf`) it just appears.
///
/// Screen readers get one label for the whole stack ([semanticsLabel]); the
/// stones and letters are excluded from semantics.
class CairnWeek extends StatelessWidget {
  /// Creates the stack. [days] must hold exactly 7 entries in window order
  /// (first day at the bottom), so any anchor weekday works.
  const CairnWeek({
    required this.days,
    this.width = 150,
    this.onTodayPressed,
    this.promised = false,
    this.quietGaps = false,
    this.spokenLabel,
    this.seed = 0,
    this.color,
    super.key,
  }) : assert(days.length == 7, 'CairnWeek needs exactly 7 days.');

  /// The 7 days of the window, in order. The first is drawn at the bottom.
  final List<CairnDay> days;

  /// Tapped when today's stone is pressed, or null for a stone that isn't
  /// a button. The tap target is the stone's row, with a little room above
  /// and below, drawn over the stack (key `cairnTodayButton`).
  final VoidCallback? onTodayPressed;

  /// Whether the week had a promise (#398): a good day is spoken as
  /// kept rather than went well.
  final bool promised;

  /// Whether a day with no status is a faint slot ([CairnStone.slot])
  /// instead of the dashed "not checked in yet" outline: a group's week
  /// (#411), where nobody is told why a day has no stone. A day after today
  /// that has a status is drawn too, for a friend whose day is ahead.
  final bool quietGaps;

  /// Read instead of [semanticsLabel], such as with whose week it is.
  final String? spokenLabel;

  /// The first day's [boulderSeed]; each day after it adds one.
  final int seed;

  /// The boulders' grey, or null for [SteadyPalette.boulder]: a friend's
  /// tint ([SteadyColors.boulderTints]).
  final Color? color;

  /// Width of the letters and stones. The artboard's card uses 150. The
  /// calories column, when shown, adds [caloriesWidth].
  final double width;

  /// Width of the calories column, when any day has calories eaten.
  static const caloriesWidth = 38.0;

  bool get _showsCalories => days.any((d) => d.caloriesEaten != null);

  /// How long today's stone takes to drop into place.
  static const dropDuration = Duration(milliseconds: 350);

  /// The boulders of a week that went well, bottom to top: width, height
  /// and x-offset. The 4th is deliberately about as wide as the 3rd.
  static const boulders = <({double width, double height, double dx})>[
    (width: 110, height: 35, dx: 0),
    (width: 99, height: 32, dx: 3),
    (width: 90, height: 29, dx: -2),
    (width: 91, height: 27, dx: 2),
    (width: 78, height: 24, dx: -3),
    (width: 68, height: 22, dx: 2),
    (width: 56, height: 19, dx: 0),
  ];

  /// The whole stack's height, whatever the days hold.
  static const stackHeight = 188.0;

  /// How far each boulder reaches down behind the one it rests on.
  static const _overlap = 2.0;

  /// A row is never shorter than its letter.
  static const _minRowHeight = 14.0;

  /// The height of the row of the day at [index]: its boulder's, so rows
  /// beside the stack can stay level with their day.
  double rowHeight(int index) {
    final full = boulders[index].height;
    if (_isUpcoming(index) || _isPending(index)) return full;
    final status = days[index].status;
    return status == null
        ? _minRowHeight
        : math.max(_minRowHeight, full * CairnStone.scaleOf(status).height);
  }

  bool _isPending(int index) =>
      days[index].isToday && days[index].status == null && !quietGaps;

  static const _labelWidth = 12.0;
  static const _labelGap = 8.0;

  int get _todayIndex => days.indexWhere((d) => d.isToday);

  bool _isUpcoming(int index) {
    final today = _todayIndex;
    if (quietGaps && days[index].status != null) return false;
    return today >= 0 && index > today;
  }

  /// The single screen-reader label for the whole stack, e.g. "This week as
  /// a stack of days, Friday at the bottom: Friday logged fully, …,
  /// Thursday not checked in yet".
  String get semanticsLabel {
    final parts = [for (final (i, day) in days.indexed) _spokenDay(i, day)];
    return 'This week as a stack of days, ${days.first.fullName} at the '
        'bottom: ${parts.join(', ')}';
  }

  static const _upcoming = 'still to come';

  String _spokenDay(int index, CairnDay day) {
    final status = _isUpcoming(index) ? _upcoming : _spoken(day.status);
    return '${day.fullName} $status${_spokenCalories(index)}';
  }

  String _spokenCalories(int index) => switch (days[index].caloriesEaten) {
    final kcal? when !_isUpcoming(index) => ', ate ${formatKcal(kcal)} kcal',
    _ => '',
  };

  String _spoken(LoggingStatus? status) => switch (status) {
    LoggingStatus.logged => promised ? 'kept' : 'went well',
    LoggingStatus.partial => 'partly',
    LoggingStatus.skipped => 'not today',
    null => 'not checked in yet',
  };

  @override
  Widget build(BuildContext context) {
    assert(
      days.where((d) => d.isToday).length <= 1,
      'At most one CairnDay can be today.',
    );
    final stack = Semantics(
      container: true,
      image: true,
      label: spokenLabel ?? semanticsLabel,
      excludeSemantics: true,
      child: SizedBox(
        width: width + (_showsCalories ? caloriesWidth : 0),
        height: stackHeight,
        child: Column(
          // Bottom up, so each boulder is drawn over the one it rests on.
          verticalDirection: VerticalDirection.up,
          children: [for (var i = 0; i < days.length; i++) _row(context, i)],
        ),
      ),
    );
    final onToday = onTodayPressed;
    final today = _todayIndex;
    if (onToday == null || today < 0) return stack;
    // Today's row and some room each side, kept inside the stack, which is
    // all a Stack hit-tests.
    const target = 44.0;
    var bottom = rowHeight(today) / 2 - target / 2;
    for (var i = 0; i < today; i++) {
      bottom += rowHeight(i);
    }
    return Stack(
      children: [
        stack,
        Positioned(
          bottom: bottom.clamp(0, stackHeight - target),
          left: 0,
          right: 0,
          height: target,
          child: Semantics(
            button: true,
            label: 'Check in for tonight',
            child: GestureDetector(
              key: const Key('cairnTodayButton'),
              behavior: HitTestBehavior.opaque,
              onTap: onToday,
            ),
          ),
        ),
      ],
    );
  }

  Widget _row(BuildContext context, int i) {
    final day = days[i];
    final upcoming = _isUpcoming(i);
    final labelColor = day.isToday
        ? context.steadyColors.accentTealHover
        : upcoming
        ? context.steadyColors.textDisabled
        : context.steadyColors.textMuted;
    return SizedBox(
      height: rowHeight(i),
      child: Row(
        children: [
          SizedBox(
            width: _labelWidth,
            child: Text(
              day.label,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.visible,
              style: TextStyle(
                fontFamilyFallback: SteadyType.fontFamilyFallback,
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: labelColor,
              ),
            ),
          ),
          const SizedBox(width: _labelGap),
          Expanded(
            child: OverflowBox(
              alignment: Alignment.bottomCenter,
              minWidth: 0,
              minHeight: 0,
              maxHeight: double.infinity,
              // Same element in every row (positional state), so today's
              // drop state survives rebuilds; only its child changes.
              child: _DropIn(
                isToday: day.isToday,
                status: day.status,
                child: upcoming ? const SizedBox.shrink() : _boulder(i),
              ),
            ),
          ),
          if (_showsCalories)
            SizedBox(
              width: caloriesWidth,
              child: Text(
                switch (day.caloriesEaten) {
                  final kcal? when !upcoming => formatKcal(kcal),
                  _ => '',
                },
                textAlign: TextAlign.right,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.visible,
                style: _caloriesStyle(context),
              ),
            ),
        ],
      ),
    );
  }

  Widget _boulder(int i) {
    final day = days[i];
    final (:width, height: _, :dx) = boulders[i];
    // The bottom one rests on the ground.
    final overlap = i == 0 ? 0.0 : _overlap;
    // Its row and the overlap, whatever its size: no boulder floats.
    final reach = rowHeight(i) + overlap;
    final status = day.status;
    if (status == null && !_isPending(i)) {
      // Short of its row by the overlap, so two in a row don't run together
      // and a boulder above still reaches it.
      return Transform.translate(
        offset: Offset(dx, 0),
        child: CairnStone.slot(
          width: width * .7,
          height: rowHeight(i) - _overlap,
        ),
      );
    }
    return Transform.translate(
      offset: Offset(dx, overlap),
      child: CairnStone(
        status: status,
        width: width,
        height: status == null
            ? reach
            : reach / CairnStone.scaleOf(status).height,
        seed: seed + i,
        tonight: day.isToday,
        color: color,
        load: _loadOn(i),
      ),
    );
  }

  /// The boulder resting on the one at [i], for its shadow.
  ({double width, double dx})? _loadOn(int i) {
    final above = i + 1;
    if (above >= days.length || _isUpcoming(above)) return null;
    final status = days[above].status;
    if (status == null) return null;
    return (
      width: boulders[above].width * CairnStone.scaleOf(status).width,
      dx: boulders[above].dx - boulders[i].dx,
    );
  }

  static TextStyle _caloriesStyle(BuildContext context) => TextStyle(
    fontFamilyFallback: SteadyType.fontFamilyFallback,
    fontSize: 11,
    fontWeight: FontWeight.w600,
    fontFeatures: const [FontFeature.tabularFigures()],
    color: context.steadyColors.caloriesEaten,
  );
}

/// `1840` → `1,840`, for the cairn's calories column.
String formatKcal(int kcal) {
  final digits = kcal.abs().toString();
  final buffer = StringBuffer(kcal < 0 ? '-' : '');
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
    buffer.write(digits[i]);
  }
  return buffer.toString();
}

/// A single day's stone in a cairn: a [Boulder] for how the day went, or a
/// dashed teal outline for a null status. Used by [CairnWeek]; usable alone
/// (a legend's or an option's swatch).
///
/// [width] and [height] are the room a day that went well fills. A partly
/// or a "Not today" boulder is smaller by [scaleOf].
class CairnStone extends StatelessWidget {
  /// Creates a stone in [status]'s style.
  const CairnStone({
    required this.status,
    required this.width,
    this.height = defaultHeight,
    this.seed = 0,
    this.tonight = false,
    this.scaled = true,
    this.color,
    this.load,
    super.key,
  }) : _slot = false;

  /// Creates the faint place where a stone would be: no outline, nothing
  /// that asks for one.
  const CairnStone.slot({
    required this.width,
    this.height = defaultHeight,
    super.key,
  }) : status = null,
       seed = 0,
       tonight = false,
       scaled = false,
       color = null,
       load = null,
       _slot = true;

  final bool _slot;

  /// The stone's status; null draws the dashed "not checked in yet" outline.
  final LoggingStatus? status;

  /// The width of a full stone.
  final double width;

  /// The height of a full stone.
  final double height;

  /// Picks the boulder's shape ([boulderSeed]).
  final int seed;

  /// Whether this is today's, which is a slightly different grey.
  final bool tonight;

  /// Whether the size follows the status. Onboarding's stones are all full
  /// size, and only dimmer for a skipped step.
  final bool scaled;

  /// The grey, or null for the palette's.
  final Color? color;

  /// [Boulder.load].
  final ({double width, double dx})? load;

  /// The height when none is given.
  static const defaultHeight = 20.0;

  /// How much of a full stone's width and height [status] fills.
  static Size scaleOf(LoggingStatus status) => switch (status) {
    LoggingStatus.logged => const Size(1, 1),
    LoggingStatus.partial => const Size(.72, .74),
    LoggingStatus.skipped => const Size(.54, .58),
  };

  @override
  Widget build(BuildContext context) {
    final colors = context.steadyColors;
    final status = this.status;
    if (_slot) {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: colors.overlayTint(0.09),
          borderRadius: BorderRadius.circular(SteadyRadii.sm),
        ),
        child: SizedBox(width: width, height: height),
      );
    }
    if (status == null) {
      return Boulder.outline(
        seed: seed,
        width: width,
        height: height,
        color: colors.accentTealTint(0.75),
      );
    }
    final scale = scaled ? scaleOf(status) : const Size(1, 1);
    return Boulder(
      seed: seed,
      width: width * scale.width,
      height: height * scale.height,
      color: status == LoggingStatus.skipped
          ? colors.boulderQuiet
          : color ?? (tonight ? colors.boulderTonight : colors.boulder),
      load: load,
    );
  }
}

/// Drops today's stone into place when its status goes from null to a
/// value: slides down from above and fades in, ease-out. Idle (fully shown)
/// otherwise, and skipped entirely when reduced motion is on.
class _DropIn extends StatefulWidget {
  const _DropIn({
    required this.isToday,
    required this.status,
    required this.child,
  });

  final bool isToday;
  final LoggingStatus? status;
  final Widget child;

  @override
  State<_DropIn> createState() => _DropInState();
}

class _DropInState extends State<_DropIn> with SingleTickerProviderStateMixin {
  /// How far above its resting place the stone starts, in stone heights.
  static const _dropFrom = 1.6;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: CairnWeek.dropDuration,
    value: 1,
  );
  late final CurvedAnimation _curve = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOut,
  );
  late final Animation<Offset> _offset = Tween<Offset>(
    begin: const Offset(0, -_dropFrom),
    end: Offset.zero,
  ).animate(_curve);

  @override
  void didUpdateWidget(_DropIn oldWidget) {
    super.didUpdateWidget(oldWidget);
    final placed =
        widget.isToday && oldWidget.status == null && widget.status != null;
    if (!placed) return;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _controller.value = 1;
    } else {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _curve.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _curve,
      child: SlideTransition(position: _offset, child: widget.child),
    );
  }
}

/// Counts per status for a [CairnWeek]'s days, as in the artboard's card:
/// a swatch, the status name and the count, for went well, partly and not
/// today (zero counts included). Days without a status aren't counted.
/// When any day has calories eaten, a last "Eaten" row with a tan swatch
/// keys the cairn's tan numbers (no count).
class CairnLegend extends StatelessWidget {
  /// Creates the legend for [days].
  const CairnLegend({
    required this.days,
    this.compact = false,
    this.promised = false,
    super.key,
  });

  /// Whether the week had a promise (#398): the first entry reads
  /// Kept it rather than Went well.
  final bool promised;

  /// Only Not today and Eaten: the week card's legend, where the counts of
  /// went well and partly sit beside the Share button instead.
  final bool compact;

  /// The same days passed to [CairnWeek].
  final List<CairnDay> days;

  static const _entries = <(LoggingStatus, String, String)>[
    (LoggingStatus.logged, 'Went well', 'Kept it'),
    (LoggingStatus.partial, 'Partly', 'Partly'),
    (LoggingStatus.skipped, 'Not today', 'Not today'),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        for (final (status, label, promiseLabel) in _entries)
          if (!compact || status == LoggingStatus.skipped)
            MergeSemantics(
              child: Row(
                spacing: 8,
                children: [
                  SizedBox(
                    width: 16,
                    height: 11,
                    child: Center(
                      child: CairnStone(status: status, width: 16, height: 11),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      promised ? promiseLabel : label,
                      style: TextStyle(
                        fontFamilyFallback: SteadyType.fontFamilyFallback,
                        fontSize: 13,
                        color: context.steadyColors.textSecondary,
                      ),
                    ),
                  ),
                  Text(
                    '${days.where((d) => d.status == status).length}',
                    style: TextStyle(
                      fontFamilyFallback: SteadyType.fontFamilyFallback,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      color: context.steadyColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
        if (days.any((d) => d.caloriesEaten != null))
          MergeSemantics(
            key: const Key('cairnLegend_eaten'),
            child: Row(
              spacing: 8,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: context.steadyColors.caloriesEaten,
                    borderRadius: const BorderRadius.all(
                      Radius.circular(SteadyRadii.indicator),
                    ),
                  ),
                  child: const SizedBox(width: 16, height: 7),
                ),
                Expanded(
                  child: Text(
                    'Eaten',
                    style: TextStyle(
                      fontFamilyFallback: SteadyType.fontFamilyFallback,
                      fontSize: 13,
                      color: context.steadyColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
