import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

import 'helpers/harness.dart';

void main() {
  group('SteadyProgressBar', () {
    testWidgets('is a 3px teal bar over shadcn LinearProgressIndicator', (
      tester,
    ) async {
      await tester.pumpWidget(
        harness(
          const SizedBox(
            width: 200,
            child: SteadyProgressBar(label: 'Loading your week'),
          ),
        ),
      );
      final indicator = tester.widget<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator),
      );
      expect(indicator.value, isNull, reason: 'indeterminate by default');
      expect(indicator.theme?.color, SteadyColors.accentTeal);
      expect(indicator.theme?.minHeight, SteadyProgressBar.height);
      expect(
        tester.getSize(find.byType(SteadyProgressBar)),
        const Size(200, 3),
      );
    });

    testWidgets('an indeterminate bar reads its label and no value', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        harness(
          const SizedBox(
            width: 200,
            child: SteadyProgressBar(label: 'Loading your week'),
          ),
        ),
      );
      final node = tester.getSemantics(find.byType(SteadyProgressBar));
      expect(node.label, 'Loading your week');
      expect(node.value, isEmpty);
      semantics.dispose();
    });

    testWidgets('a determinate bar reads its value as a percentage', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        harness(
          const SizedBox(
            width: 200,
            child: SteadyProgressBar(label: 'Reading your PDF', value: 0.375),
          ),
        ),
      );
      final node = tester.getSemantics(find.byType(SteadyProgressBar));
      expect(node.label, 'Reading your PDF');
      expect(node.value, '38%');
      expect(
        tester
            .widget<LinearProgressIndicator>(
              find.byType(LinearProgressIndicator),
            )
            .value,
        0.375,
      );
      semantics.dispose();
    });
  });
}
