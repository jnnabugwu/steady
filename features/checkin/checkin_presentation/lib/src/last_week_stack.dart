import 'dart:math' as math;

import 'package:checkin_presentation/src/date_labels.dart';
import 'package:checkin_presentation/src/week_card_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// How much wider and taller than elsewhere a landscape's boulders are.
const landscapeCairnScale = Size(1.42, 1.78);

/// Last week's finished stack, far away on the hill: one button.
class LastWeekStack extends ConsumerWidget {
  /// Creates the stack of the week starting on [weekStart].
  const LastWeekStack({
    required this.weekStart,
    required this.onPressed,
    this.fit = 1,
    super.key,
  });

  /// The week's Friday.
  final DateTime weekStart;

  /// How much of the scene's full size it's drawn at.
  final double fit;

  /// The stack was tapped: open the recap.
  final VoidCallback onPressed;

  /// Its boulders, so far away.
  static const _far = Size(.6, .46);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(weekCardControllerProvider(weekStart)).value;
    if (data == null) return const SizedBox.shrink();
    final scale = _far * math.max(fit, .8);
    return Semantics(
      container: true,
      button: true,
      label: 'Last week, open the recap',
      excludeSemantics: true,
      onTap: onPressed,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPressed,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          spacing: 10,
          children: [
            // Paler, as things far away are.
            Opacity(
              opacity: .55,
              child: CairnWeek(
                days: [
                  for (final d in data.days)
                    CairnDay(
                      label: weekdayLetter(d.date),
                      fullName: fullWeekday(d.date),
                      status: d.status,
                    ),
                ],
                width: 110 * scale.width + 8,
                seed: boulderSeed(data.days.first.date),
                letters: false,
                scale: scale,
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Row(
                spacing: 4,
                children: [
                  Text(
                    'Last week',
                    style: context.steadyType.body.copyWith(
                      fontSize: 16,
                      height: 1.35,
                      color: context.steadyColors.textPrimary,
                    ),
                  ),
                  Icon(
                    LucideIcons.chevronRight,
                    size: 16,
                    color: context.steadyColors.textPrimary,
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
