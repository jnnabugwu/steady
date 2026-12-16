import 'package:checkin_presentation/src/check_in_tortoise.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

void main() {
  Widget host(int dances, {bool reducedMotion = false}) => ShadcnApp(
    theme: steadyTheme,
    home: Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(disableAnimations: reducedMotion),
        child: Center(child: CheckInTortoise(dances: dances)),
      ),
    ),
  );

  testWidgets('stands still, dances once per check-in, then stands', (
    tester,
  ) async {
    await tester.pumpWidget(host(0));
    expect(find.byType(PosedTortoise), findsNothing);

    await tester.pumpWidget(host(1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(PosedTortoise), findsOneWidget);

    await tester.pumpAndSettle();
    expect(find.byType(PosedTortoise), findsNothing);
    expect(find.byType(SteadyTortoise), findsOneWidget);
  });

  testWidgets('stays still with reduced motion', (tester) async {
    await tester.pumpWidget(host(0, reducedMotion: true));
    await tester.pumpWidget(host(1, reducedMotion: true));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(PosedTortoise), findsNothing);
  });
}
