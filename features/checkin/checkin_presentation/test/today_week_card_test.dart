// TodayWeekCard: Charles's question, tonight's stone as the check-in
// button, the picker, the counts and Share.
import 'package:checkin_domain/checkin_domain.dart';
import 'package:checkin_presentation/checkin_presentation.dart';
import 'package:daily_metrics_domain/daily_metrics_domain.dart';
import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

import 'helpers/fake_check_in_repository.dart';
import 'helpers/fake_metrics_repository.dart';

void main() {
  // Thursday 2026-10-22, the artboard's day; its week starts Fri Oct 16.
  final today = DateTime(2026, 10, 22);
  late FakeCheckInRepository repository;
  late FakeMetricsRepository metrics;

  setUp(() {
    repository = FakeCheckInRepository();
    metrics = FakeMetricsRepository(
      onGetRange: (_, _) => Ok([
        for (final (i, s) in [
          LoggingStatus.logged,
          LoggingStatus.partial,
          LoggingStatus.skipped,
          LoggingStatus.logged,
          LoggingStatus.partial,
          LoggingStatus.logged,
        ].indexed)
          DailyMetric(date: DateTime(2026, 10, 16 + i), loggingStatus: s),
      ]),
    );
  });

  Future<ProviderContainer> pump(
    WidgetTester tester,
    Widget child, {
    bool settle = true,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          checkInRepositoryProvider.overrideWithValue(repository),
          weekMetricsRepositoryProvider.overrideWithValue(metrics),
          checkInClockProvider.overrideWithValue(
            () => DateTime(2026, 10, 22, 21),
          ),
        ],
        child: ShadcnApp(
          theme: steadyTheme,
          home: SingleChildScrollView(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [child],
            ),
          ),
        ),
      ),
    );
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
    }
    return ProviderScope.containerOf(tester.element(find.byWidget(child)));
  }

  group('TodayWeekCard', () {
    Future<void> show(
      WidgetTester tester, {
      VoidCallback? onShare,
      VoidCallback? onDone,
    }) => pump(
      tester,
      TodayWeekCard(
        date: today,
        greeting: 'Good evening',
        onShare: onShare,
        onCheckInCompleted: onDone,
      ),
    );

    testWidgets("Charles asks; no picker until tonight's stone is tapped", (
      tester,
    ) async {
      await show(tester);

      expect(find.text('Good evening!'), findsOneWidget);
      expect(
        find.text('How did logging go today? Tap tonight’s stone.'),
        findsOneWidget,
      );
      expect(find.byType(StatusOptionTile), findsNothing);
      // The legend keeps only Skipped: the counts sit beside Share.
      expect(find.text('Logged fully'), findsNothing);
      expect(find.text('Skipped'), findsOneWidget);
    });

    testWidgets(
      'the stone opens the picker; a pick logs, closes it, shimmies',
      (tester) async {
        var done = 0;
        await show(tester, onDone: () => done++);

        await tester.tap(find.byKey(const Key('cairnTodayButton')));
        await tester.pumpAndSettle();
        expect(find.byType(StatusOptionTile), findsNWidgets(3));

        await tester.tap(find.byKey(const Key('checkInButton_logged')));
        await tester.pumpAndSettle();

        expect(repository.logCheckInCalls, [(today, CheckInStatus.logged)]);
        expect(find.byType(StatusOptionTile), findsNothing);
        expect(find.text('Thanks, that’s tonight’s stone.'), findsOneWidget);
        expect(done, 1);
      },
    );

    testWidgets('tapping the stone again closes the picker', (tester) async {
      await show(tester);

      await tester.tap(find.byKey(const Key('cairnTodayButton')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('cairnTodayButton')));
      await tester.pumpAndSettle();

      expect(find.byType(StatusOptionTile), findsNothing);
      expect(repository.logCheckInCalls, isEmpty);
    });

    testWidgets('counts logged fully and partial; Share reports its tap', (
      tester,
    ) async {
      var shared = 0;
      await show(tester, onShare: () => shared++);

      // The stubbed week: 3 logged fully, 2 partial, 1 skipped.
      expect(find.text('3 logged fully', findRichText: true), findsOneWidget);
      expect(find.text('2 partial', findRichText: true), findsOneWidget);

      await tester.tap(find.byKey(const Key('cairnWeekShareButton')));
      expect(shared, 1);
    });

    testWidgets('no Share button without onShare', (tester) async {
      await show(tester);
      expect(find.byKey(const Key('cairnWeekShareButton')), findsNothing);
    });

    testWidgets('a failed save keeps the picker open and says so', (
      tester,
    ) async {
      repository.onLogCheckIn = (_, _) =>
          const Err(PlatformChannelFailure('write failed', code: 'E_IO'));
      await show(tester);

      await tester.tap(find.byKey(const Key('cairnTodayButton')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('checkInButton_partial')));
      await tester.pumpAndSettle();

      expect(find.byType(StatusOptionTile), findsNWidgets(3));
      expect(find.textContaining('Something went wrong'), findsOneWidget);
    });
  });
}
