// TodayCheckIn: the question, the week's boulders in their landscape, the
// answers, the promise and the new week.
import 'package:analytics/analytics.dart';
import 'package:analytics/testing.dart';
import 'package:checkin_domain/checkin_domain.dart';
import 'package:checkin_domain/testing.dart';
import 'package:checkin_presentation/checkin_presentation.dart';
import 'package:checkin_presentation/src/check_in_line.dart';
import 'package:checkin_presentation/src/check_in_tortoise.dart';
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

  group('TodayCheckIn', () {
    Future<void> show(
      WidgetTester tester, {
      VoidCallback? onShare,
      VoidCallback? onDone,
      VoidCallback? onLastWeek,
      DateTime? now,
      String? quote,
      Size size = const Size(390, 844),
      double text = 1,
    }) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = text;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final at = now ?? DateTime(2026, 10, 22, 21);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            checkInRepositoryProvider.overrideWithValue(repository),
            weekMetricsRepositoryProvider.overrideWithValue(metrics),
            checkInClockProvider.overrideWithValue(() => at),
          ],
          child: ShadcnApp(
            theme: steadyTheme,
            home: SingleChildScrollView(
              child: TodayCheckIn(
                date: at,
                quote: quote,
                quoteAuthor: quote == null ? null : 'Aesop',
                onShare: onShare,
                onCheckInCompleted: onDone,
                onLastWeekRequested: onLastWeek,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    final logged = find.byKey(const Key('checkInButton_logged'));
    final answered = find.byKey(const Key('todayAnswered'));
    String said(WidgetTester tester) =>
        tester.widget<SteadySectionTitle>(answered).text;

    testWidgets('asks, over the week, with the three answers ready', (
      tester,
    ) async {
      await show(tester);

      expect(find.text('How did today go?'), findsOneWidget);
      for (final answer in ['Went well', 'Partly', 'Not today']) {
        expect(find.text(answer), findsOneWidget);
      }
      final cairn = tester.widget<CairnWeek>(find.byType(CairnWeek));
      expect(cairn.days.map((d) => d.status), [
        LoggingStatus.logged,
        LoggingStatus.partial,
        LoggingStatus.skipped,
        LoggingStatus.logged,
        LoggingStatus.partial,
        LoggingStatus.logged,
        null,
      ]);
      expect(cairn.days.last.isToday, isTrue);
      expect(answered, findsNothing);
      // No promise to make where promises aren't bound.
      expect(find.byKey(const Key('promiseMake')), findsNothing);
    });

    testWidgets('an answer is saved, lands, and takes the buttons away', (
      tester,
    ) async {
      var done = 0;
      await show(tester, onDone: () => done++);

      await tester.tap(logged);
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(PosedTortoise), findsOneWidget);
      await tester.pumpAndSettle();

      expect(repository.logCheckInCalls, [(today, CheckInStatus.logged)]);
      expect(logged, findsNothing);
      expect(checkInNightLines, contains(said(tester)));
      expect(
        tester.widget<CairnWeek>(find.byType(CairnWeek)).days.last.status,
        LoggingStatus.logged,
      );
      expect(done, 1);
    });

    testWidgets('every answer gets the same line and the same reaction', (
      tester,
    ) async {
      final lines = <String>{};
      final reactions = <String>{};
      for (final status in CheckInStatus.values) {
        await tester.pumpWidget(const SizedBox());
        repository = FakeCheckInRepository();
        await show(tester, now: DateTime(2026, 10, 22, 14));
        await tester.tap(find.byKey(Key('checkInButton_${status.name}')));
        await tester.pump();
        // There as soon as the answer is saved.
        lines.add(said(tester));
        final frames = <int>[];
        for (var i = 0; i < 30; i++) {
          await tester.pump(const Duration(milliseconds: 100));
          frames.add(
            tester
                .widget<PosedTortoise>(find.byType(PosedTortoise))
                .pose
                .hashCode,
          );
        }
        expect(frames.toSet().length, greaterThan(20));
        reactions.add(frames.join(','));
        await tester.pumpAndSettle();
        lines.add(said(tester));
      }
      expect(lines, hasLength(1));
      expect(reactions, hasLength(1));
    });

    testWidgets('until 9 PM, nobody is sent to sleep', (tester) async {
      await show(tester, now: DateTime(2026, 10, 22, 20, 59));
      await tester.tap(logged);
      await tester.pumpAndSettle();
      expect(checkInDayLines, contains(said(tester)));
    });

    testWidgets('Change brings the answers back, and saves another', (
      tester,
    ) async {
      await show(tester);
      await tester.tap(logged);
      await tester.pumpAndSettle();
      final line = said(tester);
      await tester.tap(find.byKey(const Key('checkInChange')));
      await tester.pumpAndSettle();
      expect(logged, findsOneWidget);

      await tester.tap(find.byKey(const Key('checkInButton_partial')));
      await tester.pumpAndSettle();
      expect(repository.logCheckInCalls.last, (today, CheckInStatus.partial));
      expect(said(tester), line);
    });

    testWidgets('a failed save keeps the answers and says so', (tester) async {
      repository.onLogCheckIn = (_, _) =>
          const Err(PlatformChannelFailure('write failed', code: 'E_IO'));
      await show(tester);

      await tester.tap(logged);
      await tester.pumpAndSettle();

      expect(logged, findsOneWidget);
      expect(find.textContaining('Something went wrong'), findsOneWidget);
    });

    testWidgets('Share this week, only with somewhere to go', (tester) async {
      final share = find.byKey(const Key('cairnWeekShareButton'));
      await show(tester);
      expect(share, findsNothing);

      var shared = 0;
      await show(tester, onShare: () => shared++);
      await tester.tap(share);
      expect(shared, 1);
    });

    group('Charles follows the clock (#518)', () {
      CharlesMood mood(WidgetTester tester) =>
          tester.widget<CheckInTortoise>(find.byType(CheckInTortoise)).mood;
      int stretches(WidgetTester tester) => tester
          .widget<CheckInTortoise>(find.byType(CheckInTortoise))
          .stretches;
      late DateTime clock;

      Future<void> open(WidgetTester tester, {bool visible = true}) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              checkInRepositoryProvider.overrideWithValue(repository),
              weekMetricsRepositoryProvider.overrideWithValue(metrics),
              checkInClockProvider.overrideWithValue(() => clock),
            ],
            child: ShadcnApp(
              theme: steadyTheme,
              home: TickerMode(
                enabled: visible,
                child: SingleChildScrollView(child: TodayCheckIn(date: today)),
              ),
            ),
          ),
        );
        await tester.pump();
      }

      void comeBack(WidgetTester tester) => tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);

      testWidgets('asleep from 9 PM to 6 AM, awake at 6 PM', (tester) async {
        for (final (hour, minute, asleep) in [
          (5, 59, true),
          (6, 0, false),
          (18, 0, false),
          (20, 59, false),
          (21, 0, true),
          (23, 59, true),
          (0, 0, true),
        ]) {
          await tester.pumpWidget(const SizedBox());
          clock = DateTime(2026, 10, 22, hour, minute);
          await open(tester);
          expect(
            mood(tester),
            asleep ? CharlesMood.asleep : CharlesMood.calm,
            reason: '$hour:$minute',
          );
        }
      });

      testWidgets('falls asleep at 9 PM and wakes at 6 AM with Today open', (
        tester,
      ) async {
        clock = DateTime(2026, 10, 22, 20, 30);
        await open(tester);
        expect(mood(tester), CharlesMood.calm);

        clock = DateTime(2026, 10, 22, 21);
        await tester.pump(const Duration(minutes: 30));
        expect(mood(tester), CharlesMood.asleep);

        clock = DateTime(2026, 10, 23, 6);
        await tester.pump(const Duration(hours: 9));
        expect(mood(tester), CharlesMood.calm);
      });

      testWidgets('reads the clock on the way back to the app', (tester) async {
        clock = DateTime(2026, 10, 22, 20);
        await open(tester);
        clock = DateTime(2026, 10, 22, 22);
        comeBack(tester);
        await tester.pump();
        expect(mood(tester), CharlesMood.asleep);
      });

      testWidgets('stretches the first time Today is up in a morning, once', (
        tester,
      ) async {
        clock = DateTime(2026, 10, 22, 8);
        await open(tester);
        expect(stretches(tester), 1);
        clock = DateTime(2026, 10, 22, 9);
        comeBack(tester);
        await tester.pump();
        await tester.pump();
        expect(stretches(tester), 1);
        // The next morning, still in memory.
        clock = DateTime(2026, 10, 23, 7);
        comeBack(tester);
        await tester.pump();
        await tester.pump();
        expect(stretches(tester), 2);
        await tester.pumpAndSettle();
      });

      testWidgets('no stretch before 6 AM or from noon', (tester) async {
        for (final (hour, minute, times) in [
          (5, 59, 0),
          (6, 0, 1),
          (11, 59, 1),
          (12, 0, 0),
          (20, 0, 0),
        ]) {
          await tester.pumpWidget(const SizedBox());
          clock = DateTime(2026, 10, 22, hour, minute);
          await open(tester);
          expect(stretches(tester), times, reason: '$hour:$minute');
        }
      });

      testWidgets('under another tab, the stretch waits for Today', (
        tester,
      ) async {
        clock = DateTime(2026, 10, 22, 8);
        await open(tester, visible: false);
        expect(stretches(tester), 0);
        await open(tester);
        expect(stretches(tester), 1);
      });
    });

    group('an empty week (#520)', () {
      CharlesMood mood(WidgetTester tester) =>
          tester.widget<CheckInTortoise>(find.byType(CheckInTortoise)).mood;

      void week(List<LoggingStatus?> days) => metrics = FakeMetricsRepository(
        onGetRange: (_, _) => Ok([
          for (final (i, status) in days.indexed)
            DailyMetric(
              date: DateTime(2026, 10, 16 + i),
              loggingStatus: status,
              caloriesEaten: 1800,
            ),
        ]),
      );

      testWidgets('he is curious on its first day, and calm once it is '
          'answered, whatever the answer', (tester) async {
        for (final status in CheckInStatus.values) {
          await tester.pumpWidget(const SizedBox());
          repository = FakeCheckInRepository();
          week([]);
          await show(tester, now: DateTime(2026, 10, 16, 14));
          expect(mood(tester), CharlesMood.curious);
          await tester.tap(find.byKey(Key('checkInButton_${status.name}')));
          await tester.pumpAndSettle();
          expect(mood(tester), CharlesMood.calm);
        }
      });

      testWidgets('later in a week with no boulders too, food logged or not', (
        tester,
      ) async {
        week([null, null, null]);
        await show(tester, now: DateTime(2026, 10, 18, 14));
        expect(mood(tester), CharlesMood.curious);
      });

      testWidgets('not with a boulder, a "Not today" included', (tester) async {
        week([LoggingStatus.skipped]);
        await show(tester, now: DateTime(2026, 10, 17, 14));
        expect(mood(tester), CharlesMood.calm);
      });

      testWidgets('not when today is already answered', (tester) async {
        repository = FakeCheckInRepository(
          onGetStatus: (_) => const Ok(CheckInStatus.partial),
        );
        week([]);
        await show(tester, now: DateTime(2026, 10, 16, 14));
        expect(mood(tester), CharlesMood.calm);
      });

      testWidgets('asleep from 9 PM, never curious', (tester) async {
        week([]);
        await show(tester, now: DateTime(2026, 10, 16, 20, 59));
        expect(mood(tester), CharlesMood.curious);
        for (final hour in [0, 5, 21, 23]) {
          await tester.pumpWidget(const SizedBox());
          await show(tester, now: DateTime(2026, 10, 16, hour));
          expect(mood(tester), CharlesMood.asleep, reason: '$hour');
        }
      });

      testWidgets('not when the week could not be read', (tester) async {
        metrics = FakeMetricsRepository(
          onGetRange: (_, _) =>
              const Err(PlatformChannelFailure('no', code: 'E_IO')),
        );
        await show(tester, now: DateTime(2026, 10, 16, 14));
        expect(mood(tester), CharlesMood.calm);
      });

      testWidgets('with his neck out he stays clear of the boulders', (
        tester,
      ) async {
        await loadGoldenFonts();
        week([]);
        await show(tester, now: DateTime(2026, 10, 16, 14));
        final box = tester.getRect(find.byType(CheckInTortoise));
        // Mirrored and stretched out, his head goes 5 of 64 units past it.
        expect(
          tester.getRect(find.byKey(const Key('checkInCairn'))).right,
          lessThan(box.left - box.height * 5 / 64),
        );
      });
    });

    group('a new week', () {
      final friday = DateTime(2026, 10, 16, 21);
      setUp(() {
        metrics = FakeMetricsRepository(
          onGetRange: (from, _) => Ok([
            if (from == DateTime(2026, 10, 9))
              for (var i = 0; i < 7; i++)
                DailyMetric(
                  date: DateTime(2026, 10, 9 + i),
                  loggingStatus: LoggingStatus.logged,
                ),
          ]),
        );
      });

      testWidgets('has a clear spot, and last week on the hill', (
        tester,
      ) async {
        var opened = 0;
        await show(tester, now: friday, onLastWeek: () => opened++);

        expect(find.text('How did today go?'), findsOneWidget);
        expect(find.byType(CairnWeek), findsNWidgets(2));
        final semantics = tester.ensureSemantics();
        expect(
          find.bySemanticsLabel('Last week, open the recap'),
          findsOneWidget,
        );
        semantics.dispose();
        // It stands above the spot, clear of it.
        final last = find.byKey(const Key('todayLastWeek'));
        final spot = find.descendant(
          of: find.byKey(const Key('checkInCairn')),
          matching: find.byType(CairnStone),
        );
        expect(tester.getRect(last).bottom, lessThan(tester.getRect(spot).top));
        await tester.tap(last);
        expect(opened, 1);
      });

      testWidgets('there is no pile to talk about on its first day', (
        tester,
      ) async {
        // Both lines would come round in eleven Fridays.
        for (var week = 0; week < 11; week++) {
          await tester.pumpWidget(const SizedBox());
          final now = DateTime(2026, 10, 16 + 7 * week, 14);
          await show(tester, now: now);
          await tester.tap(logged);
          await tester.pumpAndSettle();
          expect(checkInDayLines, contains(said(tester)));
          expect(checkInPileLines, isNot(contains(said(tester))));
        }
      });

      testWidgets('without a recap to open, the hill is empty', (tester) async {
        await show(tester, now: friday);
        expect(find.byKey(const Key('todayLastWeek')), findsNothing);
      });

      testWidgets(
        'the line about it goes once Friday is answered, and there is '
        'something to share',
        (tester) async {
          final share = find.byKey(const Key('cairnWeekShareButton'));
          await show(tester, now: friday, onShare: () {});
          expect(share, findsNothing);
          await tester.tap(logged);
          await tester.pumpAndSettle();
          expect(find.byKey(const Key('todayNewWeek')), findsNothing);
          expect(share, findsOneWidget);
        },
      );
    });

    group('the quote of the day (#359)', () {
      // The longest in the app's list (daily_quote.dart).
      const longest =
          'Bail out the water while it reaches only the ankles, '
          'lest it reach the knees.';
      final quote = find.byKey(const Key('todayQuote'));

      testWidgets('is beside a full stack, over Charles, touching neither', (
        tester,
      ) async {
        await loadGoldenFonts();
        await show(tester, quote: longest);

        expect(find.text('\u201c$longest\u201d'), findsOneWidget);
        expect(find.text('Aesop'), findsOneWidget);
        final words = tester.getRect(quote);
        final cairn = tester.getRect(find.byKey(const Key('checkInCairn')));
        expect(words.left, greaterThan(cairn.right));
        expect(words.top, greaterThanOrEqualTo(cairn.top));
        expect(
          tester.getRect(find.byKey(const Key('todayQuoteAuthor'))).bottom,
          lessThan(tester.getRect(find.byType(CheckInTortoise)).bottom),
        );
      });

      testWidgets('stays after a check-in', (tester) async {
        await show(tester, quote: longest);
        await tester.tap(logged);
        await tester.pumpAndSettle();
        expect(quote, findsOneWidget);
      });

      testWidgets('with large text the boulders shrink, and the quote goes '
          'under the answers', (tester) async {
        await loadGoldenFonts();
        await show(tester, quote: longest);
        final height = tester.getSize(find.byType(CairnWeek)).height;

        await show(tester, quote: longest, text: 2);
        expect(tester.takeException(), isNull);
        expect(
          tester.getSize(find.byType(CairnWeek)).height,
          lessThan(height * .7),
        );
        expect(
          tester.getRect(quote).top,
          greaterThan(
            tester
                .getRect(find.byKey(const Key('checkInButton_skipped')))
                .bottom,
          ),
        );
      });

      testWidgets('on a short iPhone the answers are still on screen', (
        tester,
      ) async {
        await loadGoldenFonts();
        await show(tester, quote: longest, size: const Size(375, 667));
        expect(tester.getRect(logged).bottom, lessThan(667 - 100));
      });
    });
  });

  group('TodayCheckIn with the weekly promise', () {
    final thisWeek = DateTime(2026, 10, 16);
    final lastWeek = DateTime(2026, 10, 9);

    Future<InMemoryPromiseRepository> show(
      WidgetTester tester,
      List<WeekPromise> saved, {
      bool offerReminder = false,
      VoidCallback? onRemind,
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TodayCheckIn(
                    date: now ?? today,
                    offerPromiseReminder: offerReminder,
                    onPromiseReminderRequested: onRemind,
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

      expect(find.text('Your promise: Walk'), findsOneWidget);
      expect(find.text('Kept it'), findsOneWidget);
      expect(find.text('Partly'), findsOneWidget);
      expect(find.text('Not today'), findsOneWidget);
      expect(find.text('Went well'), findsNothing);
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

    testWidgets("last week's can be kept as it is", (tester) async {
      var reminders = 0;
      final promises = await show(
        tester,
        [WeekPromise(weekStart: lastWeek, text: 'Water first')],
        offerReminder: true,
        onRemind: () => reminders++,
      );
      expect(find.textContaining('Water first'), findsNothing);

      await tester.tap(find.byKey(const Key('promiseMake')));
      await tester.pumpAndSettle();
      expect(find.text('Keep last week’s: Water first'), findsOneWidget);
      await tester.tap(find.byKey(const Key('promiseKeep')));
      await tester.pumpAndSettle();

      expect(promises.saved[thisWeek]?.text, 'Water first');
      expect(promises.saved[lastWeek]?.text, 'Water first');
      expect(find.text('Your promise: Water first'), findsOneWidget);
      // Keeping it isn't an answer about the reminder.
      expect(reminders, 0);
    });

    testWidgets('after more than a week away, starts afresh', (tester) async {
      final promises = await show(tester, [
        WeekPromise(weekStart: DateTime(2026, 10, 2), text: 'Water first'),
      ]);

      await tester.tap(find.byKey(const Key('promiseMake')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('promiseKeep')), findsNothing);
      // Nothing is written for the weeks between.
      expect(promises.saved.keys, [DateTime(2026, 10, 2)]);
    });

    testWidgets('a promise lasts until Friday midnight', (tester) async {
      final last = WeekPromise(weekStart: lastWeek, text: 'Water first');
      await show(tester, [last], now: DateTime(2026, 10, 15, 23, 59));
      expect(find.byKey(const Key('weekPromise')), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await show(tester, [last], now: DateTime(2026, 10, 16));
      expect(find.byKey(const Key('weekPromise')), findsNothing);
      expect(find.byKey(const Key('promiseMake')), findsOneWidget);
    });

    group('records how it was saved, never the words', () {
      Future<List<Object?>> saveOver(
        WidgetTester tester,
        List<WeekPromise> saved, {
        required String button,
        String? text,
        bool keep = false,
      }) async {
        final analytics = RecordingAnalytics();
        await show(tester, saved, analytics: analytics);
        await tester.tap(find.byKey(Key(button)));
        await tester.pumpAndSettle();
        if (keep) {
          await tester.tap(find.byKey(const Key('promiseKeep')));
          await tester.pumpAndSettle();
        }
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
        expect(
          await saveOver(tester, [last], button: 'promiseMake', keep: true),
          [
            {'how': 'kept'},
          ],
        );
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
