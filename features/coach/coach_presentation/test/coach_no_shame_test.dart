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

/// #82's UI review, as a test: every coach screen state, checked for the
/// no-shame rules. No streaks, scores, grades or praise/blame words in the
/// app's own copy, and no red, yellow or green: only the teal ladder and
/// neutrals.
///
/// (The model's replies aren't the app's copy; the instructions guard
/// those, in `coach_instructions_test.dart`.)
void main() {
  final forbidden = RegExp(
    r'\b(streaks?|score[sd]?|grades?|graded|great job|well done|proud|'
    'failed to log|failure|missed|good day|bad day|cheat|willpower|'
    r'on track|off track|behind|perfect)\b',
    caseSensitive: false,
  );

  /// Saturated red, yellow or green. The coach palette is teal (≈172°)
  /// and near-neutral greys.
  bool trafficLight(Color color) {
    final hsv = HSVColor.fromColor(color);
    if (hsv.saturation < 0.35 || hsv.value < 0.25 || color.a < 0.05) {
      return false;
    }
    final hue = hsv.hue;
    return hue < 20 ||
        hue > 340 ||
        (hue > 40 && hue < 70) ||
        (hue > 90 && hue < 150);
  }

  void review(WidgetTester tester, String screen) {
    // The colour each text is drawn in, including one it inherits from the
    // theme or an enclosing DefaultTextStyle, not only one set on it.
    for (final element in find.byType(Text).evaluate()) {
      final text = element.widget as Text;
      final data = text.data ?? text.textSpan?.toPlainText() ?? '';
      expect(forbidden.hasMatch(data), isFalse, reason: '$screen: "$data"');
      final color =
          text.style?.color ?? DefaultTextStyle.of(element).style.color;
      if (color != null) {
        expect(trafficLight(color), isFalse, reason: '$screen: "$data"');
      }
    }
    // Plain fills, which aren't a DecoratedBox.
    for (final box in tester.widgetList<ColoredBox>(find.byType(ColoredBox))) {
      expect(trafficLight(box.color), isFalse, reason: '$screen fill');
    }
    for (final box in tester.widgetList<DecoratedBox>(
      find.byType(DecoratedBox),
    )) {
      if (box.decoration case BoxDecoration(:final color?)) {
        expect(trafficLight(color), isFalse, reason: screen);
      }
      // A traffic-light *border* would have passed the fill check.
      if (box.decoration case BoxDecoration(:final Border border)) {
        for (final side in [
          border.top,
          border.right,
          border.bottom,
          border.left,
        ]) {
          expect(trafficLight(side.color), isFalse, reason: '$screen border');
        }
      }
    }
    // So would a red or green glyph, set on it or inherited.
    for (final element in find.byType(Icon).evaluate()) {
      final icon = element.widget as Icon;
      if (icon.color ?? IconTheme.of(element).color case final color?) {
        expect(trafficLight(color), isFalse, reason: '$screen icon');
      }
    }
  }

  late FakeCoachModel model;
  late FakeCoachRepository repository;
  late FakeCheckIns checkIns;
  // Friday: the nudge shows, the week is Oct 16 → 22.
  final friday = DateTime(2026, 10, 23, 20);

  setUp(() {
    model = FakeCoachModel();
    repository = FakeCoachRepository([
      CoachSession(
        id: 'w',
        kind: CoachSessionKind.weekly,
        startedAt: DateTime(2026, 10, 9, 20),
        summary: 'They looked at weekends and picked an evening snack plan.',
        messages: [
          CoachMessage(
            role: CoachMessageRole.user,
            text: 'Weekends were hard.',
            at: DateTime(2026, 10, 9, 20),
          ),
        ],
      ),
    ]);
    checkIns = FakeCheckIns({
      for (var d = 16; d <= 21; d++)
        DateTime(2026, 10, d): CheckInStatus.values[d % 3],
    });
  });

  /// Pumps [child] under a fresh `ProviderScope`.
  ///
  /// [scope] must differ between pumps in one test: re-pumping an unkeyed
  /// `ProviderScope` reuses its element and container, so a provider that
  /// has already resolved (availability, say) keeps its old value and the
  /// second pump reviews the first pump's screen.
  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    String scope = 'a',
    FakeCoachConsentRepository? consent,
  }) async {
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        key: ValueKey(scope),
        overrides: coachTestOverrides(
          model: model,
          repository: repository,
          checkIns: checkIns,
          cravings: FakeCravings([craving('c', DateTime(2026, 10, 18, 21))]),
          now: () => friday,
          consent: consent,
        ),
        child: ShadcnApp(theme: steadyTheme, home: child),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('Talk to Charles, available and not', (tester) async {
    await pump(
      tester,
      CoachHomeModule(
        onBack: () {},
        onChatRequested: () {},
        onWeeklyRequested: () {},
        onConsentRequested: () {},
        onSessionSelected: (_) {},
      ),
    );
    review(tester, 'Talk to Charles');
    expect(find.byKey(const Key('coachChatCard')), findsOneWidget);

    // Every reason the coach can't run or reply, consent first.
    for (final (i, failure) in <Failure>[
      const CoachConsentNotGivenFailure(),
      const CoachTurnedOffFailure(),
      const CoachDeviceNotVerifiedFailure(),
      const CoachOfflineFailure(),
      const CoachRateLimitedFailure(retryAfter: Duration(hours: 3)),
      CoachRateLimitedFailure(
        limit: CoachLimit.chatMessages,
        resetsAt: DateTime(2026, 11, 30, 18),
      ),
      CoachRateLimitedFailure(
        limit: CoachLimit.weeklyCheckIn,
        resetsAt: DateTime(2026, 11, 29, 18),
      ),
      const CoachNotSubscribedFailure(),
      const CoachDeviceLimitFailure(),
      const CoachServerFailure(),
    ].indexed) {
      model.availability = Err(failure);
      await pump(
        tester,
        CoachHomeModule(
          onBack: () {},
          onChatRequested: () {},
          onWeeklyRequested: () {},
          onConsentRequested: () {},
          onSessionSelected: (_) {},
        ),
        scope: 'unavailable $i',
      );
      // Proof this pass is reviewing the unavailable screen and not the
      // previous one over again.
      expect(find.byKey(const Key('coachUnavailableCard')), findsOneWidget);
      expect(find.text(coachUnavailableCopy(failure).title), findsOneWidget);
      review(tester, 'Talk to Charles, ${failure.runtimeType}');
    }
  });

  testWidgets('a thin week on Talk to Charles', (tester) async {
    checkIns.statuses.clear();
    await pump(
      tester,
      CoachHomeModule(
        onBack: () {},
        onChatRequested: () {},
        onWeeklyRequested: () {},
        onConsentRequested: () {},
        onSessionSelected: (_) {},
      ),
    );
    expect(find.byKey(const Key('coachWeeklyText')), findsOneWidget);
    review(tester, 'Talk to Charles, thin week');
  });

  testWidgets('the nudge, available and not', (tester) async {
    await pump(tester, Center(child: CoachNudgeCard(onTalkNow: () {})));
    expect(find.byKey(const Key('coachNudgeCard')), findsOneWidget);
    review(tester, 'nudge');
    model.availability = const Err(CoachTurnedOffFailure());
    await pump(
      tester,
      Center(child: CoachNudgeCard(onTalkNow: () {})),
      scope: 'unavailable',
    );
    // As above: proof the unavailable copy is what's on screen now.
    expect(find.text("Charles isn't available right now"), findsOneWidget);
    review(tester, 'nudge, unavailable');
  });

  testWidgets('a weekly session: intro, topics, help line, summary', (
    tester,
  ) async {
    await pump(
      tester,
      CoachSessionModule(
        kind: CoachSessionKind.weekly,
        onClosed: () {},
        onConsentRequested: () {},
      ),
    );
    review(tester, 'weekly intro');

    await tester.tap(find.byKey(const Key('coachWeeklyBegin')));
    await tester.pumpAndSettle();
    model.failNext = const CoachRefusalFailure();
    await tester.enterText(find.byKey(const Key('coachMessageField')), 'Hi');
    await tester.tap(find.byKey(const Key('coachSend')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('coachHelpCard')), findsOneWidget);
    review(tester, 'weekly, refusal');

    await tester.tap(find.byKey(const Key('coachSessionEnd')));
    await tester.pumpAndSettle();
    review(tester, 'weekly, ended');
  });

  testWidgets('a thin week in the session', (tester) async {
    checkIns.statuses.clear();
    await pump(
      tester,
      CoachSessionModule(
        kind: CoachSessionKind.weekly,
        onClosed: () {},
        onConsentRequested: () {},
      ),
    );
    expect(find.byKey(const Key('coachNotEnoughCheckIns')), findsOneWidget);
    review(tester, 'weekly, thin week');
  });

  testWidgets("Settings' Coach card and its delete dialog", (tester) async {
    await pump(
      tester,
      SingleChildScrollView(
        child: CoachSettingsCard(onConsentRequested: () {}),
      ),
    );
    expect(find.byKey(const Key('coachSettingsCard')), findsOneWidget);
    expect(find.byKey(const Key('coachConsentSwitch')), findsOneWidget);
    review(tester, 'Settings card, coach on');

    await tester.tap(find.byKey(const Key('coachDeleteHistoryButton')));
    await tester.pumpAndSettle();
    expect(find.text('Delete your conversations?'), findsOneWidget);
    review(tester, 'Settings, delete dialog');
  });

  testWidgets("Settings' Coach switch off, and a save that didn't work", (
    tester,
  ) async {
    final consent = FakeCoachConsentRepository();
    await pump(
      tester,
      SingleChildScrollView(
        child: CoachSettingsCard(onConsentRequested: () {}),
      ),
      consent: consent,
    );
    expect(find.byKey(const Key('coachConsentLine')), findsOneWidget);
    review(tester, 'Settings card, coach off');

    consent
      ..agreed = CoachConsent.currentVersion
      ..failNext = const CoachConsentStorageFailure('disk');
    await pump(
      tester,
      SingleChildScrollView(
        child: CoachSettingsCard(onConsentRequested: () {}),
      ),
      consent: consent,
      scope: 'save error',
    );
    await tester.tap(find.byKey(const Key('coachConsentSwitch')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('coachConsentError')), findsOneWidget);
    review(tester, 'Settings card, save error');
  });

  testWidgets('the consent screen, and its save error', (tester) async {
    final consent = FakeCoachConsentRepository();
    await pump(
      tester,
      CoachConsentModule(onConsentGiven: () {}, onNotNow: () {}),
      consent: consent,
    );
    expect(find.text(CoachConsent.title), findsOneWidget);
    review(tester, 'consent screen');

    consent.failNext = const CoachConsentStorageFailure('disk');
    await tester.ensureVisible(find.byKey(const Key('coachConsentAllow')));
    await tester.tap(find.byKey(const Key('coachConsentAllow')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('coachConsentError')), findsOneWidget);
    review(tester, 'consent screen, save error');
  });

  testWidgets('the coach off: Talk to Charles, the nudge and a session', (
    tester,
  ) async {
    await pump(
      tester,
      CoachHomeModule(
        onBack: () {},
        onChatRequested: () {},
        onWeeklyRequested: () {},
        onConsentRequested: () {},
        onSessionSelected: (_) {},
      ),
      consent: FakeCoachConsentRepository(),
    );
    expect(find.byKey(const Key('coachTurnOn')), findsOneWidget);
    review(tester, 'Talk to Charles, coach off');

    await pump(
      tester,
      Center(child: CoachNudgeCard(onTalkNow: () {})),
      consent: FakeCoachConsentRepository(),
      scope: 'nudge',
    );
    expect(find.byKey(const Key('coachNudgeTalkNow')), findsOneWidget);
    review(tester, 'nudge, coach off');

    await pump(
      tester,
      CoachSessionModule(onClosed: () {}, onConsentRequested: () {}),
      consent: FakeCoachConsentRepository(),
      scope: 'session',
    );
    expect(find.byKey(const Key('coachTurnOn')), findsOneWidget);
    review(tester, 'session, coach off');
  });

  testWidgets('a past session', (tester) async {
    await pump(tester, CoachTranscriptModule(sessionId: 'w', onBack: () {}));
    review(tester, 'transcript');
  });
}
