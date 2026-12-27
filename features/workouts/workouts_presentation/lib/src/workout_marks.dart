import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// The three states a stone or a cell can be in. None is red or "missed":
/// an empty day is dim, never a warning.
enum WorkoutMark {
  /// Health recorded a workout: solid [SteadyColors.workout].
  recorded,

  /// The person said yes (Health doesn't have it): a dashed outline.
  saidYes,

  /// Nothing yet: a dim fill.
  empty,
}

/// A rounded rectangle outlined with dashes.
class DashedOutlinePainter extends CustomPainter {
  /// Creates a painter for a rounded rectangle of [radius].
  const DashedOutlinePainter({required this.color, required this.radius});

  /// The dash colour.
  final Color color;

  /// The corner radius.
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(0.75),
          Radius.circular(radius),
        ),
      );
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        canvas.drawPath(metric.extractPath(d, d + 3), paint);
        d += 6;
      }
    }
  }

  @override
  bool shouldRepaint(DashedOutlinePainter old) =>
      old.color != color || old.radius != radius;
}

/// One stone on Today's card: a pill, solid / dashed / dim.
class WorkoutStone extends StatelessWidget {
  /// Creates a stone.
  const WorkoutStone({required this.mark, super.key});

  /// Which state it shows.
  final WorkoutMark mark;

  @override
  Widget build(BuildContext context) {
    const width = 30.0;
    const height = 14.0;
    return switch (mark) {
      WorkoutMark.recorded => DecoratedBox(
        decoration: BoxDecoration(
          color: context.steadyColors.workout,
          borderRadius: const BorderRadius.all(Radius.circular(height / 2)),
        ),
        child: const SizedBox(width: width, height: height),
      ),
      WorkoutMark.saidYes => CustomPaint(
        painter: DashedOutlinePainter(
          color: context.steadyColors.workout,
          radius: height / 2,
        ),
        child: const SizedBox(width: width, height: height),
      ),
      WorkoutMark.empty => DecoratedBox(
        decoration: BoxDecoration(
          color: context.steadyColors.statusSkipped,
          borderRadius: const BorderRadius.all(Radius.circular(height / 2)),
        ),
        child: const SizedBox(width: width, height: height),
      ),
    };
  }
}

/// A day's cell in the Week tab's grid.
class WorkoutCell extends StatelessWidget {
  /// Creates a cell. [planned] outlines a day the item is planned for that
  /// has nothing on it yet; [mark] is what's on the day.
  const WorkoutCell({
    required this.mark,
    this.planned = false,
    this.count = 1,
    super.key,
  });

  /// How many workouts the day holds. From 2, the number is drawn inside
  /// the pill (#312); 0 or 1 draws the pill alone.
  final int count;

  /// What the day holds.
  final WorkoutMark mark;

  /// Whether the item is planned for this day.
  final bool planned;

  @override
  Widget build(BuildContext context) {
    const radius = SteadyRadii.sm;
    final many = count > 1 && mark != WorkoutMark.empty;
    final inset = EdgeInsets.symmetric(horizontal: 5, vertical: many ? 6 : 9);
    Widget number(Color color) => Center(
      child: Text(
        '$count',
        style: context.steadyType.body.copyWith(
          fontSize: 12,
          height: 1,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
    final pill = switch (mark) {
      WorkoutMark.recorded => Padding(
        padding: inset,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: context.steadyColors.workout,
            borderRadius: const BorderRadius.all(
              Radius.circular(SteadyRadii.sm),
            ),
          ),
          child: many ? number(context.steadyColors.bgScreen) : null,
        ),
      ),
      WorkoutMark.saidYes => Padding(
        padding: inset,
        child: CustomPaint(
          painter: DashedOutlinePainter(
            color: context.steadyColors.workout,
            radius: SteadyRadii.sm,
          ),
          child: many ? number(context.steadyColors.workout) : null,
        ),
      ),
      WorkoutMark.empty => null,
    };
    Widget cell = DecoratedBox(
      decoration: BoxDecoration(
        color: context.steadyColors.bgChip,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: SizedBox(height: 34, child: pill),
    );
    if (planned && mark == WorkoutMark.empty) {
      cell = CustomPaint(
        foregroundPainter: DashedOutlinePainter(
          color: context.steadyColors.workoutDimmed,
          radius: radius,
        ),
        child: cell,
      );
    }
    return cell;
  }
}
