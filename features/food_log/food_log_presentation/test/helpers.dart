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
      saved = InMemorySavedFoodRepository(clock: () => testNow),
      analytics = RecordingAnalytics();

  /// Apple Health.
  final HoldableFoodLog log;

  /// The estimate service.
  final FakeFoodEstimator estimator;

  /// Meals waiting for their estimate.
  final InMemoryPendingEstimateRepository pending;

  /// The camera and Vision, reading a label (#239).
  final FakeLabelReader labelReader;

  /// Saved foods (`saved_foods.json`).
  final InMemorySavedFoodRepository saved;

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

  /// The overrides for these fakes.
  List<Override> get overrides => [
    foodLogSupportAvailableProvider.overrideWithValue(supported),
    foodLogRepositoryProvider.overrideWithValue(log),
    foodEstimatorProvider.overrideWithValue(estimatorOverride ?? estimator),
    pendingEstimateRepositoryProvider.overrideWithValue(pending),
    labelReaderProvider.overrideWithValue(labelReader),
    savedFoodRepositoryProvider.overrideWithValue(saved),
    foodLogClockProvider.overrideWithValue(() => testNow),
    foodAppOnScreenProvider.overrideWithValue(() => onScreen),
    foodEstimateNotificationsProvider.overrideWithValue(notifications),
    foodBackgroundWorkProvider.overrideWithValue(background),
    foodSpeechRecognizerProvider.overrideWithValue(speech),
    analyticsProvider.overrideWithValue(analytics),
  ];
}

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
