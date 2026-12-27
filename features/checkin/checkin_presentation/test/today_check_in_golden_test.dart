import 'package:checkin_domain/checkin_domain.dart';
import 'package:checkin_domain/testing.dart';
import 'package:checkin_presentation/checkin_presentation.dart';
import 'package:daily_metrics_domain/daily_metrics_domain.dart';
import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

import 'helpers/fake_check_in_repository.dart';
import 'helpers/fake_metrics_repository.dart';
import 'helpers/goldens.dart';

void main() {
  Future<void> pumpScene(
    WidgetTester tester, {
    required DateTime now,
    required Brightness look,
    String? promise,
    bool lastWeek = false,
  }) async {
    await loadGoldenFonts();
    tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const week = [
      LoggingStatus.logged,
      LoggingStatus.partial,
      LoggingStatus.skipped,
      LoggingStatus.logged,
      LoggingStatus.logged,
      LoggingStatus.partial,
      LoggingStatus.logged,
    ];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          checkInRepositoryProvider.overrideWithValue(FakeCheckInRepository()),
          weekMetricsRepositoryProvider.overrideWithValue(
            FakeMetricsRepository(
              onGetRange: (from, _) => Ok([
                for (final (i, status) in week.indexed)
                  if (DateTime(
                    from.year,
                    from.month,
                    from.day + i,
                  ).isBefore(DateTime(now.year, now.month, now.day)))
                    DailyMetric(
                      date: DateTime(from.year, from.month, from.day + i),
                      loggingStatus: status,
                    ),
              ]),
            ),
          ),
          checkInClockProvider.overrideWithValue(() => now),
          promiseSupportAvailableProvider.overrideWithValue(true),
          promiseRepositoryProvider.overrideWithValue(
            InMemoryPromiseRepository([
              if (promise != null)
                WeekPromise(weekStart: weekCardStart(now), text: promise),
            ]),
          ),
        ],
        child: ShadcnApp(
          theme: look == Brightness.light ? steadyLightTheme : steadyTheme,
          surfaceBuilder: (_, child) =>
              SteadyAppearance(brightness: look, child: child),
          home: Scaffold(
            child: SingleChildScrollView(
              child: TodayCheckIn(
                date: now,
                header: const SizedBox(height: 100),
                // The longest in the app's list.
                quote:
                    'Bail out the water while it reaches only the ankles, '
                    'lest it reach the knees.',
                quoteAuthor: 'Igbo proverb',
                onShare: () {},
                onLastWeekRequested: lastWeek ? () {} : null,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  // Goldens: macOS only, and only once their PNGs exist (see goldenSkip).
  // After an intentional visual change, regenerate on a Mac with
  // `flutter test --update-goldens test/today_check_in_golden_test.dart`.
  group('TodayCheckIn goldens', () {
    const thursday = 'goldens/today_thursday.png';
    testGolden('a full week, the longest quote', thursday, (tester) async {
      await pumpScene(
        tester,
        now: DateTime(2026, 10, 22, 21),
        look: Brightness.dark,
        promise: 'Walk after dinner',
      );
      await expectLater(find.byType(Scaffold), matchesGoldenFile(thursday));
    });

    const friday = 'goldens/today_friday_light.png';
    testGolden('a new week, in the light look', friday, (tester) async {
      await pumpScene(
        tester,
        now: DateTime(2026, 10, 23, 14),
        look: Brightness.light,
        lastWeek: true,
      );
      await expectLater(find.byType(Scaffold), matchesGoldenFile(friday));
    });
  });
}
