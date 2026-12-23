// TodayWeekCard: Charles's question, tonight's stone as the check-in
// button, the picker, the counts and Share.
import 'package:analytics/analytics.dart';
import 'package:analytics/testing.dart';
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

    group('the quote of the day (#359)', () {
      Future<void> showQuote(WidgetTester tester, {String? signOff}) => pump(
        tester,
        TodayWeekCard(
          date: today,
          greeting: 'Good evening',
          quote: 'Slow and steady wins the race.',
          quoteAuthor: 'Aesop',
          signOff: signOff,
        ),
      );

      testWidgets('shows the quote, its author and the question', (
        tester,
      ) async {
        await showQuote(tester, signOff: 'Steadily stacking days.');

        expect(
          find.text('\u201cSlow and steady wins the race.\u201d'),
          findsOneWidget,
        );
        expect(find.text('Aesop'), findsOneWidget);
        expect(
          find.text('How did logging go today? Tap tonight’s stone.'),
          findsOneWidget,
        );
        expect(find.byKey(const Key('charlesSignOff')), findsNothing);
      });

      testWidgets('after a check-in: thanks and the sign-off, quote stays', (
        tester,
      ) async {
        await showQuote(tester, signOff: 'Steadily stacking days.');

        await tester.tap(find.byKey(const Key('cairnTodayButton')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('checkInButton_partial')));
        await tester.pumpAndSettle();

        expect(find.text('Thanks, that’s tonight’s stone.'), findsOneWidget);
        expect(find.text('Steadily stacking days.'), findsOneWidget);
        expect(find.byKey(const Key('todayQuote')), findsOneWidget);
      });

      testWidgets('with no sign-off given, none shows after a check-in', (
        tester,
      ) async {
        await showQuote(tester);

        await tester.tap(find.byKey(const Key('cairnTodayButton')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('checkInButton_logged')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('charlesSignOff')), findsNothing);
      });

      testWidgets('without a quote the card looks as it did', (tester) async {
        await show(tester);

        expect(find.byKey(const Key('todayQuote')), findsNothing);
        expect(find.byKey(const Key('todayQuoteAuthor')), findsNothing);
      });

      testWidgets('Charles stands on the card even with the longer talk', (
        tester,
      ) async {
        await showQuote(tester);

        final words = tester.getRect(find.byKey(const Key('charlesAsk')));
        final cairn = tester.getRect(find.byKey(const Key('cairnTodayButton')));
        // The words end above the cairn: nothing overlaps.
        expect(words.bottom, lessThan(cairn.top));
        expect(tester.takeException(), isNull);
      });
    });
  });

  group('TodayWeekCard with the weekly promise', () {
    final thisWeek = DateTime(2026, 10, 16);
    final lastWeek = DateTime(2026, 10, 9);

    Future<InMemoryPromiseRepository> show(
      WidgetTester tester,
      List<WeekPromise> saved, {
      bool offerReminder = false,
      VoidCallback? onRemind,
      VoidCallback? onShareLastWeek,
      DateTime? now,
      Analytics? analytics,
    }) async {
      tester.view.physicalSize = const Size(390, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final promises = InMemoryPromiseRepository(saved);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            checkInRepositoryProvider.overrideWithValue(repository),
            weekMetricsRepositoryProvider.overrideWithValue(metrics),
            checkInClockProvider.overrideWithValue(
              () => now ?? DateTime(2026, 10, 22, 21),
            ),
            if (analytics != null)
              analyticsProvider.overrideWithValue(analytics),
            promiseSupportAvailableProvider.overrideWithValue(true),
            promiseRepositoryProvider.overrideWithValue(promises),
          ],
          child: ShadcnApp(
            theme: steadyTheme,
            home: SingleChildScrollView(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TodayWeekCard(
                    date: now ?? today,
                    greeting: 'Good evening',
                    offerPromiseReminder: offerReminder,
                    onPromiseReminderRequested: onRemind,
                    onShareLastWeek: onShareLastWeek,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return promises;
    }

    testWidgets('shows the promise and answers it', (tester) async {
      await show(tester, [WeekPromise(weekStart: thisWeek, text: 'Walk')]);

      expect(find.text('Walk'), findsOneWidget);
      expect(
        find.text('Did you keep your promise today? Tap tonight’s stone.'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('cairnTodayButton')));
      await tester.pumpAndSettle();
      expect(find.text('Kept it'), findsOneWidget);
      // The picker's option and the legend's entry.
      expect(find.text('Not today'), findsNWidgets(2));
      expect(find.text('Fully'), findsNothing);
    });

    testWidgets('with none, makes one and asks for the reminder', (
      tester,
    ) async {
      var reminders = 0;
      final promises = await show(
        tester,
        const [],
        offerReminder: true,
        onRemind: () => reminders++,
      );

      await tester.tap(find.byKey(const Key('promiseMake')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('promiseField')), ' Walk ');
      await tester.pump();
      await tester.tap(find.byKey(const Key('promiseSave')));
      await tester.pumpAndSettle();

      expect(promises.saved[thisWeek]?.text, 'Walk');
      expect(reminders, 1);
      expect(find.byKey(const Key('weekPromise')), findsOneWidget);
    });

    testWidgets("keeps last week's in one tap", (tester) async {
      final promises = await show(tester, [
        WeekPromise(weekStart: lastWeek, text: 'Water first'),
      ]);

      await tester.tap(find.byKey(const Key('promiseKeep')));
      await tester.pumpAndSettle();

      expect(promises.saved[thisWeek]?.text, 'Water first');
    });

    testWidgets('only a day answered Kept it counts as kept', (tester) async {
      await show(tester, [WeekPromise(weekStart: thisWeek, text: 'Walk')]);

      // Three logged, two partial, one skipped.
      expect(find.text('3 of 6 days kept'), findsOneWidget);
    });

    group('a new week', () {
      final last = WeekPromise(weekStart: lastWeek, text: 'Water first');

      void lastWeekWas(List<LoggingStatus> statuses) =>
          metrics = FakeMetricsRepository(
            onGetRange: (from, _) => Ok([
              if (from == lastWeek)
                for (final (i, s) in statuses.indexed)
                  DailyMetric(
                    date: DateTime(2026, 10, 9 + i),
                    loggingStatus: s,
                  ),
            ]),
          );

      testWidgets("says how many days last week's was kept, and shares it", (
        tester,
      ) async {
        lastWeekWas([
          LoggingStatus.logged,
          LoggingStatus.partial,
          LoggingStatus.logged,
        ]);
        var shares = 0;
        await show(tester, [last], onShareLastWeek: () => shares++);

        expect(find.text('You kept it on 2 days.'), findsOneWidget);
        await tester.tap(find.byKey(const Key('promiseShareLastWeek')));
        expect(shares, 1);
      });

      testWidgets('says nothing about a week with no kept days', (
        tester,
      ) async {
        lastWeekWas([LoggingStatus.partial, LoggingStatus.skipped]);
        await show(tester, [last]);

        expect(find.byKey(const Key('promiseLastWeek')), findsNothing);
        expect(find.byKey(const Key('promiseKeep')), findsOneWidget);
      });

      testWidgets('after more than a week away, starts afresh', (tester) async {
        await show(tester, [
          WeekPromise(weekStart: DateTime(2026, 10, 2), text: 'Water first'),
        ], onShareLastWeek: () {});

        expect(find.byKey(const Key('promiseKeep')), findsNothing);
        expect(find.byKey(const Key('promiseShareLastWeek')), findsNothing);
        expect(find.text('Make a promise'), findsOneWidget);
      });

      testWidgets('starts at Friday midnight, not before', (tester) async {
        await show(tester, [last], now: DateTime(2026, 10, 15, 23, 59));
        expect(find.byKey(const Key('weekPromise')), findsOneWidget);
        expect(find.byKey(const Key('promiseKeep')), findsNothing);

        await tester.pumpWidget(const SizedBox());
        await show(tester, [last], now: DateTime(2026, 10, 16));
        expect(find.byKey(const Key('weekPromise')), findsNothing);
        expect(find.text('Last week: Water first'), findsOneWidget);
      });

      testWidgets('a skipped Friday still offers it, for the same week', (
        tester,
      ) async {
        final promises = await show(tester, [
          last,
        ], now: DateTime(2026, 10, 19, 9));

        await tester.tap(find.byKey(const Key('promiseKeep')));
        await tester.pumpAndSettle();

        expect(promises.saved[thisWeek]?.text, 'Water first');
        expect(promises.saved[lastWeek]?.text, 'Water first');
      });

      testWidgets('several weeks away starts afresh, with nothing in '
          'between', (tester) async {
        final promises = await show(tester, [
          last,
        ], now: DateTime(2026, 11, 14));

        expect(find.text('Make a promise'), findsOneWidget);
        expect(find.textContaining('Water first'), findsNothing);
        expect(find.byKey(const Key('promiseLastWeek')), findsNothing);
        // Nothing is written for the weeks between.
        expect(promises.saved.keys, [lastWeek]);
      });
    });

    group('records how it was saved, never the words', () {
      Future<List<Object?>> saveOver(
        WidgetTester tester,
        List<WeekPromise> saved, {
        required String button,
        String? text,
      }) async {
        final analytics = RecordingAnalytics();
        await show(tester, saved, analytics: analytics);
        await tester.tap(find.byKey(Key(button)));
        await tester.pumpAndSettle();
        if (text != null) {
          await tester.enterText(find.byKey(const Key('promiseField')), text);
          await tester.pump();
          await tester.tap(find.byKey(const Key('promiseSave')));
          await tester.pumpAndSettle();
        }
        return [
          for (final e in analytics.events)
            if (e.name == 'promise_saved') e.properties,
        ];
      }

      final last = WeekPromise(weekStart: lastWeek, text: 'Water first');

      testWidgets('made', (tester) async {
        expect(
          await saveOver(tester, const [], button: 'promiseMake', text: 'Walk'),
          [
            {'how': 'made'},
          ],
        );
      });

      testWidgets('kept', (tester) async {
        expect(await saveOver(tester, [last], button: 'promiseKeep'), [
          {'how': 'kept'},
        ]);
      });

      testWidgets('fresh', (tester) async {
        expect(
          await saveOver(tester, [last], button: 'promiseMake', text: 'Walk'),
          [
            {'how': 'fresh'},
          ],
        );
      });

      testWidgets("edited, even back to last week's words", (tester) async {
        expect(
          await saveOver(
            tester,
            [last, WeekPromise(weekStart: thisWeek, text: 'Walk')],
            button: 'promiseEdit',
            text: 'Water first',
          ),
          [
            {'how': 'edited'},
          ],
        );
      });
    });
  });
}
