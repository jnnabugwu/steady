import 'package:flutter_test/flutter_test.dart';
import 'package:groups_presentation/groups_presentation.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

import 'helpers/groups_harness.dart';

void main() {
  late GroupsScreens s;
  setUp(() => s = GroupsScreens());

  testWidgets('only them in it: their stack, and a way to invite', (
    tester,
  ) async {
    await s.member();
    final crew = await s.started();
    await s.pump(tester, s.home(groupId: crew.id));
    expect(find.text('Crew'), findsOneWidget);
    expect(find.text('You'), findsOneWidget);
    // Charles keeps them company.
    expect(find.byType(SteadyTortoise), findsOneWidget);
    expect(find.text(GroupsCopy.quietTitle), findsOneWidget);
    expect(find.text(GroupsCopy.quiet), findsOneWidget);
    await tapKey(tester, 'groupInvite');
    expect(s.calls, ['invite ${crew.id}']);
  });

  testWidgets('with friends in it: them first, and nothing quiet', (
    tester,
  ) async {
    await s.member();
    final crew = await s.started();
    s.groups.friendJoins(crew.id, 'Sam');
    await s.pump(tester, s.home(groupId: crew.id));
    expect(byKey('groupQuiet'), findsNothing);
    expect(find.text('Sam'), findsOneWidget);
    expect(find.byType(SteadyTortoise), findsNothing);
    expect(byKey('groupInvite'), findsOneWidget);
  });

  testWidgets('someone else runs it: no invite button, and still you '
      'first', (tester) async {
    await s.member();
    await s.groups.joinGroup(s.groups.addFriendsGroup('Hikers'));
    await s.pump(tester, s.home(groupId: 'group-1'));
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
    expect(row(0), 'You');
    expect(row(1), 'Sam');
  });

  testWidgets("a group they aren't in, any more or ever", (tester) async {
    await s.member();
    await s.pump(tester, s.home(groupId: 'nope'));
    expect(find.text("You're no longer in this group."), findsOneWidget);
    // In no other: the ways in, under it.
    await tapKey(tester, 'groupsStart');
    expect(s.calls, ['start']);
  });

  testWidgets("a group they aren't in, with others: they can pick one", (
    tester,
  ) async {
    await s.member();
    await s.started();
    await s.pump(tester, s.home(groupId: 'nope'));
    expect(find.text("You're no longer in this group."), findsOneWidget);
    expect(byKey('groupScreen'), findsNothing);
    await tapKey(tester, 'groupsRow_0');
    expect(s.calls, ['group group-1']);
  });

  testWidgets('fits at three times the text size', (tester) async {
    await s.member('Maya the long nickname');
    final crew = await s.started('A long name for a small group of us');
    await s.pump(tester, s.home(groupId: crew.id), textScale: 3);
    expect(tester.takeException(), isNull);
    await tapKey(tester, 'groupInvite');
    expect(s.calls, ['invite ${crew.id}']);
  });
}
