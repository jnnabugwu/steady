import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

import 'helpers/harness.dart';

void main() {
  group('MetricAccentChip', () {
    testWidgets('without onPressed it is not a button', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        harness(
          const MetricAccentChip(
            accent: MetricAccent.steps,
            label: '9,500 steps',
          ),
        ),
      );
      expect(find.byIcon(LucideIcons.chevronRight), findsNothing);
      expect(
        tester.getSemantics(find.text('9,500 steps')),
        isNot(isSemantics(isButton: true)),
      );
      handle.dispose();
    });

    testWidgets('with onPressed it is a 44 px button with a chevron', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      var taps = 0;
      await tester.pumpWidget(
        harness(
          MetricAccentChip(
            accent: MetricAccent.steps,
            label: '9,500 steps',
            semanticLabel: '9,500 steps on Wed, Dec 9. Opens Steps.',
            onPressed: () => taps++,
          ),
        ),
      );
      expect(find.byIcon(LucideIcons.chevronRight), findsOneWidget);
      expect(
        tester.getSize(find.byType(ConstrainedBox).last).height,
        greaterThanOrEqualTo(44),
      );
      expect(
        tester.getSemantics(
          find.bySemanticsLabel('9,500 steps on Wed, Dec 9. Opens Steps.'),
        ),
        isSemantics(isButton: true, hasTapAction: true),
      );
      await tester.tap(find.text('9,500 steps'));
      expect(taps, 1);
      handle.dispose();
    });

    testWidgets('the 44 px height is the tap target: the chip stays '
        'smaller', (tester) async {
      await tester.pumpWidget(
        harness(
          MetricAccentChip(
            accent: MetricAccent.steps,
            label: '9,500 steps',
            onPressed: () {},
          ),
        ),
      );
      final chip = tester.getSize(find.byType(DecoratedBox).first);
      expect(chip.height, lessThan(44));
      // A tap just above the chip, inside the 44 px, still lands.
      var taps = 0;
      await tester.pumpWidget(
        harness(
          MetricAccentChip(
            accent: MetricAccent.steps,
            label: '9,500 steps',
            onPressed: () => taps++,
          ),
        ),
      );
      final box = tester.getRect(find.byType(GestureDetector).first);
      await tester.tapAt(Offset(box.center.dx, box.top + 2));
      expect(taps, 1);
    });

    testWidgets('neutral has a scale icon in place of the dot', (tester) async {
      await tester.pumpWidget(
        harness(const MetricAccentChip.neutral(label: '182.4 lb')),
      );
      expect(find.byIcon(LucideIcons.scale), findsOneWidget);
      expect(find.text('182.4 lb'), findsOneWidget);
    });
  });
}
