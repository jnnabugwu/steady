import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_presentation/groups_presentation.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

import 'helpers/groups_harness.dart';

/// Settings → Groups (#412).
void main() {
  late GroupsScreens s;
  setUp(() => s = GroupsScreens());

  Future<void> delete(WidgetTester tester) async {
    await tapKey(tester, 'groupsDeleteData');
    await tapKey(tester, 'groupsConfirm');
  }

  String? status(WidgetTester tester) =>
      tester.widget<Text>(byKey('groupsDeleteStatus')).data;

  testWidgets("where Groups aren't bound there's nothing", (tester) async {
    await s.pump(tester, s.settings(), bound: false);
    expect(byKey('groupsSettingsCard'), findsNothing);
  });

  testWidgets("what's kept, the other settings, then deleting; opening it "
      'sends nothing', (tester) async {
    await s.member();
    final before = s.members.requests;
    await s.pump(tester, s.settings(children: const [Text('Another setting')]));
    expect(find.text(GroupsConsent.keeps), findsOneWidget);
    expect(find.text(GroupsConsent.howLong), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Another setting')).dy,
      lessThan(tester.getTopLeft(byKey('groupsDeleteData')).dy),
    );
    expect(s.members.requests, before);
  });

  testWidgets('deleting asks once more, then the server holds nothing and '
      'consent is asked for again', (tester) async {
    await s.member();
    s.notes.notes = GroupsWeekNotes(wavedOn: {'sam': DateTime(2026, 12, 24)});
    await s.pump(tester, s.settings());
    await tapKey(tester, 'groupsDeleteData');
    expect(find.text(GroupsManageCopy.deleteBody), findsOneWidget);
    await tapKey(tester, 'groupsConfirmCancel');
    expect(s.members.names, isNotEmpty);
    expect(s.notes.notes, isNot(const GroupsWeekNotes()));
    await delete(tester);
    expect(s.members.names, isEmpty);
    expect(status(tester), GroupsManageCopy.deleted);
    expect(await s.container.read(groupsConsentGivenProvider.future), isFalse);
    expect(s.consent.agreed, isNull);
    expect(s.notes.notes, const GroupsWeekNotes());
  });

  testWidgets('works without consent and while Groups are switched off', (
    tester,
  ) async {
    await s.member();
    s
      ..withoutConsent()
      ..members.requestFailure = const GroupsTurnedOffFailure();
    await s.pump(tester, s.settings());
    await delete(tester);
    expect(s.members.names, isEmpty);
    expect(status(tester), GroupsManageCopy.deleted);
  });

  for (final failure in everyGroupsFailure) {
    // The server deletes while Groups are switched off.
    if (failure is GroupsTurnedOffFailure) continue;
    testWidgets("${failure.runtimeType}: it says it couldn't, keeps the "
        'consent, and can be tried again', (tester) async {
      await s.member();
      await s.pump(tester, s.settings());
      s.members.requestFailure = failure;
      await delete(tester);
      expect(status(tester), GroupsManageCopy.deleteProblem(failure));
      expect(
        status(tester),
        failure is GroupsBannedFailure
            ? contains('already deleted')
            : startsWith("Couldn't delete your group data."),
      );
      expect(s.members.names, isNotEmpty);
      expect(s.consent.agreed, GroupsConsent.currentVersion);
      s.members.requestFailure = null;
      await delete(tester);
      expect(s.members.names, isEmpty);
      expect(status(tester), GroupsManageCopy.deleted);
    });
  }

  testWidgets('while it runs: the bar, and the button waits; it finishes '
      'even when they leave Settings', (tester) async {
    await s.member();
    await s.pump(tester, s.settings());
    final hold = s.members.holdDeletes = Completer<void>();
    await tapKey(tester, 'groupsDeleteData');
    await tester.tap(byKey('groupsConfirm'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(SteadyProgressBar), findsOneWidget);
    expect(
      tester.widget<OutlineButton>(byKey('groupsDeleteData')).onPressed,
      isNull,
    );
    await tester.pumpWidget(const SizedBox());
    hold.complete();
    await tester.pumpAndSettle();
    expect(s.members.names, isEmpty);
    expect(s.consent.agreed, isNull);
  });

  testWidgets('fits at three times the text size', (tester) async {
    await s.member();
    await s.pump(tester, s.settings(), textScale: 3);
    await tapKey(tester, 'groupsDeleteData');
    expect(tester.takeException(), isNull);
    await tapKey(tester, 'groupsConfirm');
    expect(status(tester), GroupsManageCopy.deleted);
    expect(
      tester.getSize(byKey('groupsDeleteData')).height,
      greaterThanOrEqualTo(44),
    );
  });
}
