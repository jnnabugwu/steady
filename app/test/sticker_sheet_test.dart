import 'package:checkin_presentation/checkin_presentation.dart';
import 'package:daily_metrics_domain/daily_metrics_domain.dart';
import 'package:failures/failures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:steady/main.dart';
import 'package:steady/providers.dart';
import 'package:steady/sticker_art.dart';
import 'package:steady/sticker_pasteboard.dart';
import 'package:steady/sticker_sheet.dart';
import 'package:steady/stickers.dart';
import 'package:steady/usage_sharing.dart';

import 'helpers/fake_post_hog.dart';

class _FakePasteboard implements StickerPasteboard {
  final copied = <Uint8List>[];
  Failure? failure;

  @override
  ResultFuture<Unit> copyPng(Uint8List png) async {
    if (failure case final f?) return Err(f);
    copied.add(png);
    return const Ok(unit);
  }
}

/// The PNG's width, height and colour type (6 is RGBA: it has an alpha
/// channel, so a see-through background is possible).
(int, int, int) _png(Uint8List png) {
  final header = ByteData.sublistView(png);
  return (header.getUint32(16), header.getUint32(20), png[25]);
}

StickerWeek _week({
  List<LoggingStatus?>? checkIns,
  int workouts = 0,
  int? steps,
  List<StickerPlanRow> plan = const [],
  StickerWorkout? latest,
}) => StickerWeek(
  start: DateTime(2026, 12, 4),
  checkIns: checkIns ?? List.filled(7, null),
  workouts: workouts,
  steps: steps,
  plan: plan,
  latestWorkout: latest,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  group('what a sticker has to show', () {
    test('an empty week leaves out every sticker that reads the week', () {
      expect(availableStickers(_week()), [
        StickerKind.justHim,
        StickerKind.dateStamp,
        StickerKind.tuckedIn,
      ]);
    });

    test('a week with everything has all but the typed one, until typed', () {
      final week = _week(
        checkIns: [LoggingStatus.logged, ...List.filled(6, null)],
        workouts: 4,
        steps: 40000,
        plan: [StickerPlanRow(name: 'Lift', done: List.filled(7, false))],
        latest: const StickerWorkout(name: 'Tennis', seconds: 4020),
      );
      expect(availableStickers(week), hasLength(8));
      expect(availableStickers(week), isNot(contains(StickerKind.heSays)));
      expect(
        availableStickers(week, line: '  '),
        isNot(contains(StickerKind.heSays)),
      );
      expect(availableStickers(week, line: 'Rest day'), hasLength(9));
    });

    test('skipped days are not stones, and never "missed"', () {
      final week = _week(checkIns: List.filled(7, LoggingStatus.skipped));
      expect(week.checkInCount, 0);
      expect(stickerHasContent(StickerKind.weekStones, week), isFalse);
    });

    test('three in a row needs one of its three', () {
      expect(stickerHasContent(StickerKind.threeInARow, _week()), isFalse);
      expect(
        stickerHasContent(StickerKind.threeInARow, _week(steps: 900)),
        isTrue,
      );
    });
  });

  group('words and numbers', () {
    test('the typed line is trimmed and cut at 28 characters', () {
      expect(stickerLine('  hi  '), 'hi');
      expect(stickerLine('a' * 40), 'a' * 28);
      expect(stickerLine('🐢' * 30).runes, hasLength(28));
    });

    test('a workout reads as hours and minutes, never as nothing', () {
      expect(stickerDuration(4020), '1h 7m');
      expect(stickerDuration(2700), '45m');
      expect(stickerDuration(7200), '2h');
      expect(stickerDuration(10), '1m');
    });

    test('dates across a month', () {
      expect(
        stickerDateRange(DateTime(2026, 12, 4), DateTime(2026, 12, 10)),
        'Dec 4–10',
      );
      expect(
        stickerDateRange(DateTime(2026, 11, 27), DateTime(2026, 12, 3)),
        'Nov 27–Dec 3',
      );
    });

    test('workouts and steps', () {
      expect(stickerWorkoutsLine(1), '1 workout this week');
      expect(stickerWorkoutsLine(4), '4 workouts this week');
      expect(stickerThousands(12480), '12,480');
      expect(stickerThousands(980), '980');
    });
  });

  test('the week is built from live steps, else the stored ones', () {
    final start = DateTime(2026, 12, 4);
    final days = [
      for (var i = 0; i < 7; i++)
        (
          date: DateTime(2026, 12, 4 + i),
          status: i == 0 ? LoggingStatus.logged : null,
          steps: i == 1 ? 2000 : null,
        ),
    ];
    final week = buildStickerWeek(
      start: start,
      days: days,
      liveSteps: {DateTime(2026, 12, 4): 5000, DateTime(2026, 12, 5): 9999},
    );
    // Live wins on the 5th; the 4th has only a live value.
    expect(week.steps, 14999);
    expect(week.checkInCount, 1);
    expect(
      buildStickerWeek(
        start: start,
        days: days
            .map((d) => (date: d.date, status: d.status, steps: null))
            .toList(),
      ).steps,
      isNull,
    );
  });

  group('the pasteboard channel', () {
    const channel = MethodChannel('steady/sticker');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    tearDown(() => messenger.setMockMethodCallHandler(channel, null));

    test('sends the PNG to copyPng', () async {
      MethodCall? call;
      messenger.setMockMethodCallHandler(channel, (c) async {
        call = c;
        return true;
      });
      final result = await MethodChannelStickerPasteboard().copyPng(
        Uint8List.fromList([1, 2, 3]),
      );
      expect(result, isA<Ok<Unit>>());
      expect(call?.method, 'copyPng');
      expect((call?.arguments as Map)['png'], [1, 2, 3]);
    });

    test('a refusal is a Failure, not an exception', () async {
      messenger.setMockMethodCallHandler(channel, (c) async {
        throw PlatformException(code: 'copy_failed');
      });
      final result = await MethodChannelStickerPasteboard().copyPng(
        Uint8List(0),
      );
      expect(result, isA<Err<Unit>>());
    });
  });

  group('the sticker sheet', () {
    final now = DateTime(2026, 12, 8, 21);
    late FakePostHogClient postHog;
    late _FakePasteboard pasteboard;
    late List<({Uint8List png, String fileName})> shared;

    setUp(() {
      postHog = FakePostHogClient();
      pasteboard = _FakePasteboard();
      shared = [];
    });

    Future<void> openToday(WidgetTester tester) async {
      final ratio = tester.view.devicePixelRatio;
      tester.view.physicalSize = const Size(390, 844) * ratio;
      addTearDown(tester.view.resetPhysicalSize);
      final sink = sharingPostHog(postHog);
      final container = ProviderContainer(
        overrides: [
          ...appProviderOverrides,
          checkInClockProvider.overrideWithValue(() => now),
          postHogAnalyticsProvider.overrideWithValue(sink),
          stickerPasteboardProvider.overrideWithValue(pasteboard),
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
      for (final day in [4, 5, 6]) {
        await store.upsert(
          DateTime(2026, 12, day),
          loggingStatus: LoggingStatus.logged,
        );
      }
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const SteadyApp(),
        ),
      );
      await tester.runAsync(() => sink.status);
      await tester.pumpAndSettle();
    }

    Future<void> openSheet(WidgetTester tester, {bool tab = true}) async {
      await openToday(tester);
      await tester.ensureVisible(find.byKey(const Key('cairnWeekShareButton')));
      await tester.tap(find.byKey(const Key('cairnWeekShareButton')));
      await tester.pumpAndSettle();
      if (tab) {
        await tester.tap(find.byKey(const Key('storyTab_stickers')));
        await tester.pumpAndSettle();
      }
    }

    Future<void> tapAndWait(
      WidgetTester tester,
      String key,
      bool Function() done, {
      int settle = 0,
    }) async {
      await tester.ensureVisible(find.byKey(Key(key)));
      await tester.runAsync(() async {
        await tester.tap(find.byKey(Key(key)));
        final deadline = DateTime.now().add(const Duration(seconds: 10));
        while (!done() && DateTime.now().isBefore(deadline)) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
        await Future<void>.delayed(Duration(milliseconds: settle));
      });
      await tester.pumpAndSettle();
    }

    testWidgets('Share your week has Card and Stickers tabs, 44 px tall; Card '
        'is the card', (tester) async {
      await openSheet(tester, tab: false);
      expect(find.byKey(const Key('storyShareButton')), findsOneWidget);
      expect(find.byType(StickerPicker), findsNothing);
      expect(tester.getSize(find.byKey(const Key('storyTab_card'))).height, 44);
      expect(postHog.sent('button_tapped').last, {'button': 'shareStory'});

      await tester.tap(find.byKey(const Key('storyTab_stickers')));
      await tester.pumpAndSettle();
      expect(find.byType(StickerPicker), findsOneWidget);
      expect(find.byKey(const Key('storyShareButton')), findsNothing);
      expect(postHog.sent('button_tapped').last, {
        'button': 'shareStickersTab',
      });

      await tester.tap(find.byKey(const Key('storyTab_card')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('storyShareButton')), findsOneWidget);
    });

    testWidgets('tap the preview copies, hold it shares', (tester) async {
      await openSheet(tester);
      await tester.ensureVisible(find.byKey(const Key('stickerTapTarget')));
      await tester.runAsync(() async {
        await tester.tap(find.byKey(const Key('stickerTapTarget')));
        final deadline = DateTime.now().add(const Duration(seconds: 10));
        while (pasteboard.copied.isEmpty && DateTime.now().isBefore(deadline)) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
      });
      await tester.pumpAndSettle();
      expect(pasteboard.copied, hasLength(1));
      expect(find.text('Copied, paste it on your story'), findsOneWidget);

      // The hold's timer runs on the test clock, outside runAsync.
      await tester.longPress(find.byKey(const Key('stickerTapTarget')));
      await tester.runAsync(() async {
        final deadline = DateTime.now().add(const Duration(seconds: 10));
        while (shared.isEmpty && DateTime.now().isBefore(deadline)) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
      });
      await tester.pumpAndSettle();
      expect(shared, hasLength(1));
    });

    group('Share a stone, on Today', () {
      testWidgets('shows after any answer and opens on Week stones', (
        tester,
      ) async {
        await openToday(tester);
        // Today has a check-in for the 4th–6th but none for the 8th.
        expect(find.byKey(const Key('checkInShareStone')), findsNothing);
        await tester.tap(find.byKey(const Key('checkInButton_skipped')));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byKey(const Key('checkInShareStone')));
        await tester.tap(find.byKey(const Key('checkInShareStone')));
        await tester.pumpAndSettle();

        expect(find.byType(StickerSheet), findsOneWidget);
        expect(postHog.sent('button_tapped').last, {'button': 'shareStone'});
        // Skipped isn't a stone, but 3 earlier days are: Week stones first.
        final art = tester.widget<StickerArt>(
          find.byKey(const Key('stickerArt')),
        );
        expect(art.kind, StickerKind.weekStones);
      });
    });

    testWidgets('opens from the Story card, with only what has something '
        'to show', (tester) async {
      await openSheet(tester);

      expect(find.byType(StickerPicker), findsOneWidget);
      expect(find.byKey(const Key('sticker_justHim')), findsOneWidget);
      expect(find.byKey(const Key('sticker_weekStones')), findsOneWidget);
      expect(find.byKey(const Key('sticker_heSays')), findsOneWidget);
      // No workouts, no plan, no steps.
      expect(find.byKey(const Key('sticker_bigAndLoud')), findsNothing);
      expect(find.byKey(const Key('sticker_workoutGrid')), findsNothing);
      expect(find.byKey(const Key('sticker_oneWorkout')), findsNothing);
    });

    testWidgets('Copy puts a see-through 900 px PNG on the pasteboard and '
        'records which sticker', (tester) async {
      await openSheet(tester);
      await tapAndWait(
        tester,
        'stickerCopyButton',
        () => pasteboard.copied.isNotEmpty,
      );

      final (width, _, colorType) = _png(pasteboard.copied.single);
      expect(width, 900);
      expect(colorType, 6);
      expect(find.textContaining('Copied'), findsOneWidget);
      expect(postHog.sent('sticker_copied').single, {
        'sticker': 'justHim',
        'way': 'copy',
      });
    });

    testWidgets('a failed copy says so and records nothing', (tester) async {
      pasteboard.failure = const UnknownFailure('nope');
      await openSheet(tester);
      await tapAndWait(tester, 'stickerCopyButton', () => true, settle: 300);

      expect(find.textContaining("Couldn't do that"), findsOneWidget);
      expect(postHog.sent('sticker_copied'), isEmpty);
    });

    testWidgets('Share hands the PNG to the share sheet', (tester) async {
      await openSheet(tester);
      await tester.tap(find.byKey(const Key('sticker_weekStones')));
      await tester.pumpAndSettle();
      await tapAndWait(tester, 'stickerShareButton', () => shared.isNotEmpty);

      expect(shared.single.fileName, 'steady-sticker-weekStones.png');
      expect(_png(shared.single.png).$3, 6);
      expect(postHog.sent('sticker_copied').single, {
        'sticker': 'weekStones',
        'way': 'share',
      });
    });

    testWidgets('He says it: nothing to copy until a line is typed', (
      tester,
    ) async {
      await openSheet(tester);
      await tester.tap(find.byKey(const Key('sticker_heSays')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('stickerLine')), findsOneWidget);
      expect(find.byKey(const Key('stickerArt')), findsNothing);
      final copy = tester.widget<PrimaryButton>(
        find.byKey(const Key('stickerCopyButton')),
      );
      expect(copy.onPressed, isNull);

      await tester.enterText(find.byKey(const Key('stickerLine')), 'a' * 40);
      await tester.pumpAndSettle();
      final field = tester.widget<TextField>(
        find.byKey(const Key('stickerLine')),
      );
      expect(field.controller?.text, hasLength(28));
      expect(find.byKey(const Key('stickerArt')), findsOneWidget);
    });
  });
}
