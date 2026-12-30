import 'package:checkin_presentation/src/check_in_tortoise.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

void main() {
  Widget host(int dances, {bool reducedMotion = false}) => ShadcnApp(
    theme: steadyTheme,
    home: Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reducedMotion),
        child: Center(child: CheckInTortoise(dances: dances)),
      ),
    ),
  );

  TortoisePose pose(WidgetTester tester) =>
      tester.widget<PosedTortoise>(find.byType(PosedTortoise)).pose;

  List<Object?> recordHaptics(WidgetTester tester) {
    final haptics = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') {
          haptics.add(call.arguments);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    return haptics;
  }

  testWidgets('stands still, is happy once per check-in, then stands', (
    tester,
  ) async {
    await tester.pumpWidget(host(0));
    expect(find.byType(PosedTortoise), findsNothing);

    await tester.pumpWidget(host(1));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    expect(pose(tester), tortoiseCheckInAt(2));
    expect(pose(tester).happy, isTrue);

    await tester.pumpAndSettle();
    expect(find.byType(PosedTortoise), findsNothing);
    expect(find.byType(SteadyTortoise), findsOneWidget);
  });

  testWidgets('one light haptic, as the boulder lands', (tester) async {
    final haptics = recordHaptics(tester);
    await tester.pumpWidget(host(0));
    await tester.pumpWidget(host(1));
    await tester.pump(CairnWeek.dropDuration - const Duration(milliseconds: 1));
    expect(haptics, isEmpty);
    await tester.pump(const Duration(milliseconds: 1));
    expect(haptics, ['HapticFeedbackType.lightImpact']);
    await tester.pumpAndSettle();
    expect(haptics, hasLength(1));
  });

  testWidgets('with reduced motion his face changes for a moment, and he '
      'never moves', (tester) async {
    final haptics = recordHaptics(tester);
    await tester.pumpWidget(host(0, reducedMotion: true));
    await tester.pumpWidget(host(1, reducedMotion: true));
    expect(haptics, ['HapticFeedbackType.lightImpact']);
    for (var i = 0; i < 3; i++) {
      expect(pose(tester), tortoiseHappyStill);
      await tester.pump(const Duration(milliseconds: 500));
    }
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(PosedTortoise), findsNothing);
    expect(find.byType(SteadyTortoise), findsOneWidget);
  });
}
