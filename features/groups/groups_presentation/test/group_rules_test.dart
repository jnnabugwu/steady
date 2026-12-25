import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_presentation/groups_presentation.dart';

import 'helpers/groups_harness.dart';

/// Group rules (#412).
void main() {
  late GroupsScreens s;
  setUp(() => s = GroupsScreens());

  Future<String> joined() async {
    await s.member();
    await s.groups.joinGroup(s.groups.addFriendsGroup('Hikers'));
    return 'group-1';
  }

  testWidgets('everyone: who runs it and how long someone can be away', (
    tester,
  ) async {
    final id = await joined();
    s.groups.onServer(id)!.inactiveMonths = 3;
    await s.pump(tester, s.rules(id));
    expect(
      find.textContaining("If you don't open Steady for 3 months"),
      findsOneWidget,
    );
    expect(find.textContaining('Sam runs this group.'), findsOneWidget);
    expect(find.text('A skipped day is never sent.'), findsOneWidget);
    expect(byKey('groupRulesRunning'), findsNothing);
    await tapKey(tester, 'groupsBack');
    expect(s.calls, ['back']);
  });

  testWidgets('whoever runs it sees the rules of running it too', (
    tester,
  ) async {
    await s.member();
    await s.pump(tester, s.rules((await s.started()).id));
    expect(byKey('groupRulesRunning'), findsOneWidget);
    expect(find.textContaining('You run this group.'), findsOneWidget);
    for (final rule in GroupsManageCopy.runningRules) {
      expect(find.text(rule), findsOneWidget);
    }
  });

  for (final failure in everyGroupsFailure) {
    testWidgets('on opening: ${failure.runtimeType}', (tester) async {
      final id = await joined();
      s.groups.failNext = failure;
      await s.pump(tester, s.rules(id));
      expect(byKey('groupRules'), findsNothing);
      switch (failure) {
        case GroupsBannedFailure():
          expect(find.text('K7QM-2XRD'), findsOneWidget);
        case GroupsNotAMemberFailure():
          await tapKey(tester, 'groupSeeGroups');
          expect(s.calls, ['see']);
        case _:
          expect(find.text(GroupsCopy.problem(failure)), findsOneWidget);
      }
    });
  }

  testWidgets('fits at three times the text size', (tester) async {
    await s.member();
    await s.pump(tester, s.rules((await s.started()).id), textScale: 3);
    expect(tester.takeException(), isNull);
  });

  test('the words are the ones decided in docs/technical_decisions.md', () {
    final decided = File('../../../docs/technical_decisions.md')
        .readAsStringSync()
        .replaceAll(RegExp(r'\s+'), ' ');
    const group = FriendGroup(
      id: 'g',
      name: 'Hikers',
      youRunIt: false,
      inactiveMonths: 2,
      members: [GroupMember(id: 's', name: 'Maya', runsGroup: true)],
    );
    for (final line in [
      ...GroupsManageCopy.generalRules(group),
      ...GroupsManageCopy.runningRules,
      GroupsManageCopy.leftForBeingAway(2),
      GroupsManageCopy.nameReset,
      GroupsManageCopy.tookOver,
      GroupsManageCopy.reportSent,
    ]) {
      expect(decided, contains(line));
    }
  });
}
