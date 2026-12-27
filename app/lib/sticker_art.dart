/// The stickers' drawing (#314): each [StickerKind] as a widget with no
/// background, so the PNG rendered from it is see-through. Built from
/// `ui_kit`'s tortoise and stones and plain text, never an image asset.
/// Text carries a soft shadow so it reads on any photo.
library;

import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:steady/stickers.dart';
import 'package:ui_kit/ui_kit.dart';

/// The width every sticker is laid out in, logical pixels. It's rendered at
/// [stickerPixelRatio], so about 900 px wide.
const stickerWidth = 300.0;

/// How sharp a sticker's PNG is: 3x.
const stickerPixelRatio = 3.0;

const List<Color> _stoneColors = [
  SteadyColors.caloriesEaten,
  SteadyColors.caloriesBurned,
  SteadyColors.steps,
];

const List<Shadow> _shadows = [
  Shadow(blurRadius: 6, color: Color(0x99000000)),
  Shadow(offset: Offset(0, 1), blurRadius: 2, color: Color(0x66000000)),
];

/// [kind] drawn for [week] in [ink], [stickerWidth] wide, with no
/// background. [line] is the typed line of [StickerKind.heSays].
class StickerArt extends StatelessWidget {
  /// Creates the sticker.
  const StickerArt({
    required this.kind,
    required this.week,
    this.ink = StickerInk.white,
    this.line = '',
    super.key,
  });

  /// Which sticker.
  final StickerKind kind;

  /// What it reads.
  final StickerWeek week;

  /// The text colour.
  final StickerInk ink;

  /// The typed line, for [StickerKind.heSays].
  final String line;

  TextStyle _text(double size, {FontWeight weight = FontWeight.w700}) =>
      TextStyle(
        fontFamily: SteadyType.fontFamily,
        fontSize: size,
        fontWeight: weight,
        color: ink.color,
        height: 1.1,
        shadows: _shadows,
      );

  TextStyle get _quiet => const TextStyle(
    fontFamily: SteadyType.fontFamily,
    fontSize: 15,
    fontWeight: FontWeight.w600,
    color: Color(0xFFFFFFFF),
    shadows: _shadows,
  );

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: stickerWidth,
      child: Center(
        child: switch (kind) {
          StickerKind.justHim => const SteadyTortoise(
            size: 220,
            semanticsLabel: 'Steady tortoise',
          ),
          StickerKind.weekStones => _weekStones(),
          StickerKind.heSays => _heSays(),
          StickerKind.bigAndLoud => _bigAndLoud(),
          StickerKind.threeInARow => _threeInARow(),
          StickerKind.workoutGrid => _workoutGrid(),
          StickerKind.oneWorkout => _oneWorkout(),
          StickerKind.dateStamp => _dateStamp(),
          StickerKind.tuckedIn => _tuckedIn(),
        },
      ),
    );
  }

  Widget _stoneDot(Color color, {bool filled = true, double size = 26}) =>
      Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: filled ? color : null,
          border: filled
              ? null
              : Border.all(color: const Color(0x99FFFFFF), width: 2),
        ),
      );

  Widget _threeStones() => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 6,
    children: [for (final c in _stoneColors) _stoneDot(c, size: 22)],
  );

  Widget _weekStones() => Column(
    mainAxisSize: MainAxisSize.min,
    spacing: 12,
    children: [
      Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          for (var i = 0; i < 7; i++)
            // A stone for a day with a check-in; a quiet ring for the rest.
            // Never a "missed" mark.
            _stoneDot(
              _stoneColors[i % 3],
              filled:
                  week.checkIns[i] != null &&
                  week.checkIns[i] != LoggingStatus.skipped,
            ),
        ],
      ),
      Text('My week', style: _text(30)),
    ],
  );

  Widget _heSays() => Column(
    mainAxisSize: MainAxisSize.min,
    spacing: 8,
    children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        decoration: BoxDecoration(
          color: SteadyColors.bgCard.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(SteadyRadii.tile),
          border: Border.all(color: ink.color, width: 2),
        ),
        child: Text(
          stickerLine(line),
          textAlign: TextAlign.center,
          style: _text(22).copyWith(shadows: const []),
        ),
      ),
      const SteadyTortoise(semanticsLabel: 'Steady tortoise'),
    ],
  );

  Widget _bigAndLoud() => Column(
    mainAxisSize: MainAxisSize.min,
    spacing: 4,
    children: [
      Text('${week.workouts}', style: _text(120, weight: FontWeight.w800)),
      Text(
        week.workouts == 1 ? 'workout this week' : 'workouts this week',
        style: _text(24),
      ),
    ],
  );

  Widget _tile(String value, String label) => Column(
    mainAxisSize: MainAxisSize.min,
    spacing: 2,
    children: [
      Text(value, style: _text(34, weight: FontWeight.w800)),
      Text(label, style: _quiet),
    ],
  );

  Widget _threeInARow() {
    final steps = week.steps ?? 0;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 22,
      children: [
        if (week.workouts > 0) _tile('${week.workouts}', 'workouts'),
        if (steps > 0) _tile(stickerThousands(steps), 'steps'),
        if (week.checkInCount > 0) _tile('${week.checkInCount}/7', 'check-ins'),
      ],
    );
  }

  Widget _workoutGrid() => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 8,
    children: [
      for (final row in week.plan.take(5))
        Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 10,
          children: [
            SizedBox(
              width: 96,
              child: Text(
                row.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _text(17),
              ),
            ),
            for (var d = 0; d < 7; d++)
              _stoneDot(SteadyColors.workout, filled: row.done[d], size: 22),
          ],
        ),
    ],
  );

  Widget _oneWorkout() {
    final workout = week.latestWorkout;
    if (workout == null) return const SizedBox.shrink();
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        Text(workout.name, style: _text(44, weight: FontWeight.w800)),
        Text(stickerDuration(workout.seconds), style: _text(34)),
      ],
    );
  }

  Widget _dateStamp() => Column(
    mainAxisSize: MainAxisSize.min,
    spacing: 10,
    children: [
      Text(stickerDateRange(week.start, week.end), style: _text(36)),
      _threeStones(),
    ],
  );

  Widget _tuckedIn() => Column(
    mainAxisSize: MainAxisSize.min,
    spacing: 8,
    children: [
      const SteadyTortoise(
        stones: 0,
        semanticsLabel: 'Steady tortoise, resting',
      ),
      Text('Rest day', style: _text(30)),
    ],
  );
}
