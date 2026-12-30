import 'package:checkin_presentation/checkin_presentation.dart';
import 'package:failures/failures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_sync_data/health_sync_data.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:steady/main.dart';
import 'package:steady/providers.dart';
import 'package:steady/story_share.dart';
import 'package:steady/story_video.dart';
import 'package:steady/usage_sharing.dart';
import 'package:ui_kit/ui_kit.dart';

import 'helpers/fake_post_hog.dart';

class _Encoder implements StoryVideoEncoder {
  final calls = <String>[];
  final frames = <int>[];
  Failure? failOnFrame;

  @override
  ResultFuture<String> begin({
    required int width,
    required int height,
    required int fps,
  }) async {
    calls.add('begin $width x $height @ $fps');
    return const Ok('/tmp/steady-story-test.mp4');
  }

  @override
  ResultFuture<Unit> addFrame(Uint8List rgba) async {
    if (failOnFrame case final f? when frames.length == 2) return Err(f);
    frames.add(rgba.length);
    return const Ok(unit);
  }

  @override
  ResultFuture<String> finish() async {
    calls.add('finish');
    return const Ok('/tmp/steady-story-test.mp4');
  }

  @override
  Future<void> delete(String path) async => calls.add('delete $path');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final now = DateTime(2026, 12, 8, 21);
  final today = DateTime(2026, 12, 8);

  late FakePostHogClient postHog;
  late _Encoder encoder;
  late List<({String path, String fileName})> sharedVideos;

  setUp(() {
    postHog = FakePostHogClient();
    encoder = _Encoder();
    sharedVideos = [];
  });

  /// The dancing tortoise on the card. Today's own Charles is behind the
  /// dialog, asleep at this hour (#518).
  final cardTortoise = find.descendant(
    of: find.byType(StoryCard),
    matching: find.byType(PosedTortoise),
  );

