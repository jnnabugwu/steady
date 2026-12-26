import 'package:announcements_domain/announcements_domain.dart';
import 'package:announcements_domain/testing.dart';
import 'package:announcements_presentation/announcements_presentation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

void main() {
  const first = Announcement(
    id: 'first',
    title: 'Check in from your lock screen',
    body: 'Body.',
    actionLabel: 'Set it up',
  );
  const second = Announcement(
    id: 'second',
    title: 'Second',
    body: 'Body.',
    actionLabel: 'Go',
  );

  late InMemoryAnnouncementRepository repository;
  late List<Announcement> opened;

  setUp(() {
    repository = InMemoryAnnouncementRepository();
    opened = [];
  });

  Future<void> pump(
    WidgetTester tester, {
    List<Announcement> candidates = const [first, second],
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          announcementCandidatesProvider.overrideWith((ref) => candidates),
          announcementRepositoryProvider.overrideWithValue(repository),
        ],
        child: ShadcnApp(
          theme: steadyTheme,
          home: Scaffold(child: AnnouncementBox(onOpen: opened.add)),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows the first unseen one, with the tortoise', (tester) async {
    repository.seenIds.add('first');
    await pump(tester);
    expect(find.text('Second'), findsOneWidget);
    expect(find.byType(SteadyTortoise), findsOneWidget);
  });

  testWidgets('"Not now" hides it for good, and opens nothing', (tester) async {
    await pump(tester, candidates: const [first]);
    await tester.tap(find.byKey(const Key('announcementDismiss')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('announcementBox')), findsNothing);
    expect(repository.seenIds, {'first'});
    expect(opened, isEmpty);
  });

  testWidgets('its button records it as seen, then hands it to the app', (
    tester,
  ) async {
    await pump(tester, candidates: const [first]);
    await tester.tap(find.byKey(const Key('announcementOpen')));
    await tester.pumpAndSettle();
    expect(opened, [first]);
    expect(repository.seenIds, {'first'});
    expect(find.byKey(const Key('announcementBox')), findsNothing);
  });

  testWidgets('one with no action has a single "Got it", signed', (
    tester,
  ) async {
    const note = Announcement(
      id: 'note',
      title: 'Note',
      body: 'Body.',
      signedBy: 'Charles',
    );
    await pump(tester, candidates: const [note]);
    expect(find.text('Charles'), findsOneWidget);
    expect(find.text('Not now'), findsNothing);
    expect(find.byKey(const Key('announcementOpen')), findsNothing);

    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('announcementBox')), findsNothing);
    expect(repository.seenIds, {'note'});
    expect(opened, isEmpty);
  });

  testWidgets('nothing when there are none, or all are seen', (tester) async {
    await pump(tester, candidates: const []);
    expect(find.byKey(const Key('announcementBox')), findsNothing);

    repository.seenIds.addAll({'first', 'second'});
    await pump(tester);
    expect(find.byKey(const Key('announcementBox')), findsNothing);
  });

  testWidgets('an unreadable seen record shows nothing, never an error', (
    tester,
  ) async {
    repository.failWith = const AnnouncementStorageFailure('disk');
    await pump(tester);
    expect(find.byKey(const Key('announcementBox')), findsNothing);
  });

  testWidgets('dismissed stays gone this session even if the record failed', (
    tester,
  ) async {
    await pump(tester, candidates: const [first]);
    repository.failWith = const AnnouncementStorageFailure('disk');
    await tester.tap(find.byKey(const Key('announcementDismiss')));
    await tester.pumpAndSettle();
    repository.failWith = null;

    // Who it's for is read again (as on resume).
    ProviderScope.containerOf(tester.element(find.byType(AnnouncementBox)))
        .invalidate(announcementCandidatesProvider);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('announcementBox')), findsNothing);
  });

  testWidgets('fits a small phone with large text', (tester) async {
    tester.view
      ..physicalSize = const Size(320, 568)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pump(tester, candidates: const [first]);
    expect(tester.takeException(), isNull);
  });

  group('seenAnnouncements (#480)', () {
    ProviderContainer container(List<Announcement> candidates) {
      final container = ProviderContainer(
        overrides: [
          announcementCandidatesProvider.overrideWith((ref) => candidates),
          announcementRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);
      return container;
    }

    test('only the ones already shown', () async {
      repository.seenIds.add('second');
      expect(
        await container([first, second]).read(seenAnnouncementsProvider.future),
        [second],
      );
    });

    test('with no candidates, the store is never read', () async {
      final none = ProviderContainer();
      addTearDown(none.dispose);
      expect(await none.read(seenAnnouncementsProvider.future), isEmpty);
    });
  });
}
