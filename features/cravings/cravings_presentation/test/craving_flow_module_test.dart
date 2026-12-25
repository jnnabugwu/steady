import 'package:cravings_domain/cravings_domain.dart';
import 'package:cravings_presentation/cravings_presentation.dart';
import 'package:cravings_presentation/src/craving_breather.dart';
import 'package:failures/failures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

import 'helpers/fake_craving_repository.dart';

/// Words the flow must never show (docs/research/craving_support.md §4).
final _forbidden = RegExp(
  'calor|kcal|streak|score|resist|willpower|give in|gave in|slip|cheat|'
  'great job|well done|proud|success|fail|stay strong|junk|treat',
  caseSensitive: false,
);

void main() {
  late FakeCravingRepository repository;
  late int closed;
  late int finished;

  setUp(() {
    repository = FakeCravingRepository();
    closed = 0;
    finished = 0;
  });

  Future<void> pump(
    WidgetTester tester, {
    bool disableAnimations = false,
    bool accessibleNavigation = false,
  }) async {
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          cravingRepositoryProvider.overrideWithValue(repository),
          cravingClockProvider.overrideWithValue(
            () => DateTime(2026, 10, 23, 20),
          ),
          cravingIdGeneratorProvider.overrideWithValue(() => 'id-1'),
        ],
        child: ShadcnApp(
          theme: steadyTheme,
          home: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                disableAnimations: disableAnimations,
                accessibleNavigation: accessibleNavigation,
              ),
              child: CravingFlowModule(
                onClosed: () => closed++,
                onFinished: () => finished++,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  void expectNoForbiddenCopy(WidgetTester tester) {
    for (final text in tester.widgetList<Text>(find.byType(Text))) {
      final data = text.data ?? '';
      expect(_forbidden.hasMatch(data), isFalse, reason: data);
    }
  }

  Future<void> tap(WidgetTester tester, String key) async {
    await tester.tap(find.byKey(Key(key)));
    await tester.pump();
  }

  testWidgets('the full path with a breather, ending at "It passed"', (
    tester,
  ) async {
    await pump(tester);
    expect(find.text('Having a craving?'), findsOneWidget);
    expect(find.text('How strong is it?'), findsOneWidget);
    expectNoForbiddenCopy(tester);

    await tap(tester, 'cravingIntensityBefore_4');
    expect(find.text("What's behind it?"), findsOneWidget);
    for (final label in [
      'Hungry',
      'Bored',
      'Stressed',
      'Tired',
      'Habit / saw it',
      'Not sure',
    ]) {
      expect(find.text(label), findsOneWidget);
    }
    await tap(tester, 'cravingReason_stressed');
    await tap(tester, 'cravingReason_tired');
    expectNoForbiddenCopy(tester);
    await tap(tester, 'cravingReasonsNext');

    expect(find.text('Take a breather with Charles?'), findsOneWidget);
    expectNoForbiddenCopy(tester);
    await tap(tester, 'cravingBreather_inAndOut');

    expect(find.byType(CravingBreather), findsOneWidget);
    expect(find.text(CravingBreather.pictureLine), findsOneWidget);
    expect(find.text('Breathe in'), findsOneWidget);
    expect(find.text('Breath 1 of 6 · 1:00 left'), findsOneWidget);
    expectNoForbiddenCopy(tester);

    // It ends on its own, on the minute.
    await tester.pump(const Duration(milliseconds: 59900));
    expect(find.text('Breath 6 of 6 · 0:01 left'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump();
    expect(find.byType(CravingBreather), findsNothing);
    expect(find.text('Still want it?'), findsOneWidget);
    expect(find.text('How strong is it now?'), findsOneWidget);

    await tap(tester, 'cravingIntensityAfter_2');
    await tap(tester, 'cravingOutcome_passed');
    await tester.pump();

    expect(find.text('Noted.'), findsOneWidget);
    expectNoForbiddenCopy(tester);
    final saved = repository.events.single;
    expect(saved.intensityBefore, 4);
    expect(saved.intensityAfter, 2);
    expect(saved.reasons, {CravingReason.stressed, CravingReason.tired});
    expect(saved.tookMinute, isTrue);
    expect(saved.outcome, CravingOutcome.passed);

    // No close button at an ending; Done finishes.
    expect(find.byKey(const Key('cravingCloseButton')), findsNothing);
    await tap(tester, 'cravingDone');
    expect(finished, 1);
    expect(closed, 0);
  });

  testWidgets('hungry ends with "eating something is a good call", no wait', (
    tester,
  ) async {
    await pump(tester);
    await tap(tester, 'cravingIntensityBefore_3');
    await tap(tester, 'cravingReason_hungry');
    await tap(tester, 'cravingReasonsNext');
    await tester.pump();

    expect(
      find.text(
        'Sounds like you might actually be hungry. Eating something is a '
        'good call.',
      ),
      findsOneWidget,
    );
    expect(find.text('Take a breather with Charles?'), findsNothing);
    expect(repository.events.single.outcome, CravingOutcome.hungry);
    await tap(tester, 'cravingDone');
    expect(finished, 1);
  });

  testWidgets('"Not now" skips the breather', (tester) async {
    await pump(tester);
    await tap(tester, 'cravingIntensityBefore_2');
    await tap(tester, 'cravingReasonsNext');
    await tap(tester, 'cravingNotNow');

    expect(find.text('Still want it?'), findsOneWidget);
    await tap(tester, 'cravingOutcome_havingIt');
    await tester.pump();

    expect(find.text("That's okay. Log it when you're ready."), findsOneWidget);
    expect(repository.events.single.tookMinute, isFalse);
    expect(repository.events.single.reasons, isEmpty);
  });

  testWidgets('"Not sure" has its own neutral line', (tester) async {
    await pump(tester);
    await tap(tester, 'cravingIntensityBefore_5');
    await tap(tester, 'cravingReasonsNext');
    await tap(tester, 'cravingNotNow');
    await tap(tester, 'cravingOutcome_notSure');
    await tester.pump();
    expect(
      find.text("That's fine. You can check back in anytime."),
      findsOneWidget,
    );
  });

  for (final key in ['cravingBreatherSkip', 'cravingBreatherDoneEarly']) {
    testWidgets('$key ends the breather early', (tester) async {
      await pump(tester);
      await tap(tester, 'cravingIntensityBefore_3');
      await tap(tester, 'cravingReasonsNext');
      await tap(tester, 'cravingBreather_inAndOut');
      await tester.pump(const Duration(seconds: 5));

      await tap(tester, key);
      expect(find.text('Still want it?'), findsOneWidget);
      // The timer is gone: nothing fires later.
      await tester.pump(const Duration(seconds: 90));
      expect(find.text('Still want it?'), findsOneWidget);
    });
  }

  testWidgets('closing partway records nothing', (tester) async {
    await pump(tester);
    await tap(tester, 'cravingIntensityBefore_3');
    await tap(tester, 'cravingCloseButton');
    expect(closed, 1);
    expect(repository.saveCalls, isEmpty);
  });

  testWidgets('a failed save says so gently and can be retried', (
    tester,
  ) async {
    repository.onSave = (_) async =>
        const Err<Unit>(UnknownFailure('disk full'));
    await pump(tester);
    await tap(tester, 'cravingIntensityBefore_3');
    await tap(tester, 'cravingReasonsNext');
    await tap(tester, 'cravingNotNow');
    await tap(tester, 'cravingOutcome_passed');
    await tester.pump();

    expect(find.textContaining("couldn't be saved"), findsOneWidget);
    repository.onSave = null;
    await tap(tester, 'cravingRetrySave');
    await tester.pump();
    expect(find.textContaining("couldn't be saved"), findsNothing);
    expect(repository.events, hasLength(1));
  });

  testWidgets('every control has a label and a 44pt target', (tester) async {
    final semantics = tester.ensureSemantics();
    await pump(tester);
    expect(find.bySemanticsLabel('1 of 5, mild'), findsOneWidget);
    expect(find.bySemanticsLabel('5 of 5, strong'), findsOneWidget);
    expect(find.bySemanticsLabel('Close'), findsOneWidget);
    for (var i = 1; i <= 5; i++) {
      final size = tester.getSize(find.byKey(Key('cravingIntensityBefore_$i')));
      expect(size.height, greaterThanOrEqualTo(44));
      expect(size.width, greaterThanOrEqualTo(44));
    }
    await tap(tester, 'cravingIntensityBefore_3');
    for (final reason in CravingReason.values) {
      final size = tester.getSize(
        find.byKey(Key('cravingReason_${reason.name}')),
      );
      expect(size.height, greaterThanOrEqualTo(44));
    }
    await tap(tester, 'cravingReason_bored');
    expect(
      tester.getSemantics(find.byKey(const Key('cravingReason_bored'))),
      matchesSemantics(
        label: 'Bored',
        isButton: true,
        isSelected: true,
        hasSelectedState: true,
        isEnabled: true,
        hasEnabledState: true,
        hasTapAction: true,
        isFocusable: true,
        hasFocusAction: true,
      ),
    );
    semantics.dispose();
  });

  group('the breather', () {
    Future<void> open(
      WidgetTester tester,
      BreathingExercise exercise, {
      bool disableAnimations = false,
      bool accessibleNavigation = false,
    }) async {
      await pump(
        tester,
        disableAnimations: disableAnimations,
        accessibleNavigation: accessibleNavigation,
      );
      await tap(tester, 'cravingIntensityBefore_3');
      await tap(tester, 'cravingReasonsNext');
      await tap(tester, 'cravingBreather_${exercise.name}');
    }

    CustomPainter shape(WidgetTester tester) => tester
        .widget<CustomPaint>(find.byKey(const Key('cravingBreatherShape')))
        .painter!;
    double fullness(WidgetTester tester) =>
        (shape(tester) as BreathCirclePainter).fullness;
    ({double from, double to}) lit(WidgetTester tester) =>
        (shape(tester) as BreathBoxPainter).lit;

    String text(WidgetTester tester, String key) =>
        tester.widget<Text>(find.byKey(Key(key))).data!;

    /// Records what's announced or sent on the platform channel.
    List<Object?> listen(
      WidgetTester tester,
      Object? Function(Object? message) pick,
    ) {
      final heard = <Object?>[];
      final messenger = tester.binding.defaultBinaryMessenger
        ..setMockDecodedMessageHandler<Object?>(SystemChannels.accessibility, (
          message,
        ) async {
          final picked = pick(message);
          if (picked != null) heard.add(picked);
          return null;
        });
      addTearDown(
        () => messenger.setMockDecodedMessageHandler<Object?>(
          SystemChannels.accessibility,
          null,
        ),
      );
      return heard;
    }

    Object? announcement(Object? message) {
      final map = message! as Map<Object?, Object?>;
      if (map['type'] != 'announce') return null;
      return (map['data']! as Map<Object?, Object?>)['message'];
    }

    testWidgets('the choice shows both, and the way out for held breath', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pump(tester);
      await tap(tester, 'cravingIntensityBefore_3');
      await tap(tester, 'cravingReasonsNext');
      expect(
        find.bySemanticsLabel('In and out. In for 4, out for 6. 1 min'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(
          'Box breathing. In, hold, out, hold, 4 each. 1½ min',
        ),
        findsOneWidget,
      );
      expect(
        find.text(
          'If holding your breath feels uncomfortable, pick In and out.',
        ),
        findsOneWidget,
      );
      semantics.dispose();
    });

    testWidgets('In and out: the words, the count and the time left', (
      tester,
    ) async {
      await open(tester, BreathingExercise.inAndOut);
      expect(text(tester, 'cravingBreatherCount'), '4');
      // 16 seconds in: two into the second breath out, as in the design.
      await tester.pump(const Duration(seconds: 16));
      expect(find.text('Breathe out'), findsOneWidget);
      expect(text(tester, 'cravingBreatherCount'), '4');
      expect(
        text(tester, 'cravingBreatherProgress'),
        'Breath 2 of 6 · 0:44 left',
      );
    });

    testWidgets('Box breathing ends on its sixth box, at 1:36', (tester) async {
      await open(tester, BreathingExercise.box);
      await tester.pump(const Duration(seconds: 22));
      expect(find.text('Hold'), findsOneWidget);
      expect(text(tester, 'cravingBreatherCount'), '2');
      expect(text(tester, 'cravingBreatherProgress'), 'Box 2 of 6 · 1:14 left');
      await tester.pump(const Duration(milliseconds: 73900));
      expect(text(tester, 'cravingBreatherProgress'), 'Box 6 of 6 · 0:01 left');
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump();
      expect(find.text('Still want it?'), findsOneWidget);
    });

    testWidgets('Box breathing still records only that one was taken', (
      tester,
    ) async {
      await open(tester, BreathingExercise.box);
      await tap(tester, 'cravingBreatherSkip');
      await tap(tester, 'cravingOutcome_passed');
      await tester.pump();
      expect(repository.events.single.tookMinute, isTrue);
    });

    testWidgets('the circle fills on the way in and empties on the way out', (
      tester,
    ) async {
      await open(tester, BreathingExercise.inAndOut);
      expect(fullness(tester), 0);
      await tester.pump(const Duration(seconds: 4));
      expect(fullness(tester), 1);
      await tester.pump(const Duration(seconds: 3));
      expect(fullness(tester), closeTo(0.5, 0.01));
    });

    testWidgets('the dot goes along one side per step', (tester) async {
      await open(tester, BreathingExercise.box);
      expect(lit(tester).to, 0);
      await tester.pump(const Duration(seconds: 4));
      expect(lit(tester).to, 0.25);
      await tester.pump(const Duration(seconds: 6));
      expect(lit(tester).to, 0.625);
      // The next box starts again.
      await tester.pump(const Duration(seconds: 6));
      expect(lit(tester).to, 0);
    });

    testWidgets('with reduced motion nothing moves, at the same pace', (
      tester,
    ) async {
      await open(tester, BreathingExercise.inAndOut, disableAnimations: true);
      final first = fullness(tester);
      await tester.pump(const Duration(seconds: 3));
      expect(fullness(tester), first);
      expect(find.text('Breathe in'), findsOneWidget);
      expect(text(tester, 'cravingBreatherCount'), '1');
      await tester.pump(const Duration(seconds: 3));
      expect(fullness(tester), first);
      expect(find.text('Breathe out'), findsOneWidget);
    });

    testWidgets('with reduced motion the box lights one side at a time', (
      tester,
    ) async {
      await open(tester, BreathingExercise.box, disableAnimations: true);
      expect(lit(tester), (from: 0, to: 0.25));
      await tester.pump(const Duration(seconds: 3));
      expect(lit(tester), (from: 0, to: 0.25));
      await tester.pump(const Duration(seconds: 1));
      expect(lit(tester), (from: 0.25, to: 0.5));
    });

    testWidgets('leaving the app pauses it', (tester) async {
      await open(tester, BreathingExercise.inAndOut);
      await tester.pump(const Duration(seconds: 5));
      const before = 'Breath 1 of 6 · 0:55 left';
      expect(text(tester, 'cravingBreatherProgress'), before);

      [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ].forEach(tester.binding.handleAppLifecycleStateChanged);
      await tester.pump(const Duration(minutes: 10));
      [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ].forEach(tester.binding.handleAppLifecycleStateChanged);
      await tester.pump();
      expect(text(tester, 'cravingBreatherProgress'), before);
      await tester.pump(const Duration(seconds: 5));
      expect(
        text(tester, 'cravingBreatherProgress'),
        'Breath 2 of 6 · 0:50 left',
      );
    });

    testWidgets('a light tap marks each step', (tester) async {
      final taps = <Object?>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'HapticFeedback.vibrate') taps.add(call.arguments);
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await open(tester, BreathingExercise.inAndOut);
      taps.clear();
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      expect(taps, [
        'HapticFeedbackType.lightImpact',
        'HapticFeedbackType.lightImpact',
      ]);
    });

    testWidgets('a screen reader hears each step once, in a word or two', (
      tester,
    ) async {
      final heard = listen(tester, announcement);
      await open(tester, BreathingExercise.box, accessibleNavigation: true);
      for (var i = 0; i < 17; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      expect(heard, [
        'Breathe in',
        'Hold',
        'Breathe out',
        'Hold',
        'Breathe in',
      ]);
    });

    testWidgets('without a screen reader nothing is announced', (tester) async {
      final heard = listen(tester, announcement);
      await open(tester, BreathingExercise.box);
      for (var i = 0; i < 17; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      expect(heard, isEmpty);
    });

    testWidgets('the time left reads as a calm estimate, not every second', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await open(tester, BreathingExercise.inAndOut);
      const label = 'Breath 1 of 6, about 60 seconds left';
      expect(find.bySemanticsLabel(label), findsOneWidget);
      await tester.pump(const Duration(seconds: 7));
      expect(find.bySemanticsLabel(label), findsOneWidget);
      semantics.dispose();
    });

    for (final exercise in BreathingExercise.values) {
      testWidgets('${exercise.name} fits a small iPhone at large text', (
        tester,
      ) async {
        await open(tester, exercise);
        tester.view.physicalSize = const Size(320, 568) * 3;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        await tester.pump();
        expect(tester.takeException(), isNull);
        await tap(tester, 'cravingBreatherDoneEarly');
        expect(find.text('Still want it?'), findsOneWidget);
      });
    }

    testWidgets('the choice fits a small iPhone at large text', (tester) async {
      await pump(tester);
      await tap(tester, 'cravingIntensityBefore_3');
      await tap(tester, 'cravingReasonsNext');
      tester.view.physicalSize = const Size(320, 568) * 3;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await tester.pump();
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.byKey(const Key('cravingNotNow')));
      await tester.pump();
      await tap(tester, 'cravingNotNow');
      expect(find.text('Still want it?'), findsOneWidget);
    });
  });
}
