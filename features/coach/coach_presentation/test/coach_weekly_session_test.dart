import 'dart:async';

import 'package:analytics/analytics.dart';
import 'package:analytics/testing.dart';

import 'package:checkin_domain/checkin_domain.dart';
import 'package:coach_domain/coach_domain.dart';
import 'package:coach_presentation/coach_presentation.dart';
import 'package:cravings_domain/cravings_domain.dart';
import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

import 'helpers/coach_container.dart';
import 'helpers/fake_coach_consent_repository.dart';
import 'helpers/fake_coach_model.dart';
import 'helpers/fake_coach_repository.dart';
import 'helpers/fake_domains.dart';

/// The weekly session (#81): the 4-of-7 rule, separate topics, a summary.
/// "Now" is Sunday, Oct 25; the week is Fri Oct 16 → Thu Oct 22.
void main() {
  late FakeCoachModel model;
  late FakeCoachRepository repository;
  late FakeCheckIns checkIns;
  late FakeCravings cravings;
  late FakeCoachConsentRepository consent;
  final provider = coachSessionControllerProvider(
    CoachSessionKind.weekly,
    'session-1',
  );

  FakeCheckIns daysOfWeek(int count) => FakeCheckIns({
    for (var i = 0; i < count; i++)
      DateTime(2026, 10, 16 + i): CheckInStatus.logged,
  });

  setUp(() {
    model = FakeCoachModel();
    repository = FakeCoachRepository();
    checkIns = daysOfWeek(4);
    cravings = FakeCravings();
    consent = FakeCoachConsentRepository(agreed: CoachConsent.currentVersion);
  });

  List<Override> overrides() => coachTestOverrides(
    model: model,
    repository: repository,
    checkIns: checkIns,
    cravings: cravings,
    consent: consent,
  );

  group('controller', () {
    late ProviderContainer container;

    Future<CoachSessionController> start() async {
      container = ProviderContainer.test(overrides: overrides())
        ..listen(provider, (_, _) {});
      await pumpEventQueue();
      // The lint takes the notifier for a Future; it isn't one.
      // ignore: async_return_with_no_await
      return container.read(provider.notifier);
    }

    CoachSessionState state() => container.read(provider);

    test('fewer than 4 of 7 days with a check-in: it never starts, and the '
        'model is never touched', () async {
      checkIns = daysOfWeek(3);
      final controller = await start();
      expect(state().phase, CoachSessionPhase.notEnoughCheckIns);
      expect(state().weekFirst, DateTime(2026, 10, 16));
      expect(model.availabilityChecks, 0);
      expect(model.requests, isEmpty);

      await controller.startWeeklySession();
      expect(model.requests, isEmpty);
      await controller.endCoachSession();
      expect(repository.sessions, isEmpty);
    });

    test('4 of 7: waiting to begin, with nothing sent yet', () async {
      await start();
      expect(state().phase, CoachSessionPhase.awaitingStart);
      expect(state().topics, [
        WeeklyTopic.logging,
        WeeklyTopic.steps,
        WeeklyTopic.nextWeek,
      ]);
      expect(state().topicIndex, -1);
      expect(model.requests, isEmpty);
    });

    test("Begin sends the weekly kind with the finished week's data", () async {
      final controller = await start();
      await controller.startWeeklySession();
      final request = model.requests.single;
      expect(request.kind, CoachRequestKind.weekly);
      final week = request.weekContext!;
      expect(week, contains('a finished week'));
      expect(week, contains('Fri Oct 16: logged fully'));
      expect(week, contains('Thu Oct 22'));
      expect(week, isNot(contains('Fri Oct 23')));
    });

    test(
      'with cravings, a craving topic and their reasons in the data',
      () async {
        cravings.events.add(
          craving(
            'a',
            DateTime(2026, 10, 18, 21),
            reasons: {CravingReason.tired},
          ),
        );
        final controller = await start();
        expect(state().topics, contains(WeeklyTopic.cravings));
        await controller.startWeeklySession();
        expect(
          model.requests.single.weekContext,
          contains('What was behind them'),
        );
      },
    );

    test(
      'Begin re-checks the rule, then the coach opens with logging',
      () async {
        final controller = await start();
        await controller.startWeeklySession();
        expect(state().topicIndex, 0);
        expect(state().topic, WeeklyTopic.logging);
        // An app turn, which the proxy expands into the topic's prompt.
        expect(model.requests.single.turns, const [
          CoachTurn.app(WeeklyTopic.logging),
        ]);
        expect(state().phase, CoachSessionPhase.ready);
        // The coach spoke first; the app's turn isn't in the transcript.
        expect(state().session.messages.single.role, CoachMessageRole.coach);
        // Nothing stored until the person says something.
        expect(repository.sessions, isEmpty);
      },
    );

    test('Begin after a new week began (the screen left open into a '
        "Friday) sets the coach up again with that week's data", () async {
      // Thursday night: the last finished week is Oct 9 – 15.
      var now = DateTime(2026, 10, 22, 23);
      checkIns = FakeCheckIns({
        for (var i = 0; i < 4; i++) ...{
          DateTime(2026, 10, 9 + i): CheckInStatus.logged,
          DateTime(2026, 10, 16 + i): CheckInStatus.logged,
        },
      });
      container = ProviderContainer.test(
        overrides: coachTestOverrides(
          model: model,
          repository: repository,
          checkIns: checkIns,
          cravings: cravings,
          now: () => now,
        ),
      )..listen(provider, (_, _) {});
      await pumpEventQueue();
      expect(state().weekFirst, DateTime(2026, 10, 9));

      // Friday morning, Begin: the finished week is now Oct 16 – 22.
      now = DateTime(2026, 10, 23, 9);
      await container.read(provider.notifier).startWeeklySession();
      expect(state().weekFirst, DateTime(2026, 10, 16));
      final week = model.requests.single.weekContext!;
      expect(week, contains('Thu Oct 22'));
      expect(week, isNot(contains('Thu Oct 15')));
      // The coach opened logging in the new week.
      expect(state().topic, WeeklyTopic.logging);
      expect(state().phase, CoachSessionPhase.ready);
    });

    test('"Check again" after Begin failed starts over: the week is '
        're-checked and the session waits for Begin', () async {
      final controller = await start();
      checkIns.failure = const UnknownFailure('down');
      await controller.startWeeklySession();
      expect(state().phase, CoachSessionPhase.failedToStart);

      checkIns.failure = null;
      await controller.retryCoachStart();
      expect(state().phase, CoachSessionPhase.awaitingStart);
      expect(state().topicIndex, -1);
      expect(state().session.messages, isEmpty);
      expect(model.requests, isEmpty);

      await controller.startWeeklySession();
      expect(state().topic, WeeklyTopic.logging);
      expect(state().phase, CoachSessionPhase.ready);
    });

    test('without consent it never reaches Begin: the coach is off, and '
        'nothing is sent', () async {
      consent.agreed = null;
      final controller = await start();
      expect(state().phase, CoachSessionPhase.unavailable);
      expect(state().failure, isA<CoachConsentNotGivenFailure>());
      await controller.startWeeklySession();
      expect(model.requests, isEmpty);
      expect(model.availabilityChecks, 0);
    });

    test('Begin after the coach was turned off sends nothing, and says it '
        'is off', () async {
      final controller = await start();
      expect(state().phase, CoachSessionPhase.awaitingStart);
      await container
          .read(coachConsentGivenProvider.notifier)
          .withdrawCoachConsent();
      await pumpEventQueue();
      expect(state().phase, CoachSessionPhase.unavailable);

      // Even if Begin is reached (the screen still showed it), nothing goes.
      await controller.startWeeklySession();
      expect(model.requests, isEmpty);
      expect(state().failure, isA<CoachConsentNotGivenFailure>());
    });

    test('allowed after it said the coach was off: back to Begin, with '
        'nothing sent until it is tapped', () async {
      consent.agreed = null;
      final controller = await start();
      await container
          .read(coachConsentGivenProvider.notifier)
          .giveCoachConsent();
      await pumpEventQueue();
      expect(state().phase, CoachSessionPhase.awaitingStart);
      expect(model.requests, isEmpty);
      await controller.startWeeklySession();
      expect(model.replyRequests, hasLength(1));
    });

    test('Begin after the week lost check-ins does not start', () async {
      final controller = await start();
      checkIns.statuses.clear();
      await controller.startWeeklySession();
      expect(state().phase, CoachSessionPhase.notEnoughCheckIns);
      expect(model.requests, isEmpty);
    });

    test('each next topic is its own app turn, with the earlier ones kept '
        'in place, until the last', () async {
      final controller = await start();
      await controller.startWeeklySession();
      await controller.sendCoachMessage('Mostly fine, Saturday slipped.');
      await controller.moveToNextWeeklyTopic();
      expect(state().topic, WeeklyTopic.steps);
      expect(model.requests.last.turns, const [
        CoachTurn.app(WeeklyTopic.logging),
        CoachTurn.coach('Coach reply.'),
        CoachTurn.person('Mostly fine, Saturday slipped.'),
        CoachTurn.coach('Coach reply.'),
        CoachTurn.app(WeeklyTopic.steps),
      ]);

      await controller.moveToNextWeeklyTopic();
      expect(state().topic, WeeklyTopic.nextWeek);
      expect(state().hasNextTopic, isFalse);
      final requests = model.requests.length;
      await controller.moveToNextWeeklyTopic();
      expect(model.requests, hasLength(requests));
    });

    test('ends with a stored summary of the whole session', () async {
      final controller = await start();
      await controller.startWeeklySession();
      await controller.sendCoachMessage('Weekends are hard.');
      await controller.endCoachSession();
      final stored = repository.sessions.single;
      expect(stored.kind, CoachSessionKind.weekly);
      expect(stored.summary, 'A short summary.');
      expect(stored.endedAt, coachTestNow);
      // The summary is asked over the transcript: no app turns.
      expect(model.summaryRequests.single.turns, const [
        CoachTurn.coach('Coach reply.'),
        CoachTurn.person('Weekends are hard.'),
        CoachTurn.coach('Coach reply.'),
      ]);
    });

    test('records how many of the topics were reached', () async {
      final analytics = RecordingAnalytics();
      container = ProviderContainer.test(
        overrides: [
          ...overrides(),
          analyticsProvider.overrideWithValue(analytics),
        ],
      )..listen(provider, (_, _) {});
      await pumpEventQueue();
      final controller = container.read(provider.notifier);
      await controller.startWeeklySession();
      await controller.sendCoachMessage('Weekends are hard.');
      await controller.moveToNextWeeklyTopic();
      await controller.endCoachSession();

      expect(analytics.events, [
        AnalyticsEvent.coachSessionEnded(
          kind: 'weekly',
          messages: 1,
          topicsReached: 2,
          topics: 3,
        ),
      ]);
    });

    test('a move is ignored while the coach replies', () async {
      model.manualReplies = true;
      final controller = await start();
      unawaited(controller.startWeeklySession());
      await pumpEventQueue();
      await controller.moveToNextWeeklyTopic();
      expect(model.requests, hasLength(1));
    });
  });

  group('screen', () {
    Future<void> pump(WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844) * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: overrides(),
          child: ShadcnApp(
            theme: steadyTheme,
            home: CoachSessionModule(
              kind: CoachSessionKind.weekly,
              onClosed: () {},
              onConsentRequested: () {},
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
    }

    testWidgets('shows the week and its topics, then Begin opens logging', (
      tester,
    ) async {
      await pump(tester);
      expect(find.text('Weekly check-in'), findsOneWidget);
      expect(find.text('Oct 16 – 22 · about 5 minutes'), findsOneWidget);
      expect(find.text('Look back on Oct 16 – 22'), findsOneWidget);
      expect(
        find.textContaining('check-ins, steps and next week'),
        findsOneWidget,
      );
      expect(find.text(CoachCopy.notMedicalAdvice), findsOneWidget);

      await tester.tap(find.byKey(const Key('coachWeeklyBegin')));
      await tester.pump();
      await tester.pump();
      expect(find.byKey(const Key('coachTopicRow')), findsOneWidget);
      expect(find.text('Coach reply.'), findsOneWidget);
      expect(find.text('Next: steps'), findsOneWidget);

      await tester.tap(find.byKey(const Key('coachNextTopic')));
      await tester.pump();
      await tester.pump();
      expect(find.text('Next: next week'), findsOneWidget);
    });

    testWidgets('the topic row says where you are, as a position only', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pump(tester);
      await tester.tap(find.byKey(const Key('coachWeeklyBegin')));
      await tester.pump();
      await tester.pump();
      expect(find.bySemanticsLabel('Topic 1 of 3: Check-ins'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('a thin week explains, kindly, and offers no Begin', (
      tester,
    ) async {
      checkIns = daysOfWeek(2);
      await pump(tester);
      expect(find.byKey(const Key('coachNotEnoughCheckIns')), findsOneWidget);
      expect(find.byKey(const Key('coachWeeklyBegin')), findsNothing);
      expect(find.textContaining('A chat works any time'), findsOneWidget);
    });
  });
}
