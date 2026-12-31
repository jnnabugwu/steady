import 'package:coach_domain/coach_domain.dart' show CoachCopy;
import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:metrics_presentation/metrics_presentation.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

import 'helpers/fake_health_kit_repository.dart';

void main() {
  final today = DateTime(2026, 12, 14);
  late List<Uri> links;
  late int closed;
  late int answered;

  setUp(() {
    links = [];
    closed = 0;
    answered = 0;
  });

  Future<void> pump(
    WidgetTester tester, {
    FakeHealthKitRepository? health,
    double textScale = 1,
  }) async {
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          metricsHealthKitRepositoryProvider.overrideWithValue(health),
        ],
        child: ShadcnApp(
          theme: steadyTheme,
          home: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(textScale)),
              child: CalorieCalculatorModule(
                today: today,
                onClosed: () => closed++,
                onLinkRequested: links.add,
                onAnswered: () => answered++,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  FakeHealthKitRepository weighing(
    double kg, {
    WeightUnit unit = WeightUnit.pounds,
  }) => FakeHealthKitRepository(
    days: [
      HealthDayTotals(date: DateTime(2026, 12, 2), weightKg: kg + 3),
      HealthDayTotals(date: DateTime(2026, 12, 12), weightKg: kg),
    ],
    weightUnit: unit,
  );

  Finder field(String label) => find.byKey(Key('calculator_$label'));

  Future<void> enter(WidgetTester tester, String label, String value) async {
    await tester.enterText(field(label), value);
    await tester.pump();
  }

  String entered(WidgetTester tester, String label) =>
      tester.widget<TextField>(field(label)).controller!.text;

  Future<void> tap(WidgetTester tester, String key) async {
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
  }

  String text(WidgetTester tester, String key) =>
      tester.widget<Text>(find.byKey(Key(key))).data!;

  /// A 35-year-old man, 5 ft 10 in, some walking.
  Future<void> fillIn(WidgetTester tester, {String age = '35'}) async {
    await enter(tester, 'Height, feet', '5');
    await enter(tester, 'Height, inches', '10');
    await enter(tester, 'Age', age);
    await tap(tester, 'calculator_male');
    await tap(tester, 'calculator_someWalking');
  }

  testWidgets('the caution comes first, and nothing shows until filled in', (
    tester,
  ) async {
    await pump(tester, health: weighing(82.554));
    expect(
      tester.getTopLeft(find.byKey(const Key('calculatorCaution'))).dy,
      lessThan(tester.getTopLeft(field('Weight')).dy),
    );
    bool ready() =>
        tester
            .widget<PrimaryButton>(find.byKey(const Key('calculatorShow')))
            .onPressed !=
        null;
    expect(ready(), isFalse);
    await fillIn(tester);
    expect(ready(), isTrue);
  });

  testWidgets("the weight starts from Health's latest reading", (tester) async {
    await pump(tester, health: weighing(82.554));
    expect(entered(tester, 'Weight'), '182');
    expect(find.text('From Apple Health, Sat, Dec 12'), findsOneWidget);

    // Still Health's in the other units.
    await tap(tester, 'calculatorUnits');
    expect(entered(tester, 'Weight'), '82.6');
    expect(find.text('From Apple Health, Sat, Dec 12'), findsOneWidget);

    // Typed over: it isn't Health's any more.
    await enter(tester, 'Weight', '190');
    expect(find.textContaining('From Apple Health'), findsNothing);
  });

  testWidgets('shows one range, the caveats and the helpline', (tester) async {
    await pump(tester, health: weighing(82.554));
    await fillIn(tester);
    await tap(tester, 'calculatorShow');

    // 1766.8 at rest x 1.375 = 2429.3, 10% either side.
    expect(text(tester, 'calculatorRange'), '2,200 – 2,650');
    expect(find.textContaining('isn’t medical advice'), findsOneWidget);
    expect(find.text(CoachCopy.helpLine), findsOneWidget);
    expect(find.textContaining('lose'), findsNothing);
  });

  testWidgets('kilograms and centimeters give the same range', (tester) async {
    await pump(
      tester,
      health: FakeHealthKitRepository(weightUnit: WeightUnit.pounds),
    );
    await enter(tester, 'Weight', '182');
    await fillIn(tester);
    await tap(tester, 'calculatorUnits');
    expect(entered(tester, 'Weight'), '82.6');
    expect(entered(tester, 'Height'), '177.8');
    await tap(tester, 'calculatorShow');
    expect(text(tester, 'calculatorRange'), '2,200 – 2,650');

    await tap(tester, 'calculatorChange');
    await tap(tester, 'calculatorUnits');
    expect(entered(tester, 'Height, feet'), '5');
    expect(entered(tester, 'Height, inches'), '10');
  });

  testWidgets('Health in kilograms asks in kilograms, commas too', (
    tester,
  ) async {
    await pump(tester, health: weighing(82.5, unit: WeightUnit.kilograms));
    expect(entered(tester, 'Weight'), '82.5');
    await enter(tester, 'Weight', '82,6');
    await enter(tester, 'Height', '177,8');
    await enter(tester, 'Age', '35');
    await tap(tester, 'calculator_male');
    await tap(tester, 'calculator_someWalking');
    await tap(tester, 'calculatorShow');
    expect(text(tester, 'calculatorRange'), '2,200 – 2,650');
  });

  testWidgets('a failed Health read just leaves the weight to type', (
    tester,
  ) async {
    await pump(
      tester,
      health: weighing(80)..failure = const UnknownFailure('locked'),
    );
    expect(entered(tester, 'Weight'), isEmpty);
    expect(find.textContaining('locked'), findsNothing);
  });

  group('no range', () {
    Future<void> expectNone(WidgetTester tester, String why) async {
      await tap(tester, 'calculatorShow');
      expect(find.byKey(const Key('calculatorRange')), findsNothing);
      expect(find.byKey(const Key('calculatorNoRange')), findsOneWidget);
      expect(find.textContaining(why), findsOneWidget);
      expect(find.text(CoachCopy.helpLine), findsOneWidget);
    }

    testWidgets('under 18', (tester) async {
      await pump(tester, health: weighing(82.554));
      await fillIn(tester, age: '17');
      await expectNone(tester, 'only works for adults');
    });

    testWidgets('pregnant or breastfeeding', (tester) async {
      await pump(tester, health: weighing(82.554));
      await fillIn(tester);
      await tap(tester, 'calculatorPregnant');
      await expectNone(tester, 'pregnancy or breastfeeding');
    });

    testWidgets('underweight', (tester) async {
      await pump(tester, health: weighing(50));
      await fillIn(tester);
      await expectNone(tester, 'isn’t a good guide');
    });
  });

  testWidgets("a number that can't be right says which", (tester) async {
    await pump(tester, health: weighing(82.554));
    await fillIn(tester);
    await enter(tester, 'Height, inches', '12');
    await tap(tester, 'calculatorShow');
    expect(text(tester, 'calculatorProblem'), startsWith('Check your height'));

    await enter(tester, 'Height, inches', '');
    expect(find.byKey(const Key('calculatorProblem')), findsNothing);
    await enter(tester, 'Age', '1.5');
    await tap(tester, 'calculatorShow');
    expect(text(tester, 'calculatorProblem'), startsWith('Check your age'));
    expect(answered, 0);
  });

  testWidgets('says where it comes from, with both studies', (tester) async {
    await pump(tester, health: weighing(82.554));
    await fillIn(tester);
    await tap(tester, 'calculatorShow');
    await tap(tester, 'calculatorSource');
    await tap(tester, 'calculatorFormulaStudy');
    await tap(tester, 'calculatorAccuracyStudy');
    expect(links, [
      CalorieCalculatorModule.formulaStudy,
      CalorieCalculatorModule.accuracyStudy,
    ]);
  });

  testWidgets('closing forgets everything, and saves nothing to Health', (
    tester,
  ) async {
    final health = weighing(82.554);
    await pump(tester, health: health);
    await fillIn(tester);
    await enter(tester, 'Weight', '190');
    await tap(tester, 'calculatorShow');
    await tap(tester, 'calculatorBack');
    expect(closed, 1);
    expect(health.savedWeights, isEmpty);

    await tester.pumpWidget(const SizedBox());
    await pump(tester, health: health);
    expect(entered(tester, 'Weight'), '182');
    expect(entered(tester, 'Age'), isEmpty);
    expect(find.byKey(const Key('calculatorRange')), findsNothing);
  });

  testWidgets('fits at double text size', (tester) async {
    await pump(tester, health: weighing(82.554), textScale: 2);
    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
