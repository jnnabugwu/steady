import 'dart:typed_data';

import 'package:checkin_domain/checkin_domain.dart';
import 'package:checkin_domain/testing.dart';
import 'package:checkin_presentation/checkin_presentation.dart';
import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_sync_data/health_sync_data.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:metrics_presentation/metrics_presentation.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:steady/main.dart';
import 'package:steady/providers.dart';
import 'package:steady/story_share.dart';
import 'package:steady/usage_sharing.dart';
import 'package:ui_kit/ui_kit.dart';

import 'helpers/fake_post_hog.dart';

/// "Share last week" (#458): Today's button and the recap's make the same
/// picture, with the recap's averages and weight change, in the real app
/// over made-up data.
void main() {
  const fromToday = (path: '/', button: 'promiseShareLastWeek');
  const fromRecap = (path: '/recap', button: 'recapShareLastWeek');

  late List<({Uint8List png, String fileName})> shared;
  late FakePostHogClient postHog;

  setUp(() {
    shared = [];
    postHog = FakePostHogClient();
  });

  HealthDayTotals day(
    int d, {
    int? steps,
    int? eaten,
    int? burned,
    double? kg,
  }) => HealthDayTotals(
    date: DateTime(2026, 12, d),
    steps: steps,
    caloriesEatenOther: eaten,
    caloriesBurnedActive: burned,
    weightKg: kg,
  );

  /// Last week is Fri 18 – Thu 24 December. Its Thursday has numbers of its
  /// own, which the picture used to show in place of the averages.
  List<HealthDayTotals> week({int start = 18, double? friday = 82.6}) => [
    day(17, steps: 99999),
    day(18, steps: 6000, eaten: 2000, burned: 500),
    day(24, steps: 8000, eaten: 2200, burned: 700),
    day(25, steps: 100, eaten: 300, burned: 50, kg: friday),
    day(
      start,
      steps: start == 18 ? 6000 : null,
      kg: 83.2,
      eaten: start == 18 ? 2000 : null,
      burned: start == 18 ? 500 : null,
    ),
  ];

  /// The app on [today], with "Share last week" tapped at [from].
  Future<void> openShare(
    WidgetTester tester,
    ({String path, String button}) from, {
    int today = 25,
    List<HealthDayTotals>? days,
  }) async {
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.defaultRouteNameTestValue = from.path;
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    final clock = DateTime(2026, 12, today, 10);
    final sink = sharingPostHog(postHog);
    final byDay = {for (final d in days ?? week()) d.date: d};
    final container = ProviderContainer(
      overrides: [
        ...appProviderOverrides,
        checkInClockProvider.overrideWithValue(() => clock),
        healthKitRepositoryProvider.overrideWithValue(
          InMemoryHealthKitRepository(
            status: HealthAuthorizationStatus.requested,
            clock: () => clock,
            days: byDay.values.toList(),
          ),
        ),
        postHogAnalyticsProvider.overrideWithValue(sink),
        promiseSupportAvailableProvider.overrideWithValue(true),
        promiseRepositoryProvider.overrideWithValue(
          InMemoryPromiseRepository([
            WeekPromise(
              weekStart: DateTime(2026, 12, 18),
              text: 'Walk after dinner',
            ),
          ]),
        ),
        weekCardSharerProvider.overrideWithValue(({
          required png,
          required fileName,
          origin,
        }) async {
          shared.add((png: png, fileName: fileName));
          return const Ok(
            ShareOutcome(
              ShareStatus.shared,
              app: 'com.apple.UIKit.activity.Message',
            ),
          );
        }),
      ],
    );
    addTearDown(container.dispose);
    final store = container.read(dailyMetricRepositoryProvider);
    for (final (d, status) in [
      (18, LoggingStatus.logged),
      (19, LoggingStatus.partial),
      (20, LoggingStatus.skipped),
    ]) {
      await store.upsert(DateTime(2026, 12, d), loggingStatus: status);
    }
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const SteadyApp()),
    );
    await tester.runAsync(() => sink.status);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(Key(from.button)));
    await tester.tap(find.byKey(Key(from.button)));
    await tester.pumpAndSettle();
  }

  Finder inStory(Finder finder) =>
      find.descendant(of: find.byKey(const Key('storyCard')), matching: finder);

  Future<void> share(WidgetTester tester) async {
    final before = shared.length;
    await tester.ensureVisible(find.byKey(const Key('storyShareButton')));
    await tester.runAsync(() async {
      await tester.tap(find.byKey(const Key('storyShareButton')));
      final deadline = DateTime.now().add(const Duration(seconds: 10));
      while (shared.length == before && DateTime.now().isBefore(deadline)) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
    });
    await tester.pumpAndSettle();
  }

  /// Every word on the picture, what a screen reader says included.
  List<String> words(WidgetTester tester) => [
    for (final text in tester.widgetList<RichText>(
      inStory(find.byType(RichText)),
    ))
      text.text.toPlainText(),
    for (final label in tester.widgetList<Semantics>(
      inStory(find.byType(Semantics)),
    ))
      ?label.properties.label,
  ];

  testWidgets('both buttons make the same picture', (tester) async {
    await openShare(tester, fromToday);
    final today = words(tester);
    await share(tester);
    await tester.pumpWidget(const SizedBox());
    await openShare(tester, fromRecap);
    expect(words(tester), today);
    await share(tester);

    expect(shared, hasLength(2));
    expect(shared.last.png, shared.first.png);
    expect(shared.last.fileName, shared.first.fileName);
    expect(postHog.sent('button_tapped'), [
      {'button': 'shareLastWeek'},
      {'button': 'shareLastWeekFromRecap'},
    ]);
    for (final event in postHog.sent('story_shared')) {
      expect(event, {
        'outcome': 'shared',
        'app': 'messages',
        'eaten': true,
        'health': true,
        'weight': true,
        'promise': true,
        'dance': 'none',
        'week': 'last',
      });
    }
  });

  for (final from in [fromToday, fromRecap]) {
    testWidgets("from ${from.path}: the recap's averages and percentage, no "
        'bars and never a weight', (tester) async {
      await openShare(tester, from);

      expect(
        find.descendant(
          of: find.byType(StoryShareDialog),
          matching: find.text('Share last week'),
        ),
        findsOneWidget,
      );
      for (final text in [
        'Avg eaten',
        'Avg burned',
        'Avg steps',
        '2,100',
        '600',
        '7,000',
        '−0.7%',
        'Friday to Friday',
        'Walk after dinner',
      ]) {
        expect(inStory(find.text(text)), findsOneWidget, reason: text);
      }
      for (final tile in tester.widgetList<MetricTile>(
        inStory(find.byType(MetricTile)),
      )) {
        expect(tile.showSparkline, isFalse);
        expect(tile.onPressed, isNull);
      }
      final all = words(tester).join('\n');
      expect(all, isNot(matches(RegExp(r'\b(kg|lb|lbs|pounds|kilograms)\b'))));
      expect(all, isNot(contains('83.2')));
      expect(all, isNot(contains('82.6')));
    });
  }

  testWidgets('every switch starts on, and each takes its own off', (
    tester,
  ) async {
    await openShare(tester, fromRecap);
    const switches = [
      'storyPromiseSwitch',
      'storyEatenSwitch',
      'storyHealthSwitch',
      'storyWeightSwitch',
    ];
    for (final key in switches) {
      expect(
        tester.widget<Switch>(find.byKey(Key(key))).value,
        isTrue,
        reason: key,
      );
    }

    Future<void> off(String key) async {
      await tester.ensureVisible(find.byKey(Key(key)));
      await tester.tap(find.byKey(Key(key)));
      await tester.pumpAndSettle();
    }

    await off('storyEatenSwitch');
    expect(inStory(find.text('Avg eaten')), findsNothing);
    expect(inStory(find.byType(MetricTile)), findsNWidgets(2));
    await off('storyHealthSwitch');
    expect(inStory(find.byType(MetricTile)), findsNothing);
    await off('storyWeightSwitch');
    expect(inStory(find.byType(WeeklyWeightCard)), findsNothing);
    await off('storyPromiseSwitch');
    expect(inStory(find.text('Walk after dinner')), findsNothing);
  });

  testWidgets('a start that is not a Friday is named by its date', (
    tester,
  ) async {
    await openShare(tester, fromRecap, days: week(start: 19));
    expect(inStory(find.text('since Dec 19')), findsOneWidget);
  });

  testWidgets('one weigh-in: the weight switch is off and says why', (
    tester,
  ) async {
    await openShare(tester, fromRecap, days: week(friday: null));
    final weight = tester.widget<Switch>(
      find.byKey(const Key('storyWeightSwitch')),
    );
    expect((weight.value, weight.onChanged), (false, null));
    expect(
      find.text('Needs an earlier weigh-in to compare with'),
      findsOneWidget,
    );
    expect(inStory(find.byType(WeeklyWeightCard)), findsNothing);
  });

  testWidgets("Today's button keeps the averages after the recap is gone", (
    tester,
  ) async {
    await openShare(tester, fromToday, today: 28);
    expect(inStory(find.text('7,000')), findsOneWidget);
    expect(inStory(find.text('Friday to Friday')), findsOneWidget);
  });
}
