import 'package:announcements_domain/announcements_domain.dart';
import 'package:announcements_presentation/announcements_presentation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

void main() {
  const announcement = Announcement(
    id: 'one',
    title: 'Something cozy',
    body: 'Every seven stones bring a sticker.',
    signedBy: 'Charles',
  );

  late List<bool> answers;
  setUp(() => answers = []);

  Future<void> open(
    WidgetTester tester, {
    String? actionLabel,
    double textScale = 1,
  }) async {
    tester.view.physicalSize = const Size(320, 568) * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      ShadcnApp(
        theme: steadyTheme,
        home: Builder(
          builder: (context) => PrimaryButton(
            onPressed: () async => answers.add(
              await showAnnouncementSheet(
                context,
                announcement: announcement,
                actionLabel: actionLabel,
              ),
            ),
            child: const Text('Show'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Show'));
    await tester.pumpAndSettle();
  }

  testWidgets('says all of it; its button is a yes', (tester) async {
    await open(tester, actionLabel: 'See Groups');
    expect(find.text(announcement.title), findsOneWidget);
    expect(find.text(announcement.body), findsOneWidget);
    expect(find.text('Charles'), findsOneWidget);
    await tester.tap(find.text('See Groups'));
    await tester.pumpAndSettle();
    expect(answers, [true]);
  });

  testWidgets('with nowhere to go: only "Got it"', (tester) async {
    await open(tester);
    expect(find.byKey(const Key('announcementSheetOpen')), findsNothing);
    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();
    expect(answers, [false]);
  });

  testWidgets('a tap outside closes it, as a no', (tester) async {
    await open(tester, actionLabel: 'See Groups');
    await tester.tapAt(const Offset(160, 4));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('announcementSheet')), findsNothing);
    expect(answers, [false]);
  });

  testWidgets('scrolls to its buttons on a small phone with large text', (
    tester,
  ) async {
    await open(tester, actionLabel: 'See Groups', textScale: 3);
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('Close'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(answers, [false]);
  });
}
