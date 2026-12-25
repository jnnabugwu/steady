import 'package:flutter_test/flutter_test.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_presentation/groups_presentation.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import 'helpers/groups_harness.dart';

void main() {
  late GroupsScreens s;
  setUp(() => s = GroupsScreens());

  testWidgets('only them in it: their row, and a way to invite', (
    tester,
  ) async {
    await s.member();
    final crew = await s.started();
    await s.pump(tester, s.group(crew.id));
    expect(find.text('Crew'), findsOneWidget);
    expect(find.text('Maya'), findsOneWidget);
    expect(find.text('You · Runs this group'), findsOneWidget);
    expect(find.text("It's quiet in here"), findsOneWidget);
    expect(find.text(GroupsCopy.quiet), findsOneWidget);
    await tapKey(tester, 'groupInvite');
    expect(s.calls, ['invite']);
  });

  testWidgets('with friends in it: them first, and nothing quiet', (
    tester,
  ) async {
    await s.member();
    final crew = await s.started();
    s.groups.friendJoins(crew.id, 'Sam');
    await s.pump(tester, s.group(crew.id));
    expect(byKey('groupQuiet'), findsNothing);
    expect(find.text('Sam'), findsOneWidget);
    expect(byKey('groupInvite'), findsOneWidget);
  });

  testWidgets("someone else runs it: no invite button, and it's said who "
      'does', (tester) async {
    await s.member();
    await s.groups.joinGroup(s.groups.addFriendsGroup('Hikers'));
    await s.pump(tester, s.group('group-1'));
    expect(byKey('groupInvite'), findsNothing);
    String row(int i) => tester
        .widgetList<Text>(
          find.descendant(
            of: byKey('groupMember_$i'),
            matching: find.byType(Text),
          ),
        )
        .map((t) => t.data)
        .join('|');
    expect(row(0), 'Maya|You');
    expect(row(1), 'Sam|Runs this group');
  });

  testWidgets("a group they aren't in, any more or ever", (tester) async {
    await s.member();
    await s.pump(tester, s.group('nope'));
    expect(find.text("You're no longer in this group."), findsOneWidget);
    await tapKey(tester, 'groupSeeGroups');
    expect(s.calls, ['see']);
  });

  test('every failure is covered', expectEveryFailureListed);

  for (final failure in everyGroupsFailure) {
    testWidgets('${failure.runtimeType}', (tester) async {
      await s.member();
      final crew = await s.started();
      s.groups.failNext = failure;
      await s.pump(tester, s.group(crew.id));
      switch (failure) {
        case GroupsBannedFailure():
          expect(byKey('groupsBanned'), findsOneWidget);
        case GroupsNotAMemberFailure():
          expect(byKey('groupGone'), findsOneWidget);
        case GroupsConsentNotGivenFailure():
          expect(byKey('groupsSeeShared'), findsOneWidget);
        case _:
          expect(find.text(GroupsCopy.problem(failure)), findsOneWidget);
          await tapKey(tester, 'groupsTryAgain');
          expect(byKey('groupScreen'), findsOneWidget);
      }
    });
  }

  testWidgets('fits at three times the text size', (tester) async {
    await s.member('Maya the long nickname');
    final crew = await s.started('A long name for a small group of us');
    await s.pump(tester, s.group(crew.id), textScale: 3);
    expect(tester.takeException(), isNull);
    await tapKey(tester, 'groupInvite');
    expect(s.calls, ['invite']);
  });
}
