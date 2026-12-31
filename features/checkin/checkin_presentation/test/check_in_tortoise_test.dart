import 'package:checkin_presentation/src/check_in_tortoise.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

void main() {
  Widget host(
    int dances, {
    bool reducedMotion = false,
    CharlesMood mood = CharlesMood.calm,
    bool idles = false,
    int stretches = 0,
  }) => ShadcnApp(
    theme: steadyTheme,
    home: Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reducedMotion),
        child: Center(
          child: CheckInTortoise(
            dances: dances,
            mood: mood,
            idles: idles,
            stretches: stretches,
          ),
        ),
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

  const seconds = Duration(seconds: 1);
  const asleep = CharlesMood.asleep;
  final charles = find.byType(CheckInTortoise);

  testWidgets('a check-in wakes him for the whole reaction, then he sleeps '
      'again', (tester) async {
    await tester.pumpWidget(host(0, mood: asleep));
    expect(pose(tester), tortoiseAsleepStill);

    await tester.pumpWidget(host(1, mood: asleep));
    await tester.pump();
    await tester.pump(seconds * 2);
    expect(pose(tester), tortoiseCheckInAt(2));
    // Still up near the end of it, then dozing off.
    await tester.pump(const Duration(milliseconds: 1390));
    expect(pose(tester).eyeOpen, 1);
    await tester.pumpAndSettle();
    expect(pose(tester), tortoiseAsleepStill);
  });

  testWidgets('falls asleep and wakes up where he stands', (tester) async {
    await tester.pumpWidget(host(0, idles: true));
    await tester.pumpWidget(host(0, idles: true, mood: asleep));
    await tester.pump();
    await tester.pump(tortoiseDozeOff ~/ 2);
    expect(pose(tester).eyeOpen, inExclusiveRange(0, 1));
    await tester.pump(tortoiseDozeOff ~/ 2);
    expect(pose(tester).eyeOpen, 0);

    await tester.pumpWidget(host(0, idles: true));
    await tester.pump();
    await tester.pump(tortoiseWake);
    expect(pose(tester).eyeOpen, 1);
    expect(pose(tester).zs, isEmpty);
  });

  testWidgets('tapped awake, he looks and blinks; tapped asleep, he opens an '
      'eye halfway', (tester) async {
    await tester.pumpWidget(host(0));
    await tester.tap(charles);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(pose(tester).eyeScale, 1.25);
    await tester.pumpAndSettle();
    expect(find.byType(SteadyTortoise), findsOneWidget);

    await tester.pumpWidget(host(0, mood: asleep));
    await tester.pumpAndSettle();
    await tester.tap(charles);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    expect(pose(tester).eyeOpen, .55);
    await tester.pumpAndSettle();
    expect(pose(tester), tortoiseAsleepStill);
  });

  testWidgets('a tap does nothing during a check-in, and is no button to a '
      'screen reader', (tester) async {
    await tester.pumpWidget(host(0));
    await tester.pumpWidget(host(1));
    await tester.pump();
    await tester.pump(seconds);
    await tester.tap(charles);
    await tester.pump(seconds);
    expect(pose(tester), tortoiseCheckInAt(2));
    await tester.pumpAndSettle();

    final semantics = tester.ensureSemantics();
    expect(
      tester.getSemantics(find.byType(SteadyTortoise)),
      isNot(isSemantics(hasTapAction: true)),
    );
    semantics.dispose();
  });

  group('curious (#520)', () {
    const curious = CharlesMood.curious;

    testWidgets('a check-in: he reacts still facing the place, then turns '
        'back, calm', (tester) async {
      await tester.pumpWidget(host(0, mood: curious));
      expect(pose(tester), tortoiseCuriousStill);

      // The answer ends the empty week in the same moment.
      await tester.pumpWidget(host(1));
      await tester.pump();
      await tester.pump(seconds * 2);
      expect(pose(tester), tortoiseCheckInAt(2, facing: -1));
      await tester.pumpAndSettle();
      expect(find.byType(SteadyTortoise), findsOneWidget);
    });

    testWidgets('looks out and draws back, over and over', (tester) async {
      await tester.pumpWidget(host(0, mood: curious, idles: true));
      await tester.pump();
      await tester.pump(seconds * 2);
      expect(pose(tester).reach, 1);
      await tester.pump(seconds * 3);
      expect(pose(tester).reach, 0);
      await tester.pump(seconds * 2);
      expect(pose(tester).reach, 1);
    });

    testWidgets('with reduced motion: neck out and still; a check-in changes '
        'his face, still facing it', (tester) async {
      await tester.pumpWidget(
        host(0, mood: curious, idles: true, reducedMotion: true),
      );
      expect(pose(tester), tortoiseCuriousStill);
      expect(tester.hasRunningAnimations, isFalse);
      await tester.pumpWidget(host(1, idles: true, reducedMotion: true));
      expect(pose(tester).happy, isTrue);
      expect(pose(tester).facing, -1);
      expect(pose(tester).reach, 0);
      await tester.pump(CheckInTortoise.stillDuration);
      expect(find.byType(SteadyTortoise), findsOneWidget);
    });
  });

  testWidgets('a check-in takes over from the morning stretch', (tester) async {
    await tester.pumpWidget(host(0, idles: true));
    await tester.pumpWidget(host(0, idles: true, stretches: 1));
    await tester.pump();
    await tester.pump(seconds);
    expect(pose(tester), tortoiseStretchAt(1));

    await tester.pumpWidget(host(1, idles: true, stretches: 1));
    await tester.pump();
    await tester.pump(seconds);
    expect(pose(tester), tortoiseCheckInAt(1));
  });

  testWidgets('without idle motion nothing starts by itself, so a screen '
      'settles whatever the time is', (tester) async {
    await tester.pumpWidget(host(0));
    await tester.pumpWidget(host(0, stretches: 1));
    expect(tester.hasRunningAnimations, isFalse);
    await tester.pumpWidget(host(0, stretches: 1, mood: asleep));
    expect(tester.hasRunningAnimations, isFalse);
    expect(pose(tester), tortoiseAsleepStill);
    await tester.pumpWidget(host(0, stretches: 1));
    expect(tester.hasRunningAnimations, isFalse);
    expect(find.byType(SteadyTortoise), findsOneWidget);
  });

  testWidgets("left alone he breathes, and z's drift up while he sleeps", (
    tester,
  ) async {
    await tester.pumpWidget(host(0, idles: true));
    await tester.pump(seconds);
    final first = pose(tester);
    await tester.pump(seconds);
    expect(pose(tester).shell, isNot(first.shell));

    await tester.pumpWidget(host(0, idles: true, mood: asleep));
    await tester.pump();
    await tester.pump(seconds * 2);
    expect(pose(tester).zs, hasLength(2));
    expect(tester.hasRunningAnimations, isTrue);
  });

  testWidgets('with reduced motion he is still: no breathing, stretch or tap, '
      'one z, and his face still changes', (tester) async {
    Widget still({
      int dances = 0,
      int stretches = 0,
      CharlesMood mood = CharlesMood.calm,
    }) => host(
      dances,
      stretches: stretches,
      mood: mood,
      idles: true,
      reducedMotion: true,
    );
    await tester.pumpWidget(still());
    await tester.pumpWidget(still(stretches: 1));
    await tester.tap(charles);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(SteadyTortoise), findsOneWidget);
    expect(tester.hasRunningAnimations, isFalse);

    await tester.pumpWidget(still(stretches: 1, mood: asleep));
    expect(pose(tester), tortoiseAsleepStill);
    await tester.pumpWidget(still(dances: 1, stretches: 1, mood: asleep));
    expect(pose(tester), tortoiseHappyStill);
    await tester.pump(CheckInTortoise.stillDuration);
    expect(pose(tester), tortoiseAsleepStill);
    expect(tester.hasRunningAnimations, isFalse);
  });
}
