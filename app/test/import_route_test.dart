import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:health_sync_data/health_sync_data.dart';
import 'package:metrics_presentation/metrics_presentation.dart';
import 'package:pdf_import_presentation/pdf_import_presentation.dart';
import 'package:steady/main.dart';
import 'package:steady/providers.dart';
import 'package:steady/today_screen.dart';

void main() {
  Future<void> pumpApp(
    WidgetTester tester, {
    String? coldStart,
    List<Override> overrides = const [],
  }) async {
    if (coldStart != null) {
      tester.platformDispatcher.defaultRouteNameTestValue = coldStart;
      addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    }
    await tester.pumpWidget(
      ProviderScope(
        overrides: [...appProviderOverrides, ...overrides],
        child: const SteadyApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Opens the import from Settings' "Cal AI import" card, its one way in
  /// (#370: it left the + sheet and Week's header).
  Future<void> openImportFromSettings(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('settingsButton_header')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('calAiImportButton')),
      200,
    );
    await tester.tap(find.byKey(const Key('calAiImportButton')));
    await tester.pumpAndSettle();
  }

  testWidgets('neither Today nor Week has an import button', (tester) async {
    await pumpApp(tester);

    expect(find.byType(TodayScreen), findsOneWidget);
    expect(find.byKey(const Key('importButton_header')), findsNothing);
    await tester.tap(find.text('Week'));
    await tester.pumpAndSettle();
    expect(find.byType(MetricsHistoryModule), findsOneWidget);
    expect(find.byKey(const Key('importButton_header')), findsNothing);
    expect(find.byKey(const Key('importButton_empty')), findsNothing);
  });

  testWidgets("Settings' Cal AI import opens the import screen", (
    tester,
  ) async {
    await pumpApp(tester);
    await openImportFromSettings(tester);

    expect(find.byType(PdfImportModule), findsOneWidget);
  });

  testWidgets('completing an import returns to Settings', (tester) async {
    await pumpApp(tester);
    await openImportFromSettings(tester);

    tester
        .widget<PdfImportModule>(find.byType(PdfImportModule))
        .onImportCompleted();
    await tester.pumpAndSettle();

    expect(find.byType(PdfImportModule), findsNothing);
    expect(find.byKey(const Key('calAiImportCard')), findsOneWidget);
  });

  testWidgets('the back button returns to Settings', (tester) async {
    await pumpApp(tester);
    await openImportFromSettings(tester);

    await tester.tap(find.byKey(const Key('pdfImport_backButton')));
    await tester.pumpAndSettle();

    expect(find.byType(PdfImportModule), findsNothing);
    expect(find.byKey(const Key('calAiImportCard')), findsOneWidget);
  });

  testWidgets('back from a cold start at /import goes to Today', (
    tester,
  ) async {
    await pumpApp(tester, coldStart: '/import');
    expect(find.byType(PdfImportModule), findsOneWidget);

    await tester.tap(find.byKey(const Key('pdfImport_backButton')));
    await tester.pumpAndSettle();

    expect(find.byType(PdfImportModule), findsNothing);
    expect(find.byType(TodayScreen), findsOneWidget);
  });

  final note = find.byKey(const Key('pdfImport_pickNote'));

  testWidgets('without Health (the Mac) the import has no Health note', (
    tester,
  ) async {
    await pumpApp(tester, coldStart: '/import');
    expect(note, findsNothing);
  });

  testWidgets('on an iPhone the import says Cal AI can go through Health', (
    tester,
  ) async {
    await pumpApp(
      tester,
      coldStart: '/import',
      overrides: [
        healthKitRepositoryProvider.overrideWithValue(
          InMemoryHealthKitRepository(),
        ),
      ],
    );
    expect(note, findsOneWidget);
  });
}
