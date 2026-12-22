import 'dart:typed_data';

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
      foodSearch = FakeFoodSearch(results: {'nutella': nutellaHits}),
      saved = InMemorySavedFoodRepository(clock: () => testNow),
      meals = InMemoryMealRepository(clock: () => testNow),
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

  /// Open Food Facts' search by name (#285): "nutella" finds
  /// [nutellaHits].
  final FakeFoodSearch foodSearch;

  /// Saved foods (`saved_foods.json`).
  final InMemorySavedFoodRepository saved;
  final InMemoryMealRepository meals;

  /// Usage events.
  final RecordingAnalytics analytics;

  /// Replaces [estimator] when set.
  FoodEstimator? estimatorOverride;

  /// Speech-to-text, or `null` for none.
  SpeechRecognizer? speech;

  /// Whether food logging is bound.
  bool supported = true;

  /// Whether Steady is on screen (for a result's banner or notification).
  bool onScreen = true;

  /// The ready-estimate notification, like iOS's (allowed already).
  final FakeFoodEstimateNotifications notifications =
      FakeFoodEstimateNotifications(
        reported: EstimateNotificationPermission.allowed,
        sheetAlreadyShown: true,
      );

  /// The background task an estimate runs under.
  final FakeFoodBackgroundWork background = FakeFoodBackgroundWork();

  /// The camera permission and the photo picker, like iOS's.
  FakeFoodPhotoSource photoSource = FakeFoodPhotoSource();

  /// Where a meal's photo waits.
  final InMemoryFoodPhotoStore photoStore = InMemoryFoodPhotoStore(
    clock: () => testNow,
  );

  /// The shrinker.
  final FakeFoodPhotoShrinker shrinker = FakeFoodPhotoShrinker();

  /// Every camera the photo screen made, in order.
  final List<FakeFoodCamera> cameras = [];

  /// Whether the next camera fails to open.
  bool cameraFails = false;

  /// Whether photos are bound.
  bool photos = true;

  /// The overrides for these fakes.
  List<Override> get overrides => [
    foodPhotoSourceProvider.overrideWithValue(photos ? photoSource : null),
    foodPhotoStoreProvider.overrideWithValue(photos ? photoStore : null),
    foodPhotoShrinkerProvider.overrideWithValue(photos ? shrinker : null),
    foodCameraFactoryProvider.overrideWithValue(
      photos
          ? () {
              final camera = FakeFoodCamera(fails: cameraFails);
              cameras.add(camera);
              return camera;
            }
          : null,
    ),
    foodLogSupportAvailableProvider.overrideWithValue(supported),
    foodLogRepositoryProvider.overrideWithValue(log),
    foodEstimatorProvider.overrideWithValue(estimatorOverride ?? estimator),
    pendingEstimateRepositoryProvider.overrideWithValue(pending),
    labelReaderProvider.overrideWithValue(labelReader),
    barcodeScannerProvider.overrideWithValue(barcodeScanner),
    productLookupProvider.overrideWithValue(productLookup),
    foodSearchProvider.overrideWithValue(foodSearch),
    savedFoodRepositoryProvider.overrideWithValue(saved),
    mealRepositoryProvider.overrideWithValue(meals),
    foodLogClockProvider.overrideWithValue(() => testNow),
    foodAppOnScreenProvider.overrideWithValue(() => onScreen),
    foodEstimateNotificationsProvider.overrideWithValue(notifications),
    foodBackgroundWorkProvider.overrideWithValue(background),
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

/// A tiny JPEG-looking photo: what a camera or the picker hands over.
Uint8List fakeJpeg([int tag = 1]) =>
    Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, tag, 0xFF, 0xD9]);

/// A [FoodPhotoShrinker] like the real one at the edges: a JPEG or PNG
/// comes back as a (smaller) JPEG, anything else is
/// `FoodPhotoUnreadableFailure`. Records what it was given.
class FakeFoodPhotoShrinker implements FoodPhotoShrinker {
  /// What it was asked to shrink.
  final List<Uint8List> given = [];

  @override
  ResultFuture<Uint8List> shrink(Uint8List original) async {
    given.add(original);
    final jpeg =
        original.length >= 3 &&
        original[0] == 0xFF &&
        original[1] == 0xD8 &&
        original[2] == 0xFF;
    final png =
        original.length >= 4 && original[0] == 0x89 && original[1] == 0x50;
    if (!jpeg && !png) return const Err(FoodPhotoUnreadableFailure());
    return Ok(
      Uint8List.fromList([
        0xFF,
        0xD8,
        0xFF,
        0xDB,
        ...original.take(8),
        0xFF,
        0xD9,
      ]),
    );
  }
}

/// A [FoodCamera] like the `camera` plugin's: no picture before [open]
/// succeeds or after [close]; [fails] makes [open] fail.
class FakeFoodCamera implements FoodCamera {
  /// Creates it.
  FakeFoodCamera({this.fails = false});

  /// Whether [open] fails.
  final bool fails;

  /// Whether it's open.
  bool isOpen = false;

  /// How many times it was closed.
  int closed = 0;

  /// How many pictures it took.
  int taken = 0;

  @override
  Future<Result<Unit>> open() async {
    if (fails) return const Err(FoodPhotoCameraFailure('no camera'));
    isOpen = true;
    return const Ok(unit);
  }

  @override
  Widget preview() =>
      const ColoredBox(key: Key('fakeCameraPreview'), color: Color(0xFF335544));

  @override
  Future<Result<Uint8List>> takePicture() async {
    if (!isOpen) return const Err(FoodPhotoCameraFailure('not open'));
    taken++;
    return Ok(fakeJpeg(taken));
  }

  @override
  Future<void> close() async {
    isOpen = false;
    closed++;
  }
}

/// What searching "nutella" finds (#285): [nutella], recorded per serving,
/// and a product with only its values per 100 g.
const nutellaHits = [
  FoodSearchHit(
    code: '0009800895250',
    name: 'Hazelnut Spread With Cocoa',
    brand: 'Nutella',
    kcalPer100: 540.54,
    kcalPerServing: 200,
    servingSize: '2 tbsp (37 g)',
  ),
  FoodSearchHit(
    code: '3017620422003',
    name: 'Nutella',
    brand: 'Ferrero',
    kcalPer100: 539,
  ),
];
