import 'dart:async';

import 'package:checkin_domain/checkin_domain.dart';
import 'package:coach_domain/coach_domain.dart';
import 'package:coach_presentation/coach_presentation.dart';
import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

import 'helpers/coach_container.dart';
import 'helpers/fake_coach_consent_repository.dart';
import 'helpers/fake_coach_model.dart';
import 'helpers/fake_coach_repository.dart';
import 'helpers/fake_domains.dart';

void main() {
  late FakeCoachModel model;
  late FakeCoachRepository repository;
  late int backs;
  late int chats;
  late int weeklies;
  late int consentAsks;
  late List<String> opened;

  final chat = CoachSession(
    id: 'c1',
    kind: CoachSessionKind.chat,
    startedAt: DateTime(2026, 10, 24, 20),
    summary: 'They went over the weekend.',
    messages: [
      CoachMessage(
        role: CoachMessageRole.user,
        text: 'How was Saturday?',
        at: DateTime(2026, 10, 24, 20),
      ),
      CoachMessage(
        role: CoachMessageRole.coach,
        text: 'You logged it fully.',
        at: DateTime(2026, 10, 24, 20, 1),
      ),
    ],
  );
  final unsummarised = CoachSession(
    id: 'c2',
    kind: CoachSessionKind.chat,
    startedAt: DateTime(2026, 10, 25, 9),
    messages: [
      CoachMessage(
        role: CoachMessageRole.user,
        text: 'Quick question about steps.',
        at: DateTime(2026, 10, 25, 9),
      ),
    ],
  );

  setUp(() {
    model = FakeCoachModel();
    repository = FakeCoachRepository();
    backs = 0;
    chats = 0;
    weeklies = 0;
    consentAsks = 0;
    opened = [];
  });

  Future<void> pumpHome(
    WidgetTester tester, {
    FakeCoachConsentRepository? consent,
    Widget? lockedCard,
    bool settle = true,
  }) async {
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: coachTestOverrides(
          model: model,
          repository: repository,
          consent: consent,
        ),
        child: ShadcnApp(
          theme: steadyTheme,
          home: CoachHomeModule(
            onBack: () => backs++,
            onChatRequested: () => chats++,
            onWeeklyRequested: () => weeklies++,
            onConsentRequested: () => consentAsks++,
            onSessionSelected: opened.add,
            lockedCard: lockedCard,
          ),
        ),
      ),
    );
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
    }
  }

  testWidgets('the weekly card asks for the weekly session', (tester) async {
    // A week with enough check-ins, so the card offers the session rather
    // than the thin-week line. `onWeeklyRequested` was counted but never
    // asserted, so the card could have stopped calling it unnoticed.
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: coachTestOverrides(
          model: model,
          repository: repository,
          checkIns: FakeCheckIns({
            for (var d = 16; d <= 22; d++)
              DateTime(2026, 10, d): CheckInStatus.logged,
          }),
          // A Friday: the week looked back on is Oct 16 to 22.
          now: () => DateTime(2026, 10, 23, 20),
        ),
        child: ShadcnApp(
          theme: steadyTheme,
          home: CoachHomeModule(
            onBack: () => backs++,
            onChatRequested: () => chats++,
            onWeeklyRequested: () => weeklies++,
            onConsentRequested: () => consentAsks++,
            onSessionSelected: opened.add,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('coachStartWeekly')));
    await tester.tap(find.byKey(const Key('coachStartWeekly')));
    expect(weeklies, 1);
    expect(chats, 0);
  });

  testWidgets('back leaves', (tester) async {
    await pumpHome(tester);
    await tester.tap(find.byKey(const Key('coachHomeBack')));
    expect(backs, 1);
  });

  group('Charles greets, and says he is an AI, in every state', () {
    Future<void> check(WidgetTester tester, String greeting) async {
      expect(find.text(greeting), findsOneWidget);
      expect(find.byType(SteadyTortoise), findsOneWidget);
      expect(CoachCopy.notMedicalAdvice, contains('an AI coach, not a person'));
      expect(find.text(CoachCopy.notMedicalAdvice), findsOneWidget);
    }

    testWidgets('ready to chat', (tester) async {
      await pumpHome(tester);
      await check(tester, CoachCopy.greeting);
    });

    testWidgets('not subscribed', (tester) async {
      await pumpHome(tester, lockedCard: const Text('locked'));
      await check(tester, CoachCopy.introduction);
    });

    testWidgets('not turned on', (tester) async {
      await pumpHome(tester, consent: FakeCoachConsentRepository());
      await check(tester, CoachCopy.introduction);
    });

    testWidgets('unavailable', (tester) async {
      model.availability = const Err(CoachTurnedOffFailure());
      await pumpHome(tester);
      await check(tester, CoachCopy.introduction);
    });
  });

  testWidgets('available: offers a chat, with the medical note', (
    tester,
  ) async {
    await pumpHome(tester);
    expect(find.byKey(const Key('coachChatCard')), findsOneWidget);
    expect(find.text(CoachCopy.notMedicalAdvice), findsOneWidget);
    expect(
      tester.getSize(find.byKey(const Key('coachStartChat'))).height,
      greaterThanOrEqualTo(44),
    );
    await tester.tap(find.byKey(const Key('coachStartChat')));
    expect(chats, 1);
  });

  testWidgets('unavailable: says why instead, and can check again', (
    tester,
  ) async {
    model.availability = const Err(CoachTurnedOffFailure());
    await pumpHome(tester);
    expect(find.byKey(const Key('coachChatCard')), findsNothing);
    expect(find.text("Charles isn't available right now"), findsOneWidget);
    expect(model.availabilityChecks, 1);

    model.availability = const Ok(unit);
    await tester.tap(find.byKey(const Key('coachCheckAgain')));
    await tester.pumpAndSettle();
    expect(model.availabilityChecks, 2);
    expect(find.byKey(const Key('coachChatCard')), findsOneWidget);
  });

  group('the coach off (no consent)', () {
    testWidgets('says so, offers "Turn on your AI coach" (the consent screen), '
        'not a chat, and never asks the model', (tester) async {
      repository.sessions.add(chat);
      await pumpHome(tester, consent: FakeCoachConsentRepository());
      expect(find.text("Talking to Charles isn't turned on"), findsOneWidget);
      expect(find.byKey(const Key('coachChatCard')), findsNothing);
      expect(find.byKey(const Key('coachStartChat')), findsNothing);
      expect(find.byKey(const Key('coachWeeklyCard')), findsNothing);
      expect(find.byKey(const Key('coachCheckAgain')), findsNothing);
      expect(model.availabilityChecks, 0);
      expect(model.requests, isEmpty);

      expect(
        tester.getSize(find.byKey(const Key('coachTurnOn'))).height,
        greaterThanOrEqualTo(44),
      );
      await tester.tap(find.byKey(const Key('coachTurnOn')));
      expect(consentAsks, 1);
      expect(chats, 0);

      // Past sessions stay readable with the coach off.
      await tester.ensureVisible(find.byKey(const Key('coachSession_c1')));
      await tester.tap(find.byKey(const Key('coachSession_c1')));
      expect(opened, ['c1']);
    });

    testWidgets('an agreement to an earlier version is off too', (
      tester,
    ) async {
      await pumpHome(
        tester,
        consent: FakeCoachConsentRepository(
          agreed: CoachConsent.currentVersion - 1,
        ),
      );
      expect(find.byKey(const Key('coachTurnOn')), findsOneWidget);
      expect(find.byKey(const Key('coachChatCard')), findsNothing);
    });

    testWidgets('once it is given, the tab offers a chat by itself', (
      tester,
    ) async {
      final consent = FakeCoachConsentRepository();
      await pumpHome(tester, consent: consent);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(CoachHomeModule)),
      );
      await container
          .read(coachConsentGivenProvider.notifier)
          .giveCoachConsent();
      await tester.pumpAndSettle();
      expect(consent.agreed, CoachConsent.currentVersion);
      expect(find.byKey(const Key('coachChatCard')), findsOneWidget);
      expect(find.byKey(const Key('coachTurnOn')), findsNothing);
    });
  });

  testWidgets('a device that can never run it offers no "Check again"', (
    tester,
  ) async {
    model.availability = const Err(CoachDeviceNotVerifiedFailure());
    await pumpHome(tester);
    expect(find.byKey(const Key('coachUnavailableCard')), findsOneWidget);
    expect(find.byKey(const Key('coachCheckAgain')), findsNothing);
    // History still shows on an iPhone that can't run the coach.
    expect(find.byKey(const Key('coachHistoryEmpty')), findsOneWidget);
  });

  group('a locked card from the app (#183)', () {
    testWidgets('takes the place of the chat and the weekly check-in', (
      tester,
    ) async {
      await pumpHome(
        tester,
        lockedCard: const Text('Locked', key: Key('locked')),
      );
      expect(find.byKey(const Key('locked')), findsOneWidget);
      expect(find.text('Start a chat'), findsNothing);
      expect(find.byType(CoachWeeklyCard), findsNothing);
    });

    testWidgets('past sessions stay listed and readable', (tester) async {
      repository.sessions.add(chat);
      await pumpHome(
        tester,
        lockedCard: const Text('Locked', key: Key('locked')),
      );
      await tester.ensureVisible(find.byKey(const Key('coachSession_c1')));
      await tester.tap(find.byKey(const Key('coachSession_c1')));
      expect(opened, ['c1']);
    });
  });

  testWidgets('no sessions yet says where they will be', (tester) async {
    await pumpHome(tester);
    expect(find.byKey(const Key('coachHistoryEmpty')), findsOneWidget);
  });

  testWidgets('lists past sessions newest first, with the summary or the '
      'first message, and opens one', (tester) async {
    repository.sessions.addAll([chat, unsummarised]);
    await pumpHome(tester);

    final newer = tester.getTopLeft(find.byKey(const Key('coachSession_c2')));
    final older = tester.getTopLeft(find.byKey(const Key('coachSession_c1')));
    expect(newer.dy, lessThan(older.dy));
    expect(find.text('Chat · Sat, Oct 24'), findsOneWidget);
    expect(find.text('They went over the weekend.'), findsOneWidget);
    expect(find.text('Quick question about steps.'), findsOneWidget);
    expect(
      tester.getSize(find.byKey(const Key('coachSession_c1'))).height,
      greaterThanOrEqualTo(44),
    );

    await tester.ensureVisible(find.byKey(const Key('coachSession_c1')));
    await tester.tap(find.byKey(const Key('coachSession_c1')));
    expect(opened, ['c1']);
  });

  testWidgets('a slow history read shows row skeletons and the bar', (
    tester,
  ) async {
    repository.sessions.add(chat);
    final pending = Completer<Result<List<CoachSession>>>();
    repository.onList = () => pending.future;
    await pumpHome(tester, settle: false);
    await tester.pump(SteadyLoading.delay);

    expect(find.bySemanticsLabel('Loading past conversations'), findsOneWidget);
    expect(find.byType(SteadySkeleton), findsWidgets);
    expect(find.byKey(const Key('coachSession_c1')), findsNothing);

    pending.complete(Ok([chat]));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('coachSession_c1')), findsOneWidget);
    expect(find.byType(SteadySkeleton), findsNothing);
    expect(find.byType(SteadyProgressBar), findsNothing);
  });

  testWidgets('a history that cannot be read says so', (tester) async {
    repository.onList = () async =>
        const Err(CoachHistoryUnreadableFailure('corrupt'));
    await pumpHome(tester);
    expect(find.byKey(const Key('coachHistoryError')), findsOneWidget);
  });

  group('transcript', () {
    Future<void> pumpTranscript(
      WidgetTester tester,
      String id, {
      bool settle = true,
    }) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: coachTestOverrides(model: model, repository: repository),
          child: ShadcnApp(
            theme: steadyTheme,
            home: CoachTranscriptModule(sessionId: id, onBack: () {}),
          ),
        ),
      );
      if (settle) {
        await tester.pumpAndSettle();
      } else {
        await tester.pump();
      }
    }

    testWidgets('a slow read shows the conversation skeleton and the bar', (
      tester,
    ) async {
      repository.sessions.add(chat);
      final hold = Completer<void>();
      repository.holdGet = hold.future;
      await pumpTranscript(tester, 'c1', settle: false);
      expect(find.byType(SteadyProgressBar), findsNothing);
      await tester.pump(SteadyLoading.delay);

      expect(find.byType(SteadyProgressBar), findsOneWidget);
      expect(find.byType(CoachConversationSkeleton), findsOneWidget);
      expect(
        find.bySemanticsLabel('Loading this conversation'),
        findsOneWidget,
      );

      hold.complete();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('coachTranscriptSummary')), findsOneWidget);
      expect(find.byType(CoachConversationSkeleton), findsNothing);
      expect(find.byType(SteadyProgressBar), findsNothing);
    });

    testWidgets('shows the summary, then the conversation, read-only', (
      tester,
    ) async {
      repository.sessions.add(chat);
      await pumpTranscript(tester, 'c1');
      expect(find.byKey(const Key('coachTranscriptSummary')), findsOneWidget);
      expect(find.text('How was Saturday?'), findsOneWidget);
      expect(find.text('You logged it fully.'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      expect(find.text('Sat, Oct 24'), findsOneWidget);
    });

    testWidgets('a session no longer stored says so', (tester) async {
      await pumpTranscript(tester, 'gone');
      expect(find.byKey(const Key('coachTranscriptMissing')), findsOneWidget);
    });

    testWidgets("the coach's bubble hangs left with its small corner bottom "
        "left; the person's mirrors it", (tester) async {
      repository.sessions.add(chat);
      await pumpTranscript(tester, 'c1');
      BorderRadiusGeometry? radius(String key) {
        final box = tester.widget<DecoratedBox>(
          find
              .descendant(
                of: find.byKey(Key(key)),
                matching: find.byType(DecoratedBox),
              )
              .first,
        );
        return (box.decoration as BoxDecoration).borderRadius;
      }

      expect(radius('coachTranscriptMessage_1'), SteadyRadii.chatBubble);
      expect(
        radius('coachTranscriptMessage_0'),
        SteadyRadii.chatBubbleMirrored,
      );
      expect(SteadyRadii.chatBubble.bottomLeft, const Radius.circular(6));
      expect(
        SteadyRadii.chatBubbleMirrored.bottomRight,
        const Radius.circular(6),
      );
      final coachLeft = tester.getTopLeft(find.text('You logged it fully.')).dx;
      final userLeft = tester.getTopLeft(find.text('How was Saturday?')).dx;
      expect(coachLeft, lessThan(userLeft));
    });
  });
}
