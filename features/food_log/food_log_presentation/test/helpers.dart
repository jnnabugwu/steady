import 'package:analytics/analytics.dart';
import 'package:analytics/testing.dart';
import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_domain/testing.dart';
import 'package:food_log_presentation/food_log_presentation.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:speech_domain/speech_domain.dart';
import 'package:ui_kit/ui_kit.dart';

/// "Now" in every food screen test: Wednesday, Dec 9 2026, 12:30.
final testNow = DateTime(2026, 12, 9, 12, 30);

/// The fakes behind a pumped food screen.
class FoodFakes {
  /// Fresh fakes; Health starts with write access not asked.
  FoodFakes()
    : log = HoldableFoodLog(clock: () => testNow),
      estimator = FakeFoodEstimator(),
      pending = InMemoryPendingEstimateRepository(clock: () => testNow),
      labelReader = FakeLabelReader(),
      barcodeScanner = FakeBarcodeScanner(),
      productLookup = FakeProductLookup(products: {nutella.code: nutella}),
      analytics = RecordingAnalytics();

  /// Apple Health.
  final HoldableFoodLog log;

  /// The estimate service.
  final FakeFoodEstimator estimator;

  /// Meals waiting for their estimate.
  final InMemoryPendingEstimateRepository pending;

  /// The camera and Vision, reading a label (#239).
  final FakeLabelReader labelReader;

  /// VisionKit's barcode scanner (#238); scans [nutella] unless told.
  final FakeBarcodeScanner barcodeScanner;

  /// Open Food Facts (#238), with [nutella] in it.
  final FakeProductLookup productLookup;

  /// Usage events.
  final RecordingAnalytics analytics;

  /// Replaces [estimator] when set.
  FoodEstimator? estimatorOverride;

  /// Speech-to-text, or `null` for none.
  SpeechRecognizer? speech;

  /// Whether food logging is bound.
  bool supported = true;

  /// The overrides for these fakes.
  List<Override> get overrides => [
    foodLogSupportAvailableProvider.overrideWithValue(supported),
    foodLogRepositoryProvider.overrideWithValue(log),
    foodEstimatorProvider.overrideWithValue(estimatorOverride ?? estimator),
    pendingEstimateRepositoryProvider.overrideWithValue(pending),
    labelReaderProvider.overrideWithValue(labelReader),
    barcodeScannerProvider.overrideWithValue(barcodeScanner),
    productLookupProvider.overrideWithValue(productLookup),
    foodLogClockProvider.overrideWithValue(() => testNow),
    foodSpeechRecognizerProvider.overrideWithValue(speech),
    analyticsProvider.overrideWithValue(analytics),
  ];
}

/// A product as Open Food Facts records it (values from its real reply,
/// `food_log_data/test/fixtures/open_food_facts/0009800895250.json`), with
/// a package size added so the whole-package choice shows.
const nutella = FoodProduct(
  code: '0009800895250',
  name: 'Hazelnut Spread With Cocoa',
  brand: 'Nutella',
  perServing: ProductNutrients(
    kcal: 200,
    proteinGrams: 2,
    carbsGrams: 22,
    fatGrams: 11,
  ),
  per100: ProductNutrients(
    kcal: 540.54,
    proteinGrams: 5.41,
    carbsGrams: 59.46,
    fatGrams: 29.73,
  ),
  servingSize: '2 tbsp (37 g)',
  servingQuantity: 37,
  packageQuantity: 370,
);

/// Pumps [child] at iPhone size in Steady's theme, with [fakes].
Future<void> pumpFood(
  WidgetTester tester,
  FoodFakes fakes,
  Widget child, {
  bool reduceMotion = false,
}) async {
  tester.view.physicalSize = const Size(390, 844) * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: fakes.overrides,
      child: ShadcnApp(
        theme: steadyTheme,
        home: MediaQuery(
          data: MediaQueryData(
            size: const Size(390, 844),
            disableAnimations: reduceMotion,
          ),
          child: child,
        ),
      ),
    ),
  );
  await tester.pump();
}

/// Taps the widget with [key], scrolling to it first.
Future<void> tapKey(WidgetTester tester, String key) async {
  final finder = find.byKey(Key(key));
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await tester.pump();
}

/// Whether the button with [key] can be pressed.
bool isEnabled(WidgetTester tester, String key) {
  final button = tester.widget(find.byKey(Key(key)));
  return switch (button) {
    PrimaryButton(:final onPressed) => onPressed != null,
    OutlineButton(:final onPressed) => onPressed != null,
    GhostButton(:final onPressed) => onPressed != null,
    IconButton(:final onPressed) => onPressed != null,
    Clickable(:final onPressed) => onPressed != null,
    _ => fail('not a button: $button'),
  };
}

/// [InMemoryFoodLogRepository] whose next [entriesFor] can be held open.
class HoldableFoodLog extends InMemoryFoodLogRepository {
  /// Creates it.
  HoldableFoodLog({super.clock});

  /// When set, the next read answers this instead.
  Future<Result<List<FoodEntry>>>? heldRead;

  @override
  ResultFuture<List<FoodEntry>> entriesFor(DateTime day) {
    final held = heldRead;
    heldRead = null;
    return held ?? super.entriesFor(day);
  }
}
