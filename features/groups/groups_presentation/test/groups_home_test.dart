import 'package:flutter_test/flutter_test.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_presentation/groups_presentation.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

import 'helpers/groups_harness.dart';

void main() {
  late GroupsScreens s;
  setUp(() => s = GroupsScreens());

  testWidgets('in no group: what a group is, and both ways in, with nothing '
      'sent', (tester) async {
    s.withoutConsent();
    await s.pump(tester, s.home());
    expect(find.byType(SteadyTortoise), findsOneWidget);
    expect(find.text(GroupsCopy.introTitle), findsOneWidget);
    expect(find.text(GroupsCopy.intro), findsOneWidget);
    await tapKey(tester, 'groupsStart');
    await tapKey(tester, 'groupsHaveCode');
    expect(s.calls, ['start', 'join']);
    expect(s.members.requests, 0);
    expect(find.text(GroupsCopy.friendsSee), findsOneWidget);
  });

  testWidgets('in groups: the first is picked, each opens, and the + '
      'starts or joins another', (tester) async {
    await s.member();
    await s.started();
    await s.groups.joinGroup(
      s.groups.addFriendsGroup('Hikers', people: ['Sam', 'Alex']),
    );
    await s.pump(tester, s.home());
    expect(byKey('groupQuiet'), findsOneWidget);
    expect(byKey('groupsStart'), findsNothing);
    await tapKey(tester, 'groupsRow_1');
    await tapKey(tester, 'groupsAdd');
    await tapKey(tester, 'groupsStart');
    expect(byKey('groupsStart'), findsNothing);
    await tapKey(tester, 'groupsAdd');
    await tapKey(tester, 'groupsHaveCode');
    await tapKey(tester, 'groupsSettings');
    expect(s.calls, ['group group-2', 'start', 'join', 'settings']);
  });

  testWidgets('the picked group is the one named, and screen readers hear '
      'which', (tester) async {
    final handle = tester.ensureSemantics();
    await s.member();
    await s.started();
    await s.groups.joinGroup(s.groups.addFriendsGroup('Hikers'));
    await s.pump(tester, s.home(groupId: 'group-2'));
    expect(find.text('Sam'), findsOneWidget);
    for (final (i, name) in ['Crew', 'Hikers'].indexed) {
      expect(
        tester.getSemantics(byKey('groupsRow_$i')),
        isSemantics(
          label: name,
          isButton: true,
          isSelected: i == 1,
          hasTapAction: true,
        ),
      );
      expect(
        tester.getSize(byKey('groupsRow_$i')).height,
        greaterThanOrEqualTo(44),
      );
    }
    expect(find.bySemanticsLabel(GroupsCopy.addGroup), findsOneWidget);
    handle.dispose();
  });

  testWidgets('back in the foreground, who is in the group is read again; '
      'a read that fails keeps it on screen', (tester) async {
    await s.member();
    final crew = await s.started();
    await s.pump(tester, s.home());
    Future<void> leaveAndReturn() async {
      [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ].forEach(tester.binding.handleAppLifecycleStateChanged);
      await tester.pumpAndSettle();
    }

    s.groups.friendJoins(crew.id, 'Sam');
    await leaveAndReturn();
    expect(find.text('Sam'), findsOneWidget);
    s.groups.failNext = const GroupsOfflineFailure();
    await leaveAndReturn();
    expect(find.text('Sam'), findsOneWidget);
    expect(find.text(const GroupsOfflineFailure().message), findsOneWidget);
    // Out of the group, or without consent, nothing stays.
    s.groups.failNext = const GroupsConsentNotGivenFailure();
    await leaveAndReturn();
    expect(find.text('Sam'), findsNothing);
  });

  testWidgets('a group started since shows up', (tester) async {
    await s.pump(tester, s.home());
    await s.member();
    await s.started();
    s.container.invalidate(myGroupsProvider);
    await tester.pumpAndSettle();
    expect(find.text('Crew'), findsOneWidget);
  });

  testWidgets("already in groups, but consent isn't on this iPhone: nothing "
      'is sent until they agree, then their groups load', (tester) async {
    await s.member();
    await s.started();
    s.withoutConsent();
    final before = s.members.requests;
    await s.pump(tester, s.home());
    expect(byKey('groupsStart'), findsNothing);
    expect(s.members.requests, before);
    await tapKey(tester, 'groupsSeeShared');
    expect(find.text('Crew'), findsOneWidget);
  });

  testWidgets('agreed to an earlier version: what changed, not that Groups '
      'are off', (tester) async {
    await s.member();
    await s.started();
    s.withoutConsent();
    s.consent.agreed = GroupsConsent.currentVersion - 1;
    await s.pump(tester, s.home());
    expect(find.text(GroupsConsent.changed), findsOneWidget);
    expect(
      find.text(const GroupsConsentNotGivenFailure().message),
      findsNothing,
    );
    await tapKey(tester, 'groupsSeeShared');
    expect(find.text('Crew'), findsOneWidget);
    expect(find.text(GroupsConsent.changed), findsNothing);
  });

  test('every failure is covered', expectEveryFailureListed);

  for (final failure in everyGroupsFailure) {
    testWidgets('${failure.runtimeType}', (tester) async {
      await s.member();
      await s.started();
      s.groups.failNext = failure;
      await s.pump(tester, s.home());
      switch (failure) {
        case GroupsBannedFailure():
          expect(find.text("You can't use Groups anymore"), findsOneWidget);
          expect(byKey('groupsStart'), findsNothing);
          expect(byKey('groupsHaveCode'), findsNothing);
          await tapKey(tester, 'groupsEmailUs');
          expect(s.calls, ['email K7QM-2XRD']);
        case GroupsNotAMemberFailure():
          expect(find.text(failure.message), findsOneWidget);
          await tapKey(tester, 'groupsStart');
          expect(s.calls, ['start']);
        case GroupsConsentNotGivenFailure():
          expect(byKey('groupsSeeShared'), findsOneWidget);
        case _:
          expect(find.text(GroupsCopy.problem(failure)), findsOneWidget);
          await tapKey(tester, 'groupsTryAgain');
          expect(find.text('Crew'), findsOneWidget);
      }
    });
  }

  testWidgets('fits at three times the text size', (tester) async {
    await s.pump(tester, s.home(), textScale: 3);
    expect(tester.takeException(), isNull);
    await tapKey(tester, 'groupsHaveCode');
    await s.member();
    await s.started('A long name for a small group of us');
    s.container.invalidate(myGroupsProvider);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tapKey(tester, 'groupsRow_0');
    await tapKey(tester, 'groupsAdd');
    await tapKey(tester, 'groupsStart');
    expect(tester.takeException(), isNull);
    expect(s.calls, ['join', 'group group-1', 'start']);
  });
}
