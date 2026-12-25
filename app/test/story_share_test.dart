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

/// The PNG's width and height, from its IHDR chunk.
(int, int) _pngSize(Uint8List png) {
  final header = ByteData.sublistView(png);
  return (header.getUint32(16), header.getUint32(20));
}

/// One call to the share seam.
typedef _Shared = ({Uint8List png, String fileName, Rect? origin});

void main() {
  // Tuesday 8 December 2026, 21:00; the week is Fri 4 – Thu 10 December.
  final now = DateTime(2026, 12, 8, 21);
  final today = DateTime(2026, 12, 8);

  late List<_Shared> shared;
  late FakePostHogClient postHog;

  /// What the fake share sheet answers: Messages unless a test changes it.
  late ShareOutcome sheetAnswer;

  setUp(() {
    shared = [];
    postHog = FakePostHogClient();
    sheetAnswer = const ShareOutcome(
      ShareStatus.shared,
      app: 'com.apple.UIKit.activity.Message',
    );
  });

  /// Health with this week's numbers, and weigh-ins of 100 kg on
  /// 1 December (a week ago, unless not [weighedWeekAgo]) and 99 kg today.
  InMemoryHealthKitRepository health({bool weighedWeekAgo = true}) =>
      InMemoryHealthKitRepository(
        status: HealthAuthorizationStatus.requested,
        days: [
          if (weighedWeekAgo)
            HealthDayTotals(date: DateTime(2026, 12), weightKg: 100),
          HealthDayTotals(
            date: today,
            steps: 11125,
            caloriesBurnedActive: 900,
            caloriesBurnedBasal: 2335,
            caloriesEatenOther: 1342,
            weightKg: 99,
          ),
        ],
      );

  /// The real app at `/`, with the real override list: the week checked in
  /// Friday to today, [healthKit] as Apple Health, the share sheet faked
  /// and usage events going through the real PostHog sink.
  Future<ProviderContainer> pumpApp(
    WidgetTester tester, {
    HealthKitRepository? healthKit,
    List<WeekPromise>? promises,
  }) async {
    // An iPhone's screen (390×844) at whatever ratio the test set, so the
    // whole dialog is on screen to tap, as on a phone.
    final ratio = tester.view.devicePixelRatio;
    tester.view.physicalSize = const Size(390, 844) * ratio;
    addTearDown(tester.view.resetPhysicalSize);
    final sink = sharingPostHog(postHog);
    final container = ProviderContainer(
      overrides: [
        ...appProviderOverrides,
        checkInClockProvider.overrideWithValue(() => now),
        if (healthKit != null)
          healthKitRepositoryProvider.overrideWithValue(healthKit),
        postHogAnalyticsProvider.overrideWithValue(sink),
        if (promises != null) ...[
          promiseSupportAvailableProvider.overrideWithValue(true),
          promiseRepositoryProvider.overrideWithValue(
            InMemoryPromiseRepository(promises),
          ),
        ],
        weekCardSharerProvider.overrideWithValue(({
          required png,
          required fileName,
          origin,
        }) async {
          shared.add((png: png, fileName: fileName, origin: origin));
          return Ok(sheetAnswer);
        }),
      ],
    );
    addTearDown(container.dispose);
    final store = container.read(dailyMetricRepositoryProvider);
    for (final (day, status) in [
      (4, LoggingStatus.logged),
      (5, LoggingStatus.partial),
      (6, LoggingStatus.logged),
      (7, LoggingStatus.logged),
      (8, LoggingStatus.logged),
    ]) {
      await store.upsert(
        DateTime(2026, 12, day),
        loggingStatus: status,
        caloriesEaten: 1800 + day,
      );
    }
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const SteadyApp()),
    );
    await tester.runAsync(() => sink.status);
    await tester.pumpAndSettle();
    return container;
  }

  Finder inStory(Finder finder) =>
      find.descendant(of: find.byKey(const Key('storyCard')), matching: finder);

  Future<void> openStory(WidgetTester tester) async {
    await tester.ensureVisible(find.byKey(const Key('cairnWeekShareButton')));
    await tester.tap(find.byKey(const Key('cairnWeekShareButton')));
    await tester.pumpAndSettle();
  }

  Future<void> toggle(WidgetTester tester, String key) async {
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
  }

  /// Taps Share and waits for the share seam: the PNG render is real engine
  /// work, outside the test's fake-async zone.
  Future<void> share(WidgetTester tester) async {
    await tester.runAsync(() async {
      await tester.tap(find.byKey(const Key('storyShareButton')));
      final deadline = DateTime.now().add(const Duration(seconds: 10));
      while (shared.isEmpty && DateTime.now().isBefore(deadline)) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
    });
    await tester.pumpAndSettle();
  }

  Switch switchOf(WidgetTester tester, String key) =>
      tester.widget(find.byKey(Key(key)));

  testWidgets("Today's week card opens the Story share card, and the tap is "
      'recorded', (tester) async {
    await pumpApp(tester, healthKit: health());
    await openStory(tester);

    expect(find.byType(StoryShareDialog), findsOneWidget);
    expect(postHog.sent('button_tapped'), [
      {'button': 'shareStory'},
    ]);
  });

  testWidgets('"Share last week" opens last week, and says so', (tester) async {
    final last = WeekPromise(
      weekStart: DateTime(2026, 11, 27),
      text: 'Walk after dinner',
    );
    await pumpApp(tester, healthKit: health(), promises: [last]);
    await tester.ensureVisible(find.byKey(const Key('promiseShareLastWeek')));
    await tester.tap(find.byKey(const Key('promiseShareLastWeek')));
    await tester.pumpAndSettle();

    expect(inStory(find.textContaining('Walk after dinner')), findsOneWidget);
    expect(postHog.sent('button_tapped'), [
      {'button': 'shareLastWeek'},
    ]);
  });

  const switches = [
    'storyEatenSwitch',
    'storyHealthSwitch',
    'storyWeightSwitch',
  ];

  testWidgets('every number starts on', (tester) async {
    await pumpApp(tester, healthKit: health());
    await openStory(tester);

    for (final key in switches) {
      expect(switchOf(tester, key).value, isTrue, reason: key);
    }
    expect(inStory(find.byType(MetricTile)), findsNWidgets(3));
    expect(inStory(find.byType(WeeklyWeightCard)), findsOneWidget);
  });

  testWidgets('all switched off: just the check-ins, and recorded so', (
    tester,
  ) async {
    await pumpApp(tester, healthKit: health());
    await openStory(tester);
    for (final key in switches) {
      await toggle(tester, key);
    }

    expect(inStory(find.text('4 of 5 days went well')), findsOneWidget);
    expect(inStory(find.byType(MetricTile)), findsNothing);
    expect(inStory(find.byType(WeeklyWeightCard)), findsNothing);
    final cairn = tester.widget<CairnWeek>(
      inStory(find.byKey(const Key('checkInCairn'))),
    );
    expect(cairn.days.every((d) => d.caloriesEaten == null), isTrue);

    await share(tester);
    expect(postHog.sent('story_shared').single, {
      'outcome': 'shared',
      'app': 'messages',
      'eaten': false,
      'health': false,
      'weight': false,
      'promise': false,
      'dance': 'none',
      'week': 'this',
    });
  });

  group('with a weekly promise', () {
    final thisWeek = WeekPromise(
      weekStart: DateTime(2026, 12, 4),
      text: 'Walk after dinner',
    );

    testWidgets('the card says kept, and Partly is not kept', (tester) async {
      await pumpApp(tester, promises: [thisWeek]);
      await openStory(tester);

      expect(inStory(find.text('4 of 5 days kept')), findsOneWidget);
      expect(inStory(find.text('Not today')), findsOneWidget);
      expect(inStory(find.textContaining('ogged')), findsNothing);
    });

    testWidgets('the promise itself is on the picture from the start', (
      tester,
    ) async {
      await pumpApp(tester, promises: [thisWeek]);
      await openStory(tester);

      expect(switchOf(tester, 'storyPromiseSwitch').value, isTrue);
      expect(inStory(find.text('Walk after dinner')), findsOneWidget);

      await tester.ensureVisible(find.byKey(const Key('storyShareButton')));
      await share(tester);
      expect(_pngSize(shared.single.png).$2, greaterThan(0));
      final event = postHog.sent('story_shared').single;
      expect(event['promise'], isTrue);
      expect('$event', isNot(contains('Walk')));
    });

    testWidgets('switched off, the promise is left off the picture', (
      tester,
    ) async {
      await pumpApp(tester, promises: [thisWeek]);
      await openStory(tester);

      await tester.ensureVisible(find.byKey(const Key('storyPromiseSwitch')));
      await toggle(tester, 'storyPromiseSwitch');
      expect(inStory(find.text('Walk after dinner')), findsNothing);

      await tester.ensureVisible(find.byKey(const Key('storyShareButton')));
      await share(tester);
      expect(postHog.sent('story_shared').single['promise'], isFalse);
    });

    testWidgets('no promise, no switch', (tester) async {
      await pumpApp(tester, promises: const []);
      await openStory(tester);

      expect(find.byKey(const Key('storyPromiseSwitch')), findsNothing);
    });

    testWidgets("Today shares last week's, named as that week", (tester) async {
      await pumpApp(
        tester,
        promises: [
          WeekPromise(weekStart: DateTime(2026, 11, 27), text: 'Water first'),
        ],
      );
      final button = find.byKey(const Key('promiseShareLastWeek'));
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();

      expect(
        inStory(find.textContaining('WEEK OF FRI, NOV 27')),
        findsOneWidget,
      );
      expect(inStory(find.textContaining('THIS WEEK')), findsNothing);
    });
  });

  testWidgets('as it opens: tiles and the weight change from the real '
      'weigh-ins, shared as a 1080x1920 PNG, then recorded', (tester) async {
    // Not the test default of 3.0, so a render at the device's ratio would
    // come out the wrong size.
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetDevicePixelRatio);
    await pumpApp(tester, healthKit: health());
    await openStory(tester);

    expect(inStory(find.byType(MetricTile)), findsNWidgets(3));
    // 100 kg a week ago, 99 kg today.
    expect(inStory(find.text('−1.0%')), findsOneWidget);
    expect(inStory(find.textContaining('kg')), findsNothing);

    await share(tester);

    final call = shared.single;
    expect(call.fileName, 'steady-story-2026-12-08.png');
    expect(call.png.sublist(0, 8), [137, 80, 78, 71, 13, 10, 26, 10]);
    expect(_pngSize(call.png), (1080, 1920));
    expect(call.origin, isNotNull);
    expect(find.byType(StoryShareDialog), findsNothing);
    expect(postHog.sent('story_shared').single, {
      'outcome': 'shared',
      'app': 'messages',
      'eaten': true,
      'health': true,
      'weight': true,
      'promise': false,
      'dance': 'none',
      'week': 'this',
    });
  });

  testWidgets('to Instagram: recorded as instagram, never the app id', (
    tester,
  ) async {
    sheetAnswer = const ShareOutcome(
      ShareStatus.shared,
      app: 'com.burbn.instagram.shareextension',
    );
    await pumpApp(tester, healthKit: health());
    await openStory(tester);
    await share(tester);

    expect(postHog.sent('story_shared').single, {
      'outcome': 'shared',
      'app': 'instagram',
      'eaten': true,
      'health': true,
      'weight': true,
      'promise': false,
      'dance': 'none',
      'week': 'this',
    });
    expect(postHog.captured.toString(), isNot(contains('burbn')));
  });

  testWidgets('the share sheet closed without picking anything: recorded as '
      'cancelled, and the dialog stays to try again', (tester) async {
    sheetAnswer = const ShareOutcome(ShareStatus.dismissed);
    await pumpApp(tester, healthKit: health());
    await openStory(tester);
    await share(tester);

    expect(postHog.sent('story_shared').single, {
      'outcome': 'cancelled',
      'eaten': true,
      'health': true,
      'weight': true,
      'promise': false,
      'dance': 'none',
      'week': 'this',
    });
    expect(find.byType(StoryShareDialog), findsOneWidget);
    expect(
      tester
          .widget<PrimaryButton>(find.byKey(const Key('storyShareButton')))
          .onPressed,
      isNotNull,
    );
  });

  testWidgets('no weigh-in from a week ago: the weight switch is off and '
      'says why', (tester) async {
    await pumpApp(tester, healthKit: health(weighedWeekAgo: false));
    await openStory(tester);

    expect(switchOf(tester, 'storyWeightSwitch').onChanged, isNull);
    expect(switchOf(tester, 'storyWeightSwitch').value, isFalse);
    expect(find.text('Needs a weigh-in from about a week ago'), findsOneWidget);
    expect(inStory(find.byType(WeeklyWeightCard)), findsNothing);

    // On by default, but with nothing to show it isn't recorded as shown.
    await share(tester);
    expect(postHog.sent('story_shared').single, {
      'outcome': 'shared',
      'app': 'messages',
      'eaten': true,
      'health': true,
      'weight': false,
      'promise': false,
      'dance': 'none',
      'week': 'this',
    });
  });

  testWidgets('without Apple Health (the Mac): only calories eaten to '
      'choose', (tester) async {
    await pumpApp(tester);
    await openStory(tester);

    expect(find.byKey(const Key('storyEatenSwitch')), findsOneWidget);
    expect(find.byKey(const Key('storyHealthSwitch')), findsNothing);
    expect(find.byKey(const Key('storyWeightSwitch')), findsNothing);
  });

  test('storyShareApp names the kind of app, from a fixed list', () {
    expect(storyShareApp('com.burbn.instagram.shareextension'), 'instagram');
    expect(storyShareApp('com.apple.UIKit.activity.Message'), 'messages');
    expect(
      storyShareApp('com.apple.UIKit.activity.SaveToCameraRoll'),
      'photos',
    );
    expect(storyShareApp('com.example.notes.share'), 'other');
    expect(storyShareApp(null), 'other');
  });

  test('the file name carries the day', () {
    expect(
      storyCardFileName(DateTime(2026, 1, 5)),
      'steady-story-2026-01-05.png',
    );
  });
}
