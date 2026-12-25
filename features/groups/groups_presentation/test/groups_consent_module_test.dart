import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_domain/testing.dart';
import 'package:groups_presentation/groups_presentation.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

void main() {
  late InMemoryGroupsConsentRepository consent;
  late List<String> calls;

  setUp(() {
    consent = InMemoryGroupsConsentRepository();
    calls = [];
  });

  Future<void> pump(WidgetTester tester, {double textScale = 1}) async {
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [groupsConsentRepositoryProvider.overrideWithValue(consent)],
        child: ShadcnApp(
          theme: steadyTheme,
          home: GroupsConsentModule(
            onConsentGiven: () => calls.add('given'),
            onNotNow: () => calls.add('notNow'),
            onPrivacyPolicyRequested: () => calls.add('policy'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String key) async {
    await tester.ensureVisible(find.byKey(Key(key)));
    await tester.tap(find.byKey(Key(key)));
    await tester.pump();
  }

  testWidgets('shows the whole consent text, and saves nothing by '
      'itself', (tester) async {
    await pump(tester);
    for (final line in [
      GroupsConsent.title,
      GroupsConsent.sharedTitle,
      ...GroupsConsent.shared,
      GroupsConsent.neverSharedTitle,
      ...GroupsConsent.neverShared,
      GroupsConsent.keptTitle,
      ...GroupsConsent.kept,
      GroupsConsent.wavesTitle,
      GroupsConsent.waves,
      GroupsConsent.privacyPolicy,
      GroupsConsent.agree,
      GroupsConsent.notNow,
    ]) {
      expect(find.text(line), findsOneWidget, reason: line);
    }
    expect(consent.calls, ['read']);
  });

  testWidgets('"Agree and continue" saves the current version, then calls '
      'back', (tester) async {
    await pump(tester);
    await tap(tester, 'groupsConsentAgree');
    await tester.pumpAndSettle();
    expect(consent.agreed, GroupsConsent.currentVersion);
    expect(calls, ['given']);
  });

  testWidgets('"Not now", Close and the policy link change nothing', (
    tester,
  ) async {
    await pump(tester);
    await tap(tester, 'groupsConsentNotNow');
    await tap(tester, 'groupsConsentClose');
    await tap(tester, 'groupsConsentPrivacy');
    expect(calls, ['notNow', 'notNow', 'policy']);
    expect(consent.calls, ['read']);
  });

  testWidgets('while saving, no button answers', (tester) async {
    await pump(tester);
    final saving = consent.holdWrites = Completer<void>();
    await tap(tester, 'groupsConsentAgree');
    await tap(tester, 'groupsConsentAgree');
    await tap(tester, 'groupsConsentNotNow');
    await tap(tester, 'groupsConsentClose');
    expect(calls, isEmpty);
    saving.complete();
    await tester.pumpAndSettle();
    expect(calls, ['given']);
  });

  testWidgets("a save that doesn't work says so, and can be tried again", (
    tester,
  ) async {
    await pump(tester);
    consent.failNext = const GroupsStorageFailure('disk');
    await tap(tester, 'groupsConsentAgree');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('groupsConsentError')), findsOneWidget);
    expect(calls, isEmpty);
    await tap(tester, 'groupsConsentAgree');
    await tester.pumpAndSettle();
    expect(calls, ['given']);
  });

  testWidgets('fits at three times the text size', (tester) async {
    await pump(tester, textScale: 3);
    expect(tester.takeException(), isNull);
    await tap(tester, 'groupsConsentAgree');
    await tester.pumpAndSettle();
    expect(calls, ['given']);
  });
}
