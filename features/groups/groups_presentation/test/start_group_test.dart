import 'package:flutter_test/flutter_test.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_presentation/groups_presentation.dart';
import 'package:groups_presentation/src/groups_widgets.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

import 'helpers/groups_harness.dart';

void main() {
  late GroupsScreens s;
  setUp(() => s = GroupsScreens());

  Future<void> create(
    WidgetTester tester, {
    String yourName = 'Maya',
    String groupName = 'Crew',
  }) async {
    await type(tester, 'startGroupYourName', yourName);
    await type(tester, 'startGroupName', groupName);
    await tapKey(tester, 'startGroupCreate');
  }

  testWidgets('a first group: one member, one group, then its invite', (
    tester,
  ) async {
    await s.pump(tester, s.start());
    expect(s.members.requests, 0);
    expect(find.text('A first name or nickname is enough.'), findsOneWidget);
    expect(find.text('You can change both later.'), findsOneWidget);
    expect(enabled(tester, 'startGroupCreate'), isFalse);
    await type(tester, 'startGroupYourName', 'Maya');
    expect(enabled(tester, 'startGroupCreate'), isFalse);
    await create(tester);
    expect(s.calls, ['started group-1']);
    expect(s.members.names.values, ['Maya']);
    expect(s.groups.groupNames, ['Crew']);
  });

  group('consent', () {
    testWidgets('comes first, and nothing is sent or asked before '
        'it', (tester) async {
      s
        ..withoutConsent()
        ..agrees = false;
      await s.pump(tester, s.start());
      expect(s.calls, ['consent', 'back']);
      expect(byKey('startGroupForm'), findsNothing);
      expect(s.members.requests, 0);
    });

    testWidgets('given, the form shows', (tester) async {
      s.withoutConsent();
      await s.pump(tester, s.start());
      expect(s.calls, ['consent']);
      expect(byKey('startGroupForm'), findsOneWidget);
      expect(s.members.requests, 0);
    });

    testWidgets('taken back while the form is open: nothing is sent, and it '
        'can be given again', (tester) async {
      await s.pump(tester, s.start());
      s.members.consentGiven = false;
      await create(tester);
      expect(s.members.requests, 0);
      expect(s.calls, isEmpty);
      await tapKey(tester, 'groupsSeeShared');
      expect(s.calls, ['consent']);
      await tapKey(tester, 'startGroupCreate');
      expect(s.calls, ['consent', 'started group-1']);
    });
  });

  group('someone who is a member already', () {
    testWidgets('has their name filled in, and it is not sent '
        'again', (tester) async {
      await s.member();
      await s.started();
      await s.pump(tester, s.start());
      expect(find.text('Maya'), findsOneWidget);
      expect(find.text(GroupsCopy.yourNameEverywhere), findsOneWidget);
      final before = s.members.requests;
      await type(tester, 'startGroupName', 'Hikers');
      await tapKey(tester, 'startGroupCreate');
      expect(s.calls, ['started group-2']);
      // The start, and the list read again after it.
      expect(s.members.requests, before + 2);
    });

    testWidgets('can go by another name, in every group', (tester) async {
      await s.member();
      await s.started();
      await s.pump(tester, s.start());
      await create(tester, yourName: 'Mina', groupName: 'Hikers');
      expect(s.members.names.values, ['Mina']);
    });

    testWidgets("at the limit, that's said before anything is "
        'asked', (tester) async {
      await s.member();
      for (final name in ['One', 'Two', 'Three']) {
        await s.started(name);
      }
      await s.pump(tester, s.start());
      expect(find.text("You're in three groups"), findsOneWidget);
      expect(find.text(GroupsCopy.limitStart), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      await tapKey(tester, 'groupsLimitSeeGroups');
      await tapKey(tester, 'groupsLimitNotNow');
      expect(s.calls, ['see', 'back']);
    });

    testWidgets('whom the server no longer knows starts over', (tester) async {
      await s.member();
      s.members.names.clear();
      await s.pump(tester, s.start());
      await create(tester);
      expect(s.calls, ['started group-1']);
      expect(s.members.names.values, ['Maya']);
    });

    testWidgets('and is forgotten while the form is open: a new member, '
        'one group', (tester) async {
      await s.member();
      await s.started();
      await s.pump(tester, s.start());
      s.members.names.clear();
      await type(tester, 'startGroupName', 'Hikers');
      await tapKey(tester, 'startGroupCreate');
      expect(s.calls, ['started group-2']);
      expect(s.members.names.values, ['Maya']);
    });
  });

  group('trying again never makes a second member or group', () {
    testWidgets('after the start fails', (tester) async {
      await s.pump(tester, s.start());
      s.groups.failNext = const GroupsServerFailure();
      await create(tester);
      expect(s.calls, isEmpty);
      expect(s.groups.groupNames, isEmpty);
      await tapKey(tester, 'startGroupCreate');
      expect(s.calls, ['started group-1']);
      expect(s.members.names, hasLength(1));
      expect(s.groups.groupNames, ['Crew']);
    });

    testWidgets('after an answer that never came: the group it made is '
        'opened', (tester) async {
      await s.member();
      await s.started('Old');
      await s.pump(tester, s.start());
      s.groups.loseNextStart = true;
      await type(tester, 'startGroupName', 'Crew');
      await tapKey(tester, 'startGroupCreate');
      expect(s.calls, isEmpty);
      expect(byKey('groupsProblem'), findsOneWidget);
      // Even with another name typed since.
      await type(tester, 'startGroupName', 'Crew 2');
      await tapKey(tester, 'startGroupCreate');
      expect(s.calls, ['started group-2']);
      expect(s.groups.groupNames, ['Old', 'Crew']);
    });

    testWidgets("while the list can't be read, nothing is started", (
      tester,
    ) async {
      await s.pump(tester, s.start());
      s.groups.loseNextStart = true;
      await create(tester);
      s.members.requestFailure = const GroupsOfflineFailure();
      await tapKey(tester, 'startGroupCreate');
      expect(s.groups.calls.where((c) => c == 'start'), hasLength(1));
      s.members.requestFailure = null;
      await tapKey(tester, 'startGroupCreate');
      expect(s.calls, ['started group-1']);
      expect(s.groups.groupNames, ['Crew']);
    });

    testWidgets('two taps at once start one', (tester) async {
      await s.pump(tester, s.start());
      await type(tester, 'startGroupYourName', 'Maya');
      await type(tester, 'startGroupName', 'Crew');
      await tester.ensureVisible(byKey('startGroupCreate'));
      await tester.tap(byKey('startGroupCreate'));
      await tester.tap(byKey('startGroupCreate'));
      await tester.pumpAndSettle();
      expect(s.groups.groupNames, ['Crew']);
      expect(s.members.names, hasLength(1));
    });
  });

  testWidgets('while it is being sent: the bar, and no button, field or way '
      'back answers', (tester) async {
    await s.pump(tester, s.start());
    await type(tester, 'startGroupYourName', 'Maya');
    await type(tester, 'startGroupName', 'Crew');
    final answer = s.holdMember();
    await tester.ensureVisible(byKey('startGroupCreate'));
    await tester.tap(byKey('startGroupCreate'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(SteadyProgressBar), findsOneWidget);
    expect(enabled(tester, 'startGroupCreate'), isFalse);
    expect(tester.widget<TextField>(byKey('startGroupName')).enabled, isFalse);
    expect(tester.widget<PopScope>(find.byType(PopScope)).canPop, isFalse);
    await tester.tap(byKey('groupsBack'));
    expect(s.calls, isEmpty);
    answer.complete();
    await tester.pumpAndSettle();
    expect(s.calls, ['started group-1']);
  });

  testWidgets("each name's own problem shows under its field", (tester) async {
    s.groups.refusedNames.add('Rude');
    await s.pump(tester, s.start());
    await create(tester, groupName: 'Rude');
    expect(find.text('Choose another name for the group.'), findsOneWidget);
    expect(byKey('groupsProblem'), findsNothing);
    await create(tester);
    expect(s.calls, ['started group-1']);
  });

  testWidgets("names stop at the server's length, emoji counted "
      'once', (tester) async {
    await s.pump(tester, s.start());
    await create(tester, yourName: '🙂' * 30, groupName: 'a' * 50);
    expect(s.members.names.values.single, '🙂' * 24);
    expect(s.groups.groupNames.single, 'a' * 40);
  });

  test('every failure is covered', expectEveryFailureListed);

  for (final failure in everyGroupsFailure) {
    testWidgets('on opening: ${failure.runtimeType}', (tester) async {
      await s.member();
      s.groups.failNext = failure;
      await s.pump(tester, s.start());
      switch (failure) {
        case GroupsBannedFailure():
          expect(find.text("You can't use Groups anymore"), findsOneWidget);
          expect(find.text('K7QM-2XRD'), findsOneWidget);
          expect(find.text('hello@example.com'), findsOneWidget);
          expect(find.byType(TextField), findsNothing);
          await tapKey(tester, 'groupsEmailUs');
          expect(s.calls, ['email K7QM-2XRD']);
        case GroupsLimitFailure():
          expect(byKey('groupsLimit'), findsOneWidget);
        case GroupsNotAMemberFailure():
          expect(byKey('startGroupForm'), findsOneWidget);
        case GroupsConsentNotGivenFailure():
          expect(find.text(failure.message), findsOneWidget);
          await tapKey(tester, 'groupsSeeShared');
          expect(byKey('startGroupForm'), findsOneWidget);
        case _:
          expect(find.text(GroupsCopy.problem(failure)), findsOneWidget);
          expect(find.byType(TextField), findsNothing);
          await tapKey(tester, 'groupsTryAgain');
          expect(byKey('startGroupForm'), findsOneWidget);
      }
    });

    testWidgets('on Create: ${failure.runtimeType}', (tester) async {
      await s.pump(tester, s.start());
      s.members.requestFailure = failure;
      await create(tester);
      expect(s.groups.groupNames, isEmpty);
      switch (failure) {
        case GroupsBannedFailure():
          expect(byKey('groupsBanned'), findsOneWidget);
          expect(find.byType(TextField), findsNothing);
        case GroupsLimitFailure():
          expect(find.text("You're in three groups"), findsOneWidget);
          expect(find.byType(TextField), findsNothing);
        case _:
          expect(find.text(GroupsCopy.problem(failure)), findsOneWidget);
          // What they typed is still there, and can be sent again.
          expect(find.text('Crew'), findsOneWidget);
          s.members.requestFailure = null;
          await tapKey(tester, 'startGroupCreate');
          expect(s.calls, ['started group-1']);
          expect(s.members.names, hasLength(1));
      }
    });
  }

  for (final scale in [2.0, 3.0]) {
    testWidgets('fits at $scale times the text size', (tester) async {
      await s.pump(tester, s.start(), textScale: scale);
      s.groups.failNext = const GroupsServerFailure();
      await create(tester);
      expect(tester.takeException(), isNull);
      await tapKey(tester, 'startGroupCreate');
      expect(s.calls, ['started group-1']);
    });
  }

  testWidgets('VoiceOver reads each field by its label', (tester) async {
    final semantics = tester.ensureSemantics();
    await s.pump(tester, s.start());
    expect(find.bySemanticsLabel('Your name'), findsOneWidget);
    expect(find.bySemanticsLabel('Group name'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('a problem is read out when it appears', (tester) async {
    await s.pump(tester, s.start());
    s.groups.failNext = const GroupsServerFailure();
    await create(tester);
    expect(
      find.descendant(
        of: find.byType(GroupsFieldProblem),
        matching: find.byWidgetPredicate(
          (w) => w is Semantics && (w.properties.liveRegion ?? false),
        ),
      ),
      findsOneWidget,
    );
  });
}
