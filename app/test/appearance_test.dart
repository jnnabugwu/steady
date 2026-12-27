import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:steady/main.dart';
import 'package:steady/providers.dart';
import 'package:steady/story_share.dart';
import 'package:steady/today_screen.dart';
import 'package:ui_kit/ui_kit.dart';

/// The app in its light colors (#488).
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

  testWidgets('the app is dark until #489 lets people choose', (tester) async {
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
}
