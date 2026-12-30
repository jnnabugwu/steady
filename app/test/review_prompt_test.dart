import 'dart:async';
import 'dart:io';

import 'package:analytics/analytics.dart';
import 'package:analytics/testing.dart';
import 'package:announcements_domain/announcements_domain.dart';
import 'package:announcements_domain/testing.dart';
import 'package:announcements_presentation/announcements_presentation.dart';
import 'package:checkin_domain/checkin_domain.dart';
import 'package:checkin_presentation/checkin_presentation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:steady/app_router.dart';
import 'package:steady/main.dart';
import 'package:steady/providers.dart';
import 'package:steady/review_prompt.dart';
import 'package:subscription_presentation/subscription_presentation.dart';

class _Requester implements ReviewRequester {
  int asks = 0;

  @override
  Future<void> requestReview() async => asks++;
}

/// Apple's review prompt after a few stones, and Settings → Rate Steady, in
/// the real app with the prompt itself stood in for.
void main() {
  // A Saturday, so the stones before it cross into last week.
  final now = DateTime(2026, 12, 26, 20);
  late _Requester requester;
  late InMemoryReviewAskedStore store;
  late RecordingAnalytics analytics;

  setUp(() {
    requester = _Requester();
    store = InMemoryReviewAskedStore();
    analytics = RecordingAnalytics();
  });

  /// The app at [path], after a day answered with each of [before], every
  /// other day.
  Future<ProviderContainer> pumpApp(
    WidgetTester tester, {
    List<CheckInStatus> before = const [],
    bool testBuild = false,
    bool opens = true,
    List<Uri>? opened,
    String path = '/',
    List<Announcement> announcements = const [],
  }) async {
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.defaultRouteNameTestValue = path;
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    final container = ProviderContainer(
      overrides: [
        ...appProviderOverridesFor(isIOS: false),
        checkInClockProvider.overrideWithValue(() => now),
        reviewRequesterProvider.overrideWithValue(requester),
        reviewAskedStoreProvider.overrideWithValue(store),
        testBuildProvider.overrideWith((ref) async => testBuild),
        announcementCandidatesProvider.overrideWith(
          (ref) async => announcements,
        ),
        announcementRepositoryProvider.overrideWithValue(
          InMemoryAnnouncementRepository(),
        ),
        appLinkOpenerProvider.overrideWithValue((uri) async {
          opened?.add(uri);
          return opens;
        }),
      ],
    );
    addTearDown(container.dispose);
    final checkIns = container.read(checkInRepositoryProvider);
    for (final (i, status) in before.indexed) {
      await checkIns.logCheckIn(DateTime(2026, 12, 24 - 2 * i), status);
    }
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: ProviderScope(
          overrides: [analyticsProvider.overrideWithValue(analytics)],
          child: const SteadyApp(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return container;
  }

  /// Answers tonight, and stops right after it's saved.
  Future<void> answer(WidgetTester tester, CheckInStatus status) async {
    final button = find.byKey(Key('checkInButton_${status.name}'));
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pump(const Duration(milliseconds: 500));
  }

  const two = [CheckInStatus.logged, CheckInStatus.partial];

  test('due at 3 stones, once more 27 later, then never', () {
    bool due(int stones, List<int> askedAt) =>
        isReviewDue(stones: stones, askedAt: askedAt);
    expect(due(2, []), isFalse);
    expect(due(3, []), isTrue);
    expect(due(45, []), isTrue);
    expect(due(29, [3]), isFalse);
    expect(due(30, [3]), isTrue);
    // First asked late, so the second isn't the next night.
    expect(due(46, [45]), isFalse);
    expect(due(72, [45]), isTrue);
    expect(due(500, [3, 30]), isFalse);
  });

  testWidgets('the third stone, with gaps and across weeks: asked once it '
      'has landed, and only once', (tester) async {
    final container = await pumpApp(tester, before: two);
    await answer(tester, CheckInStatus.partial);
    expect(requester.asks, 0);
    await tester.pump(TodayCheckIn.reaction);
    await tester.pumpAndSettle();
    expect(requester.asks, 1);
    expect(store.askedAt, [3]);

    // Changed to another good answer: it's looked at again, and not asked.
    unawaited(
      container
          .read(reviewPromptProvider.notifier)
          .stoneSaved(takes: Duration.zero, todayIsOnTop: () => true),
    );
    await tester.pumpAndSettle();
    expect(requester.asks, 1);
  });

  Future<void> land(WidgetTester tester) async {
    await tester.pump(TodayCheckIn.reaction);
    await tester.pumpAndSettle();
  }

  testWidgets('not at the second stone', (tester) async {
    await pumpApp(tester, before: const [CheckInStatus.logged]);
    await answer(tester, CheckInStatus.logged);
    await land(tester);
    expect(requester.asks, 0);
    expect(store.askedAt, isEmpty);
  });

  testWidgets('"Not today" is a stone, but never asks', (tester) async {
    await pumpApp(tester, before: two);
    await answer(tester, CheckInStatus.skipped);
    await land(tester);
    expect(requester.asks, 0);
    expect(store.askedAt, isEmpty);
  });

  testWidgets('an earlier "Not today" counts toward the three', (tester) async {
    await pumpApp(
      tester,
      before: const [CheckInStatus.skipped, CheckInStatus.logged],
    );
    await answer(tester, CheckInStatus.logged);
    await land(tester);
    expect(requester.asks, 1);
  });

  testWidgets('not once they went somewhere else, and not used up', (
    tester,
  ) async {
    final container = await pumpApp(tester, before: two);
    await answer(tester, CheckInStatus.logged);
    container.read(routerProvider).go('/week');
    await land(tester);
    expect(requester.asks, 0);
    expect(store.askedAt, isEmpty);
  });

  testWidgets('not over a dialog', (tester) async {
    await pumpApp(tester, before: two);
    await answer(tester, CheckInStatus.logged);
    Navigator.of(
      tester.element(find.byType(TodayCheckIn)),
      rootNavigator: true,
    ).push(
      PageRouteBuilder<void>(
        opaque: false,
        pageBuilder: (_, _, _) => const Text('Over Today'),
      ),
    );
    await land(tester);
    expect(find.text('Over Today'), findsOneWidget);
    expect(requester.asks, 0);
    expect(store.askedAt, isEmpty);
  });

  testWidgets('not while an announcement is on Today', (tester) async {
    await pumpApp(
      tester,
      before: two,
      announcements: const [
        Announcement(id: 'test', title: 'Something new', body: 'Here it is.'),
      ],
    );
    expect(find.text('Something new'), findsOneWidget);
    await answer(tester, CheckInStatus.logged);
    await land(tester);
    expect(requester.asks, 0);
    expect(store.askedAt, isEmpty);
  });

  testWidgets('not on a test build, where the ask would be wasted', (
    tester,
  ) async {
    await pumpApp(tester, before: two, testBuild: true);
    await answer(tester, CheckInStatus.logged);
    await land(tester);
    expect(requester.asks, 0);
    expect(store.askedAt, isEmpty);
  });

  testWidgets("not when it can't be remembered", (tester) async {
    store.saves = false;
    await pumpApp(tester, before: two);
    await answer(tester, CheckInStatus.logged);
    await land(tester);
    expect(requester.asks, 0);
  });

  group('Settings', () {
    final button = find.byKey(const Key('rateSteadyButton'));

    testWidgets("opens the App Store's review page", (tester) async {
      final opened = <Uri>[];
      await pumpApp(tester, path: '/settings', opened: opened);
      await tester.scrollUntilVisible(button, 200);
      expect(tester.getSize(button).height, greaterThanOrEqualTo(44));
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(opened.single.path, '/app/id6826394186');
      expect(opened.single.queryParameters, {'action': 'write-review'});
      expect(
        analytics.events,
        contains(AnalyticsEvent.buttonTapped(AnalyticsButton.rateSteady)),
      );
      expect(find.byKey(const Key('rateSteadyFallback')), findsNothing);
      expect(requester.asks, 0);
    });

    testWidgets("shows the address when it can't open", (tester) async {
      await pumpApp(tester, path: '/settings', opens: false);
      await tester.scrollUntilVisible(button, 200);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.textContaining('$writeReviewUrl'), findsOneWidget);
    });
  });

  group('FileReviewAskedStore', () {
    late Directory dir;
    late File file;
    late FileReviewAskedStore onDisk;

    setUp(() {
      dir = Directory.systemTemp.createTempSync('review_prompt');
      addTearDown(() => dir.deleteSync(recursive: true));
      file = File('${dir.path}/review_prompt.json');
      onDisk = FileReviewAskedStore(() async => file);
    });

    test('nothing yet, then what was written', () async {
      expect(await onDisk.read(), isEmpty);
      expect(await onDisk.write([3, 30]), isTrue);
      expect(await onDisk.read(), [3, 30]);
    });

    test('unreadable is null, which asks nothing', () async {
      file.writeAsStringSync('{');
      expect(await onDisk.read(), isNull);
      file.writeAsStringSync('{"version": 1}');
      expect(await onDisk.read(), isNull);
    });

    test("a write that fails says it didn't", () async {
      final blocked = FileReviewAskedStore(
        () async => File('${file.path}/under/a/file.json'),
      );
      file.writeAsStringSync('');
      expect(await blocked.write([3]), isFalse);
    });
  });

  testWidgets('the channel: one call, and an error is swallowed', (
    tester,
  ) async {
    const channel = MethodChannel('steady/review');
    final calls = <String>[];
    final messenger = tester.binding.defaultBinaryMessenger
      ..setMockMethodCallHandler(channel, (call) async {
        calls.add(call.method);
        throw PlatformException(code: 'nope');
      });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await const MethodChannelReviewRequester().requestReview();
    expect(calls, ['requestReview']);
  });
}
