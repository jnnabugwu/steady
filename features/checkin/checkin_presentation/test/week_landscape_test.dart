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
import 'helpers/goldens.dart';

/// The top of the Week tab and the stacks of the weeks before (#493).
void main() {
  const logged = LoggingStatus.logged;
  const partial = LoggingStatus.partial;
  const skipped = LoggingStatus.skipped;
  final wednesday = DateTime(2026, 12, 23);

  /// Friday Dec 18 to Tuesday Dec 22, with nothing on the Monday, and the
  /// two weeks before the last one.
  final stored = {
    DateTime(2026, 12, 18): logged,
    DateTime(2026, 12, 19): partial,
    DateTime(2026, 12, 20): skipped,
    DateTime(2026, 12, 22): logged,
    for (var i = 0; i < 7; i++) DateTime(2026, 12, 4 + i): logged,
    for (var i = 0; i < 4; i++) DateTime(2026, 11, 27 + i): partial,
  };

  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    double textScale = 1,
    Brightness look = Brightness.dark,
    Map<DateTime, LoggingStatus>? days,
    Failure? failure,
  }) async {
    tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          checkInRepositoryProvider.overrideWithValue(FakeCheckInRepository()),
          weekMetricsRepositoryProvider.overrideWithValue(
            FakeMetricsRepository(
              onGetRange: (from, to) => failure != null
                  ? Err(failure)
                  : Ok([
                      for (final MapEntry(key: day, value: status)
                          in (days ?? stored).entries)
                        if (!day.isBefore(from) && !day.isAfter(to))
                          DailyMetric(date: day, loggingStatus: status),
                    ]),
            ),
          ),
          promiseSupportAvailableProvider.overrideWithValue(true),
          promiseRepositoryProvider.overrideWithValue(
            InMemoryPromiseRepository([]),
          ),
        ],
        child: ShadcnApp(
          theme: look == Brightness.light ? steadyLightTheme : steadyTheme,
          surfaceBuilder: (_, child) =>
              SteadyAppearance(brightness: look, child: child),
          home: Scaffold(child: SingleChildScrollView(child: child)),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  double y(WidgetTester tester, String text) =>
      tester.getCenter(find.text(text)).dy;

  testWidgets('every day so far has its answer beside its boulder, today at '
      'the top', (tester) async {
    await pump(tester, WeekLandscape(today: wednesday));
    final days = ['Wed', 'Tue', 'Mon', 'Sun', 'Sat', 'Fri'];
    final heights = [for (final day in days) y(tester, day)];
    expect(heights, [...heights]..sort());
    expect(find.text('Thu'), findsNothing);
    for (final (day, answer) in [
      ('Wed', 'Tonight'),
      ('Mon', 'No check-in'),
      ('Sun', 'Not today'),
      ('Sat', 'Partly'),
    ]) {
      expect(y(tester, answer), closeTo(y(tester, day), 2), reason: day);
    }
    expect(find.text('Went well'), findsNWidgets(2));
    // Beside the stack, and inside its height.
    final cairn = tester.getRect(find.byKey(const Key('weekCairn')));
    expect(heights.first, greaterThan(cairn.top));
    expect(heights.last, lessThan(cairn.bottom));
    expect(find.byKey(const Key('weekLastWeek')), findsNothing);
  });

  testWidgets('with large text the days are a list under the stack', (
    tester,
  ) async {
    await pump(tester, WeekLandscape(today: wednesday), textScale: 2);
    expect(tester.takeException(), isNull);
    final cairn = tester.getRect(find.byKey(const Key('weekCairn')));
    expect(y(tester, 'Wed'), greaterThan(cairn.bottom));
    expect(y(tester, 'Fri'), greaterThan(y(tester, 'Wed')));
  });

  testWidgets("last week's stack on the hill opens the recap", (tester) async {
    var opened = 0;
    await pump(
      tester,
      WeekLandscape(
        today: DateTime(2026, 12, 25),
        onLastWeekRequested: () => opened++,
      ),
    );
    expect(find.text('Tonight'), findsOneWidget);
    final stack = find.byKey(const Key('weekLastWeek'));
    expect(tester.getSize(stack).height, greaterThanOrEqualTo(44));
    await tester.tap(stack);
    expect(opened, 1);
  });

  testWidgets("a week that can't be read says so", (tester) async {
    await pump(
      tester,
      WeekLandscape(today: wednesday),
      failure: const PlatformChannelFailure('down'),
    );
    expect(find.text("Couldn't load this week: down"), findsOneWidget);
    expect(find.byKey(const Key('weekCairn')), findsNothing);
  });

  group('the weeks before', () {
    testWidgets('newest first, by the Friday they began, and a week with no '
        'check-ins is left out', (tester) async {
      final semantics = tester.ensureSemantics();
      await pump(tester, WeeksBefore(today: wednesday));
      // Dec 11 has none.
      expect(find.text('Dec 11'), findsNothing);
      expect(
        tester.getCenter(find.text('Dec 4')).dx,
        lessThan(tester.getCenter(find.text('Nov 27')).dx),
      );
      expect(find.byType(CairnWeek), findsNWidgets(2));
      expect(
        find.bySemanticsLabel(RegExp('^Week of Dec 4, 7 of 7 days')),
        findsOneWidget,
      );
      semantics.dispose();
    });

    testWidgets('last week is left out while it stands on the hill', (
      tester,
    ) async {
      await pump(tester, WeeksBefore(today: DateTime(2026, 12, 11)));
      expect(find.text('Dec 4'), findsOneWidget);
      await pump(
        tester,
        WeeksBefore(
          key: UniqueKey(),
          today: DateTime(2026, 12, 11),
          skipLastWeek: true,
        ),
      );
      expect(find.text('Dec 4'), findsNothing);
      expect(find.text('Nov 27'), findsOneWidget);
    });

    testWidgets('none, no space', (tester) async {
      await pump(tester, WeeksBefore(today: wednesday), days: const {});
      expect(find.text('Weeks before'), findsNothing);
      expect(tester.getSize(find.byType(WeeksBefore)).height, 0);
    });
  });

  // macOS only (see goldenSkip); regenerate with
  // `flutter test --update-goldens test/week_landscape_test.dart`.
  group('goldens', () {
    for (final look in Brightness.values) {
      final file = 'goldens/week_landscape_${look.name}.png';
      testGolden('the week and the weeks before, ${look.name}', file, (
        tester,
      ) async {
        await loadGoldenFonts();
        await pump(
          tester,
          Column(
            children: [
              WeekLandscape(today: wednesday),
              WeeksBefore(today: wednesday),
            ],
          ),
          look: look,
        );
        await expectLater(find.byType(Scaffold), matchesGoldenFile(file));
      });
    }
  });
}
