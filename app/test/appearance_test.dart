import 'dart:io';

import 'package:analytics/analytics.dart' show AnalyticsScreen;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:steady/appearance.dart';
import 'package:steady/appearance_card.dart';
import 'package:steady/main.dart';
import 'package:steady/providers.dart';
import 'package:steady/story_share.dart';
import 'package:steady/today_screen.dart';
import 'package:ui_kit/ui_kit.dart';

/// The app in its light colors (#488), and the change at 6 PM (#489).
void main() {
  Future<void> pumpApp(WidgetTester tester, {Brightness? look}) async {
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...appProviderOverrides,
          if (look != null) appBrightnessProvider.overrideWithValue(look),
        ],
        child: const SteadyApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  SteadyPalette paletteAt(WidgetTester tester, Finder finder) =>
      SteadyPalette.of(tester.element(finder));

  testWidgets('unbound, the app is dark at any hour, so tests are too', (
    tester,
  ) async {
    await pumpApp(tester);
    final today = find.byType(TodayScreen);
    expect(paletteAt(tester, today), SteadyPalette.dark);
    expect(
      Theme.of(tester.element(today)).colorScheme.brightness,
      Brightness.dark,
    );
  });

  testWidgets('in light the screens and the share dialog are light, and the '
      'picture it shares stays dark', (tester) async {
    await pumpApp(tester, look: Brightness.light);
    final today = find.byType(TodayScreen);
    expect(paletteAt(tester, today), SteadyPalette.light);
    expect(
      Theme.of(tester.element(today)).colorScheme.brightness,
      Brightness.light,
    );

    showStoryShareDialog(
      tester.element(today),
      day: DateTime(2026, 12, 22),
    ).ignore();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(
      paletteAt(tester, find.byType(StoryShareDialog)),
      SteadyPalette.light,
    );
    final cairn = find.descendant(
      of: find.byType(StoryCard),
      matching: find.byType(CairnWeek),
    );
    expect(paletteAt(tester, cairn), SteadyPalette.dark);
  });

  const byDay = AppearanceSettings.initial;
  const byIPhone = AppearanceSettings(changesWithDay: false);

  group('the look', () {
    test('is light from 6:00 AM and dark from 6:00 PM, whatever the iPhone '
        'is set to', () {
      for (final iPhone in Brightness.values) {
        Brightness at(int hour, int minute) =>
            byDay.lookAt(DateTime(2026, 12, 23, hour, minute), iPhone: iPhone);
        expect(at(5, 59), Brightness.dark);
        expect(at(6, 0), Brightness.light);
        expect(at(17, 59), Brightness.light);
        expect(at(18, 0), Brightness.dark);
        expect(at(0, 0), Brightness.dark);
      }
    });

    test('is the one picked when the switch is off', () {
      final noon = DateTime(2026, 12, 23, 12);
      expect(byIPhone.lookAt(noon, iPhone: Brightness.dark), Brightness.dark);
      expect(byIPhone.lookAt(noon, iPhone: Brightness.light), Brightness.light);
      const dark = AppearanceSettings(
        changesWithDay: false,
        choice: AppearanceChoice.dark,
      );
      expect(dark.lookAt(noon, iPhone: Brightness.light), Brightness.dark);
    });

    test('changes next at 6 on the clock, across midnight and on the days '
        'the clocks change', () {
      expect(
        nextLookChange(DateTime(2026, 12, 23, 5, 59)),
        DateTime(2026, 12, 23, 6),
      );
      expect(
        nextLookChange(DateTime(2026, 12, 23, 6)),
        DateTime(2026, 12, 23, 18),
      );
      expect(
        nextLookChange(DateTime(2026, 12, 31, 18)),
        DateTime(2027, 1, 1, 6),
      );
      // The nights US clocks change. Ordinary ones where this runs in a zone
      // that doesn't.
      for (final night in [
        DateTime(2027, 3, 13, 23),
        DateTime(2026, 10, 31, 23),
      ]) {
        final next = nextLookChange(night);
        expect((next.hour, next.minute), (6, 0));
        expect(next.day, night.add(const Duration(hours: 5)).day);
      }
    });
  });

  group('AppLook', () {
    late DateTime now;
    late Brightness iPhone;

    ProviderContainer container(AppearanceSettings settings) {
      final container = ProviderContainer(
        overrides: [
          launchAppearanceProvider.overrideWithValue(settings),
          appearanceClockProvider.overrideWithValue(() => now),
          iPhoneBrightnessProvider.overrideWithValue(() => iPhone),
        ],
      );
      addTearDown(container.dispose);
      return container;
    }

    setUp(() {
      now = DateTime(2026, 12, 23, 17, 59);
      iPhone = Brightness.dark;
    });

    testWidgets('fades to dark at 6:00 PM', (tester) async {
      final look = container(byDay);
      expect(look.read(appLookProvider), (
        brightness: Brightness.light,
        fades: false,
      ));
      now = DateTime(2026, 12, 23, 18);
      await tester.pump(const Duration(minutes: 1));
      expect(look.read(appLookProvider), (
        brightness: Brightness.dark,
        fades: true,
      ));
      look.dispose();
    });

    testWidgets('changes at once when Steady was away at 6:00 PM', (
      tester,
    ) async {
      final look = container(byDay)..read(appLookProvider);
      // The timer that ran out while iOS had stopped the app.
      now = DateTime(2026, 12, 23, 21);
      await tester.pump(const Duration(minutes: 1));
      expect(look.read(appLookProvider), (
        brightness: Brightness.dark,
        fades: false,
      ));
      look.dispose();
    });

    testWidgets('notices a new time zone within 15 minutes', (tester) async {
      now = DateTime(2026, 12, 23, 12);
      final look = container(byDay)..read(appLookProvider);
      now = DateTime(2026, 12, 23, 20, 15);
      await tester.pump(maxLookWait);
      expect(look.read(appBrightnessProvider), Brightness.dark);
      look.dispose();
    });

    testWidgets('waits for a camera screen to close', (tester) async {
      final look = container(byDay);
      final notifier = look.read(appLookProvider.notifier)..holdLook();
      now = DateTime(2026, 12, 23, 18);
      await tester.pump(const Duration(minutes: 1));
      expect(look.read(appBrightnessProvider), Brightness.light);
      notifier.releaseLook();
      expect(look.read(appBrightnessProvider), Brightness.dark);
      look.dispose();
    });

    test('follows the iPhone when it is set to', () {
      final look = container(byIPhone);
      expect(look.read(appBrightnessProvider), Brightness.dark);
      iPhone = Brightness.light;
      look.read(appLookProvider.notifier).checkLook();
      expect(look.read(appBrightnessProvider), Brightness.light);
    });

    test('only the cameras hold it', () {
      expect(AnalyticsScreen.values.where(keepsLook), [
        AnalyticsScreen.foodPhoto,
        AnalyticsScreen.danceCamera,
      ]);
    });
  });

  group('FileAppearanceStore', () {
    late Directory dir;
    late File file;
    setUp(() {
      dir = Directory.systemTemp.createTempSync('appearance');
      file = File('${dir.path}/appearance.json');
      addTearDown(() => dir.deleteSync(recursive: true));
    });

    test('keeps what was picked', () async {
      final store = FileAppearanceStore(() async => file);
      const picked = AppearanceSettings(
        changesWithDay: false,
        choice: AppearanceChoice.light,
      );
      await store.write(picked);
      expect(await store.read(), picked);
    });

    test('missing or unreadable changes with the day', () async {
      final store = FileAppearanceStore(() async => file);
      expect(await store.read(), byDay);
      for (final text in ['', '{', '[]', '{"changesWithDay": 1}']) {
        file.writeAsStringSync(text);
        expect(await store.read(), byDay, reason: text);
      }
      final broken = FileAppearanceStore(() async => throw const OSError());
      expect(await broken.read(), byDay);
    });
  });

  group('the app', () {
    late DateTime now;

    Future<void> pumpAt(
      WidgetTester tester, {
      bool still = false,
      AppearanceStore? store,
    }) async {
      now = DateTime(2026, 12, 23, 17, 59);
      if (still) {
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(disableAnimations: true);
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );
      }
      tester.view.physicalSize = const Size(390, 844) * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...appProviderOverrides,
            launchAppearanceProvider.overrideWithValue(byDay),
            appearanceClockProvider.overrideWithValue(() => now),
            iPhoneBrightnessProvider.overrideWithValue(() => Brightness.dark),
            if (store != null) appearanceStoreProvider.overrideWithValue(store),
          ],
          child: const SteadyApp(),
        ),
      );
      await tester.pumpAndSettle();
    }

    SteadyPalette palette(WidgetTester tester) =>
        paletteAt(tester, find.byType(TodayScreen, skipOffstage: false));

    testWidgets('open at 6:00 PM, it fades over a second', (tester) async {
      await pumpAt(tester);
      expect(palette(tester), SteadyPalette.light);
      now = DateTime(2026, 12, 23, 18);
      await tester.pump(const Duration(minutes: 1));
      await tester.pump(const Duration(milliseconds: 500));
      expect(
        palette(tester),
        isNot(anyOf(SteadyPalette.light, SteadyPalette.dark)),
      );
      // The page and what's on it, together.
      expect(
        Theme.of(tester.element(find.byType(TodayScreen)))
            .colorScheme
            .background,
        palette(tester).bgScreen,
      );
      await tester.pump(const Duration(milliseconds: 600));
      expect(palette(tester), SteadyPalette.dark);
      await tester.pumpAndSettle();
      expect(
        Theme.of(tester.element(find.byType(TodayScreen))).colorScheme,
        isA<ColorScheme>().having(
          (c) => c.background,
          'background',
          SteadyPalette.dark.bgScreen,
        ),
      );
    });

    testWidgets('with Reduce Motion it changes at once', (tester) async {
      await pumpAt(tester, still: true);
      now = DateTime(2026, 12, 23, 18);
      await tester.pump(const Duration(minutes: 1));
      await tester.pump();
      expect(palette(tester), SteadyPalette.dark);
    });

    testWidgets('Settings has the switch, and the three choices when it is '
        'off', (tester) async {
      final store = InMemoryAppearanceStore();
      await pumpAt(tester, store: store);
      tester.element(find.byType(TodayScreen)).go('/settings');
      await tester.pumpAndSettle();
      final card = find.byType(AppearanceCard);
      await tester.scrollUntilVisible(
        card,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Match iPhone'), findsNothing);

      await tester.tap(find.byKey(const Key('appearanceDaySwitch')));
      await tester.pumpAndSettle();
      // This iPhone is dark.
      expect(paletteAt(tester, card), SteadyPalette.dark);
      expect(store.settings, byIPhone);

      await tester.ensureVisible(find.text('Light'));
      await tester.tap(find.text('Light'));
      await tester.pumpAndSettle();
      expect(paletteAt(tester, card), SteadyPalette.light);
      expect(store.settings.choice, AppearanceChoice.light);
    });
  });
}
