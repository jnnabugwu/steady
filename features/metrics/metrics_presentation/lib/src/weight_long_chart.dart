/// The Weight screen's year and all-time chart, and the pieces it shares
/// with the week and month one.
// ignore_for_file: public_member_api_docs
// Internal to the Weight screen and not exported, like
// `metric_detail_parts.dart`.
library;

import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:metrics_presentation/src/metric_detail_parts.dart';
import 'package:metrics_presentation/src/metric_format.dart';
import 'package:metrics_presentation/src/weight_detail.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// Every weigh-in in [readings] as one line, each placed by its date in
/// [span], so a gap in time is a gap in width. There are too many to give
/// each a button: a tap or a sideways drag picks the nearest one, and
/// VoiceOver steps through them.
class WeightLongChart extends StatelessWidget {
  const WeightLongChart({
    required this.span,
    required this.readings,
    required this.unit,
    required this.today,
    required this.selected,
    required this.onSelect,
    super.key,
  });

  static const double height = 150;
  static const double _pad = 14;

  final WeightSpan span;

  /// Oldest first, all within [span].
  final List<WeightReading> readings;
  final WeightUnit unit;
  final DateTime today;

  /// The marked weigh-in's index, or `null` with none.
  final int? selected;
  final ValueChanged<int> onSelect;

  static int _days(DateTime from, DateTime to) => DateTime.utc(
    to.year,
    to.month,
    to.day,
  ).difference(DateTime.utc(from.year, from.month, from.day)).inDays;

  String _spoken(int i) {
    final f = formatWeight(readings[i].kg, unit);
    return '${dayWithYear(readings[i].day, today)}, ${f.value} ${f.unit}';
  }

  @override
  Widget build(BuildContext context) {
    final total = _days(span.start, span.end);
    var lo = 0.0;
    var hi = 1.0;
    if (readings.isNotEmpty) {
      final min = readings.map((r) => r.kg).reduce(math.min);
      final max = readings.map((r) => r.kg).reduce(math.max);
      final pad = math.max(0.2, (max - min) * 0.2);
      lo = min - pad;
      hi = max + pad;
    }
    final colors = context.steadyColors;
    final at = selected;
    final last = readings.length - 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          container: true,
          label: 'Weight chart',
          value: at == null ? 'No weigh-ins' : _spoken(at),
          increasedValue: at == null || at == last ? null : _spoken(at + 1),
          decreasedValue: at == null || at == 0 ? null : _spoken(at - 1),
          onIncrease: at == null || at == last ? null : () => onSelect(at + 1),
          onDecrease: at == null || at == 0 ? null : () => onSelect(at - 1),
          child: ExcludeSemantics(
            child: Container(
              height: height + 1,
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: colors.glassControlBorder),
                ),
              ),
              child: LayoutBuilder(
                builder: (context, box) {
                  // Half a marker in from each side, so none is cut off.
                  final width = box.maxWidth - 10;
                  final points = [
                    for (final r in readings)
                      Offset(
                        5 +
                            width *
                                (total == 0
                                    ? 0.5
                                    : _days(span.start, r.day) / total),
                        height -
                            _pad -
                            (r.kg - lo) / (hi - lo) * (height - 2 * _pad),
                      ),
                  ];
                  void pick(double x) {
                    if (points.isEmpty) return;
                    var nearest = 0;
                    for (var i = 1; i < points.length; i++) {
                      if ((points[i].dx - x).abs() <
                          (points[nearest].dx - x).abs()) {
                        nearest = i;
                      }
                    }
                    if (nearest != selected) onSelect(nearest);
                  }

                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapUp: (d) => pick(d.localPosition.dx),
                    onHorizontalDragUpdate: (d) => pick(d.localPosition.dx),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned.fill(
                          child: CustomPaint(
                            painter: WeightLinePainter(
                              points,
                              colors.textPrimary,
                            ),
                          ),
                        ),
                        if (readings.isNotEmpty) ...[
                          Positioned(
                            right: 0,
                            top: 0,
                            child: WeightAxisLabel(
                              formatWeight(hi, unit).value,
                            ),
                          ),
                          Positioned(
                            right: 0,
                            bottom: 2,
                            child: WeightAxisLabel(
                              formatWeight(lo, unit).value,
                            ),
                          ),
                        ],
                        if (at != null)
                          Positioned(
                            left: points[at].dx - 5,
                            top: points[at].dy - 5,
                            width: 10,
                            height: 10,
                            child: DecoratedBox(
                              key: const Key('weightLongMarker'),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: colors.textPrimary,
                                border: Border.all(
                                  color: colors.bgScreen,
                                  width: 2,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        ExcludeSemantics(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final label in _dates(total, fewer: largeText(context)))
                Text(
                  label,
                  style: TextStyle(fontSize: 12, color: colors.textTertiary),
                ),
            ],
          ),
        ),
      ],
    );
  }

  /// Up to four dates evenly across the chart ([fewer]: its two ends):
  /// "Jan 2026", or "Dec 12" when it covers under four months.
  List<String> _dates(int total, {required bool fewer}) => [
    for (final i in total < 3 || fewer ? [0, if (total > 0) 3] : [0, 1, 2, 3])
      () {
        final d = DateTime(
          span.start.year,
          span.start.month,
          span.start.day + (total * i / 3).round(),
        );
        return total < 120
            ? shortDay(d)
            : '${monthNames[d.month - 1]} ${d.year}';
      }(),
  ];
}

/// The highest or lowest value a weight chart reaches, at its right edge.
class WeightAxisLabel extends StatelessWidget {
  const WeightAxisLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ExcludeSemantics(
      child: Text(
        text,
        style: TextStyle(fontSize: 11, color: context.steadyColors.textMuted),
      ),
    ),
  );
}

class WeightLinePainter extends CustomPainter {
  WeightLinePainter(this.points, this.color);

  final List<Offset> points;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final p in points.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(WeightLinePainter old) =>
      old.color != color || !listEquals(old.points, points);
}