  /// The shimmy loops while the dialog is open, so nothing ever settles.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> openStory(
    WidgetTester tester, {
    bool withWeight = false,
    bool encoderBound = true,
    bool reduceMotion = false,
  }) async {
    final ratio = tester.view.devicePixelRatio;
    tester.view.physicalSize = const Size(390, 844) * ratio;
    addTearDown(tester.view.resetPhysicalSize);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        FakeAccessibilityFeatures(disableAnimations: reduceMotion);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final sink = sharingPostHog(postHog);
    final container = ProviderContainer(
      overrides: [
        ...appProviderOverrides,
        checkInClockProvider.overrideWithValue(() => now),
        healthKitRepositoryProvider.overrideWithValue(
          InMemoryHealthKitRepository(
            status: HealthAuthorizationStatus.requested,
            days: [
              if (withWeight)
                HealthDayTotals(date: DateTime(2026, 12), weightKg: 100),
              HealthDayTotals(
                date: today,
                steps: 11125,
                weightKg: withWeight ? 99 : null,
              ),
            ],
          ),
        ),
        postHogAnalyticsProvider.overrideWithValue(sink),
        if (encoderBound) storyVideoEncoderProvider.overrideWithValue(encoder),
        storyVideoFramesProvider.overrideWithValue(4),
        storyVideoSharerProvider.overrideWithValue(({
          required path,
          required fileName,
          origin,
        }) async {
          sharedVideos.add((path: path, fileName: fileName));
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
    for (final d in [4, 5, 6]) {
      await store.upsert(
        DateTime(2026, 12, d),
        loggingStatus: LoggingStatus.logged,
      );
    }
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const SteadyApp()),
    );
    await tester.runAsync(() => sink.status);
    await settle(tester);
    await tester.ensureVisible(find.byKey(const Key('cairnWeekShareButton')));
    await tester.tap(find.byKey(const Key('cairnWeekShareButton')));
    await settle(tester);
  }

  /// Frames only run when the test pumps them, so pump while the render and
  /// share wait.
  Future<void> waitFor(WidgetTester tester, bool Function() done) async {
    for (var i = 0; i < 400 && !done(); i++) {
      await tester.pump(const Duration(milliseconds: 16));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 15)),
      );
    }
  }

  Future<void> share(WidgetTester tester) async {
    await tester.ensureVisible(find.byKey(const Key('storyShareButton')));
    await tester.tap(find.byKey(const Key('storyShareButton')));
    await waitFor(tester, () => sharedVideos.isNotEmpty);
    await tester.pump(const Duration(milliseconds: 100));
  }

  Future<void> tap(WidgetTester tester, String key) async {
    await tester.ensureVisible(find.byKey(Key(key)));
    await tester.pump();
    await tester.tap(find.byKey(Key(key)));
    await tester.pump();
  }

  testWidgets('the Card offers Still and the three dances, Shimmy first '
      'picked', (tester) async {
    await openStory(tester);
    for (final key in ['none', 'twoStep', 'hop', 'shimmy']) {
      expect(find.byKey(Key('storyDance_$key')), findsOneWidget);
      expect(
        tester.getSize(find.byKey(Key('storyDance_$key'))).height,
        greaterThanOrEqualTo(44),
      );
    }
    expect(find.byKey(const Key('storyTab_stickers')), findsNothing);
    expect(cardTortoise, findsOneWidget);
    await tap(tester, 'storyDance_none');
    await settle(tester);
    expect(cardTortoise, findsNothing);
    await tap(tester, 'storyDance_hop');
    await settle(tester);
    expect(cardTortoise, findsOneWidget);
  });

  testWidgets('with Reduce Motion on there is no picker and the card is '
      'still', (tester) async {
    await openStory(tester, reduceMotion: true);
    expect(find.byKey(const Key('storyDance_hop')), findsNothing);
    expect(cardTortoise, findsNothing);
  });

  testWidgets('without a video encoder (the Mac) there is no picker', (
    tester,
  ) async {
    await openStory(tester, encoderBound: false);
    expect(find.byKey(const Key('storyDance_hop')), findsNothing);
    expect(cardTortoise, findsNothing);
  });

  testWidgets('the dance plays with the weight change on the card too', (
    tester,
  ) async {
    await openStory(tester, withWeight: true);
    expect(find.byKey(const Key('storyWeightSwitch')), findsOneWidget);
    expect(find.byKey(const Key('storyDance_hop')), findsOneWidget);
    expect(cardTortoise, findsOneWidget);
  });

  testWidgets('sharing a dance renders every frame at 1080x1920, shares the '
      'MP4, deletes it and records the dance', (tester) async {
    await openStory(tester);
    // The card being rendered carries the dancing tortoise.
    expect(cardTortoise, findsOneWidget);
    await share(tester);

    expect(encoder.calls.first, 'begin 1080 x 1920 @ 24');
    expect(encoder.frames, hasLength(4));
    expect(encoder.frames.every((n) => n == 1080 * 1920 * 4), isTrue);
    expect(encoder.calls, contains('finish'));
    expect(sharedVideos.single.fileName, 'steady-story-2026-12-08.mp4');
    expect(encoder.calls.last, 'delete /tmp/steady-story-test.mp4');
    expect(postHog.sent('story_shared').single, {
      'outcome': 'shared',
      'app': 'messages',
      'eaten': false,
      'health': true,
      'weight': false,
      'promise': false,
      'dance': 'shimmy',
      'week': 'this',
    });
  });

  testWidgets('a frame that fails deletes the half-made clip and says so', (
    tester,
  ) async {
    encoder.failOnFrame = const UnknownFailure('encoder said no');
    await openStory(tester);
    await tester.ensureVisible(find.byKey(const Key('storyShareButton')));
    await tester.tap(find.byKey(const Key('storyShareButton')));
    await waitFor(
      tester,
      () => encoder.calls.any((c) => c.startsWith('delete')),
    );
    await tester.pump(const Duration(milliseconds: 100));

    expect(sharedVideos, isEmpty);
    expect(find.textContaining("Couldn't share"), findsOneWidget);
    expect(postHog.sent('story_shared'), isEmpty);
  });

  test('the dance label is none for a still card', () {
    expect(storyDanceLabel(null), 'none');
    expect(storyDanceLabel(TortoiseDance.twoStep), 'twoStep');
  });

  group('the encoder channel', () {
    const channel = MethodChannel('steady/story_video');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    tearDown(() => messenger.setMockMethodCallHandler(channel, null));

    test('begin, addFrame, finish and delete go over the channel', () async {
      final calls = <MethodCall>[];
      messenger.setMockMethodCallHandler(channel, (c) async {
        calls.add(c);
        return switch (c.method) {
          'begin' || 'finish' => '/tmp/x.mp4',
          _ => true,
        };
      });
      final encoder = MethodChannelStoryVideoEncoder();
      expect(
        await encoder.begin(width: 2, height: 2, fps: 24),
        isA<Ok<String>>(),
      );
      expect(await encoder.addFrame(Uint8List(16)), isA<Ok<Unit>>());
      expect(await encoder.finish(), isA<Ok<String>>());
      await encoder.delete('/tmp/x.mp4');
      expect(calls.map((c) => c.method), [
        'begin',
        'addFrame',
        'finish',
        'delete',
      ]);
      expect((calls.first.arguments as Map)['fps'], 24);
    });

    test('a refusal is a Failure', () async {
      messenger.setMockMethodCallHandler(channel, (c) async {
        throw PlatformException(code: 'video_failed');
      });
      expect(
        await MethodChannelStoryVideoEncoder().finish(),
        isA<Err<String>>(),
      );
    });
  });
}
